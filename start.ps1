# Playing Human: the first step on a Windows PC. Signs the person in to GitHub, finds or fetches the team's repository where
# the person wants it, and starts its own setup. Run it again whenever it stopped. No administrator window is needed.
param([string]$At)
$ErrorActionPreference = 'Stop'
$self = $MyInvocation.MyCommand.Path
function Has($name) { [bool](Get-Command $name -CommandType Application -ErrorAction SilentlyContinue) }
function FindNew { $env:Path = ($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';' }
function Stop-Here($text, $next) { Write-Output ''; Write-Output "STOPPED: $text"; if ($next) { Write-Output "NEXT: $next" }; exit 3 }
function Again($place) { "powershell -NoProfile -ExecutionPolicy Bypass -File `"$self`" -At `"$place`"" }

# 1. Git and the GitHub CLI.
foreach ($p in @(@('git', 'Git.Git', 'Git'), @('gh', 'GitHub.cli', 'the GitHub CLI'))) {
    if (Has $p[0]) { continue }
    if (-not (Has 'winget')) { Stop-Here 'Windows has no winget.' 'The person installs "App Installer" from the Microsoft Store; then run this again.' }
    Write-Output "Installing $($p[2]). The person may see a Windows question: Yes."
    & winget install --id $p[1] --exact --source winget --accept-package-agreements --accept-source-agreements
    FindNew
    if (-not (Has $p[0])) { Stop-Here "$($p[2]) is installed but not found yet." 'Open a new terminal (restart the agent if it keeps the old one) and run this again.' }
}

# 2. GitHub, signed in by the person.
$ErrorActionPreference = 'Continue'
& gh auth status --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'GitHub sign-in: a window opened on the screen. The person presses Enter there, signs in on the page and types the code the window shows.'
    Start-Process powershell -Wait -ArgumentList '-NoProfile', '-Command', 'gh auth login --hostname github.com --git-protocol https --web'
    & gh auth status --hostname github.com *> $null
    if ($LASTEXITCODE -ne 0) { Stop-Here 'not signed in to GitHub.' 'Run this again, or the person runs: gh auth login --web' }
}
& gh auth setup-git --hostname github.com
$who = & gh api user --jq .login
& gh repo view playinghuman/luden *> $null
if ($LASTEXITCODE -ne 0) { Stop-Here "$who has no access yet." "The person accepts the invitation (https://github.com/playinghuman, or their mail) or signs in with the account that was invited (gh auth login --web), or asks who invited them; then run this again." }

# 3. Where it is, or where it should go. Asked of the person, never guessed.
$remote = 'github\.com[:/]playinghuman/luden(\.git)?$'
function IsIt($dir) { (Test-Path -LiteralPath (Join-Path $dir '.git')) -and ((& git -C $dir remote get-url origin 2>$null) -match $remote) }
if (-not $At) {
    $seen = @('C:\luden', 'D:\luden', "$env:USERPROFILE\luden", "$env:USERPROFILE\Documents\luden", "$env:USERPROFILE\Desktop\luden", "$env:USERPROFILE\source\repos\luden") | Where-Object { IsIt $_ }
    if ($seen) { Write-Output "Found here: $($seen -join ', ')" }
    Stop-Here 'the person says where.' ("Ask them: " + $(if ($seen) { 'use the one found, or another place?' } else { 'is the team''s repository on this PC already (where), or where should it go? C:\luden is best.' }) + " Then run: " + (Again $(if ($seen) { @($seen)[0] } else { 'C:\luden' })))
}
$At = [IO.Path]::GetFullPath($At)
if (-not (IsIt $At)) {
    if ((Test-Path -LiteralPath $At) -and (Get-ChildItem -LiteralPath $At -Force | Select-Object -First 1)) { Stop-Here "$At holds something else. Nothing was touched." 'Ask the person for another place (an empty or a new folder), and run this again with it.' }
    $synced = @($env:OneDrive, $env:OneDriveCommercial, $env:OneDriveConsumer) | Where-Object { $_ -and $At.StartsWith($_, 'OrdinalIgnoreCase') }
    if ($synced -or $At -match '\\(Dropbox|Google Drive|My Drive|iCloudDrive)(\\|$)') { Stop-Here "$At is in a folder that is synced to the cloud, which breaks builds." 'Ask the person for a place outside it; C:\luden is best.' }
    if ($At.Length -gt 40 -or $At -match '[^\x20-\x7E]' -or $At -match "[ ']") { Stop-Here "$At is too long, or has a space or a special letter in it: Android builds break there." 'Ask the person for a short, plain place; C:\luden is best.' }
    $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($At))
    if (-not $drive.IsReady) { Stop-Here "there is no drive $($drive.Name)." 'Ask the person for another place.' }
    if ($drive.DriveFormat -ne 'NTFS' -and $drive.DriveFormat -ne 'ReFS') { Stop-Here "$($drive.Name) is formatted as $($drive.DriveFormat), which cannot hold it." 'Ask the person for a place on another drive.' }
    & git config --global core.longpaths true
    & gh repo clone playinghuman/luden $At
    if ($LASTEXITCODE -ne 0) { Stop-Here 'the download did not finish.' ("Look at the internet (a VPN goes off), and run: " + (Again $At)) }
}
Write-Output "The repository is in $At. Its own setup goes on from here."

# 4. The rest is the repository's.
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $At 'harness\tools\setup.ps1')
exit $LASTEXITCODE

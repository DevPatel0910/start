# Playing Human: the first step on a Windows PC. Signs the person in to GitHub, finds or fetches the team's repository where
# the person wants it, and starts its own setup. Run it again whenever it stopped. No administrator window is needed.
param([string]$At)
$ErrorActionPreference = 'Stop'
$self = $MyInvocation.MyCommand.Path
function Has($name) { [bool](Get-Command $name -CommandType Application -ErrorAction SilentlyContinue) }
function FindNew { $env:Path = ($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';' }
function Stop-Here($text, $next) { Write-Output ''; Write-Output "STOPPED: $text"; if ($next) { Write-Output "NEXT: $next" }; exit 3 }
function Again($place) { "powershell -NoProfile -ExecutionPolicy Bypass -File `"$self`" -At `"$($place.TrimEnd('\'))`"" }
function Online { try { [void](Invoke-WebRequest -UseBasicParsing -Method Head -TimeoutSec 15 https://github.com); $true } catch { $false } }

if (-not (Online)) { Stop-Here 'github.com cannot be reached from this PC.' 'Look at the internet; a VPN or proxy that is on goes off; then run this again.' }

# 1. Git and the GitHub CLI.
$admin = ([Security.Principal.WindowsIdentity]::GetCurrent().Groups.Value -contains 'S-1-5-32-544')
foreach ($p in @(@('git', 'Git.Git', 'Git'), @('gh', 'GitHub.cli', 'the GitHub CLI'))) {
    if (Has $p[0]) { continue }
    if (-not (Has 'winget')) { Stop-Here 'Windows has no winget.' 'The person installs "App Installer" from the Microsoft Store; then run this again.' }
    Write-Output "Installing $($p[2]). The person may see a Windows question (it may be behind another window): Yes."
    $scope = if ($admin) { @() } else { @('--scope', 'user') }
    & winget install --id $p[1] --exact --source winget --accept-package-agreements --accept-source-agreements @scope
    $code = $LASTEXITCODE
    FindNew
    if (Has $p[0]) { continue }
    if ($code -eq 0) { Stop-Here "$($p[2]) is installed but this terminal does not find it yet." 'Open a new terminal (restart the agent if it keeps the old one) and run this again.' }
    Stop-Here "$($p[2]) was not installed." 'The person runs this again and clicks Yes; without the right to install, somebody with admin rights on this PC installs it.'
}

# 2. GitHub, signed in by the person.
$ErrorActionPreference = 'Continue'
function Who { if (& gh auth token --hostname github.com 2>$null) { & gh api user --jq .login 2>$null } }
$who = Who
if (-not $who) {
    Write-Output 'GitHub sign-in: a window opened on the screen. The person presses Enter there, signs in on the page and types the code the window shows.'
    Start-Process powershell -Wait -ArgumentList '-NoProfile', '-Command', 'gh auth login --hostname github.com --git-protocol https --web'
    $who = Who
    if (-not $who) { Stop-Here 'not signed in to GitHub.' 'Run this again, or the person runs in a terminal: gh auth login --web' }
}
& gh auth setup-git --hostname github.com
$seen = & gh repo view playinghuman/luden --json name 2>&1
if ($LASTEXITCODE -ne 0) {
    if ("$seen" -match 'Could not resolve') { Stop-Here "$who has no access yet." "The person accepts the invitation (https://github.com/playinghuman, or their mail) or signs in with the account that was invited (gh auth login --web), or asks who invited them; then run this again." }
    Stop-Here 'GitHub did not answer.' 'Look at the internet, and run this again.'
}

# 3. Where it is, or where it should go. Asked of the person, never guessed.
$remote = 'github\.com[:/]playinghuman/luden(\.git)?$'
function IsIt($dir) {
    (Test-Path -LiteralPath (Join-Path $dir '.git')) -and (Test-Path -LiteralPath (Join-Path $dir 'harness\tools\setup.ps1')) -and
    ((& git -C $dir remote get-url origin 2>$null) -match $remote) -and [bool](& git -C $dir rev-parse --verify -q HEAD 2>$null)
}
function BadPlace($dir) {
    $synced = @($env:OneDrive, $env:OneDriveCommercial, $env:OneDriveConsumer) | Where-Object { $_ -and $dir.StartsWith($_, 'OrdinalIgnoreCase') }
    if ($synced -or $dir -match '\\(Dropbox|Google Drive|My Drive|iCloudDrive)(\\|$)') { return 'is in a folder that is synced to the cloud, which breaks builds' }
    if ($dir.Length -gt 40 -or $dir -match '[^\x20-\x7E]' -or $dir -match "[ ']") { return 'is too long, or has a space or a special letter in it: Android builds break there' }
    $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($dir))
    if (-not $drive.IsReady) { return "is on $($drive.Name), and there is no such drive" }
    if ($drive.DriveFormat -ne 'NTFS' -and $drive.DriveFormat -ne 'ReFS') { return "is on $($drive.Name), which is formatted as $($drive.DriveFormat) and cannot hold it" }
}
if (-not $At) {
    $found = @('C:\luden', 'D:\luden', "$env:USERPROFILE\luden", "$env:USERPROFILE\Documents\luden", "$env:USERPROFILE\Desktop\luden", "$env:USERPROFILE\source\repos\luden") | Where-Object { IsIt $_ }
    if ($found) { Write-Output "Found here: $($found -join ', ')" }
    Stop-Here 'the person says where.' ('Ask them: ' + $(if ($found) { 'use the one found, or another place?' } else { 'is the team''s repository on this PC already (where), or where should it go? C:\luden is best.' }) + ' Then run: ' + (Again $(if ($found) { @($found)[0] } else { 'C:\luden' })))
}
if ($At -notmatch '^[A-Za-z]:[\\/]') { Stop-Here "$At is not a folder on a drive of this PC." 'Ask the person for a place that begins with a drive letter; C:\luden is best.' }
$At = [IO.Path]::GetFullPath($At).TrimEnd('\')
$bad = BadPlace $At
if ($bad) { Stop-Here "$At $bad." $(if (IsIt $At) { 'What is there stays. Ask the person for another place for a fresh one; C:\luden is best.' } else { 'Ask the person for another place; C:\luden is best.' }) }
if (-not (IsIt $At)) {
    if (Test-Path -LiteralPath (Join-Path $At '.git')) {
        $said = & git -C $At status 2>&1
        if ("$said" -match 'dubious ownership') { Stop-Here "$At belongs to another Windows user of this PC. Nothing was touched." 'Ask the person for another place, and run this again with it.' }
    }
    if ((Test-Path -LiteralPath $At) -and (Get-ChildItem -LiteralPath $At -Force | Select-Object -First 1)) { Stop-Here "$At holds something else. Nothing was touched." 'Ask the person for another place (an empty or a new folder), and run this again with it.' }
    $part = "$At.part"
    if (Test-Path -LiteralPath $part) { if ((& git -C $part remote get-url origin 2>$null) -match $remote) { Remove-Item -LiteralPath $part -Recurse -Force } else { Stop-Here "$part is in the way. Nothing was touched." 'The person moves it away, or names another place.' } }
    & gh repo clone playinghuman/luden $part -- -c core.longpaths=true
    if ($LASTEXITCODE -ne 0) { Stop-Here 'the download did not finish.' ('Look at the internet (a VPN goes off) and the free space, and run: ' + (Again $At)) }
    if (Test-Path -LiteralPath $At) { Remove-Item -LiteralPath $At -Force }
    Move-Item -LiteralPath $part -Destination $At
    if (-not (IsIt $At)) { Stop-Here "$At could not be finished (a file is held by another program?)." ('Close editors that have it open, and run: ' + (Again $At)) }
}
Write-Output "The repository is in $At. Its own setup goes on from here. It can take long: run it in the background if your shell ends commands after some minutes."

# 4. The rest is the repository's.
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $At 'harness\tools\setup.ps1')
exit $LASTEXITCODE

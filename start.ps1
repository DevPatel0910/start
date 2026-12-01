# Playing Human: the first step on a Windows PC. Finds or fetches the team's repository where the person wants it, and starts
# its own setup, which only looks until the person says go. What is on this PC stays as it is: nothing here updates a program,
# switches an account or sets anything for the whole PC. Run it again whenever it stopped. No administrator window is needed.
param([string]$At, [switch]$Go)
$ErrorActionPreference = 'Stop'
$self = $MyInvocation.MyCommand.Path
function Has($name) { [bool](Get-Command $name -CommandType Application -ErrorAction SilentlyContinue) }
function FindNew { $env:Path = ($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';' }
function Stop-Here($text, $next) { Write-Output ''; Write-Output "STOPPED: $text"; if ($next) { Write-Output "NEXT: $next" }; exit 3 }
function Again($place, $with = '') { "powershell -NoProfile -ExecutionPolicy Bypass -File `"$self`"" + $(if ($place) { " -At `"$($place.TrimEnd('\'))`"" }) + $with }
function Online { try { [void](Invoke-WebRequest -UseBasicParsing -Method Head -TimeoutSec 15 https://github.com); $true } catch { $false } }

if (-not (Online)) { Stop-Here 'github.com cannot be reached from this PC.' 'Look at the internet; a VPN or proxy that is on goes off; then run this again.' }

# 1. Git and the GitHub CLI: one that is there is used as it is; a missing one is installed only after the person's yes (-Go).
FindNew
$missing = @(@('git', 'Git.Git', 'Git (about 350 MB)'), @('gh', 'GitHub.cli', 'the GitHub CLI (about 50 MB)')) | Where-Object { -not (Has $_[0]) }
if ($missing) {
    $names = ($missing | ForEach-Object { $_[2] }) -join ' and '
    if (-not (Has 'winget')) { Stop-Here "$names is missing, and Windows has no winget to install it with." 'The person installs "App Installer" from the Microsoft Store; then run this again.' }
    if (-not $Go) { Stop-Here "this needs $names, which is not on this PC. Nothing was installed yet." ('Tell the person: it would be installed beside their programs, nothing they have is changed, and Windows may ask them to click Yes. Only when they say yes, run: ' + (Again $At ' -Go')) }
    $admin = ([Security.Principal.WindowsIdentity]::GetCurrent().Groups.Value -contains 'S-1-5-32-544')
    foreach ($p in $missing) {
        Write-Output "Installing $($p[2]). The person may see a Windows question (it may be behind another window): Yes."
        $scope = if ($admin) { @() } else { @('--scope', 'user') }
        & winget install --id $p[1] --exact --source winget --no-upgrade --accept-package-agreements --accept-source-agreements @scope
        $code = $LASTEXITCODE
        FindNew
        if (Has $p[0]) { continue }
        if ($code -eq 0) { Stop-Here "$($p[2]) is installed but this terminal does not find it yet." 'Open a new terminal (restart the agent if it keeps the old one) and run this again.' }
        Stop-Here "$($p[2]) was not installed." 'The person runs this again and clicks Yes; without the right to install, somebody with admin rights on this PC installs it.'
    }
}
$ErrorActionPreference = 'Continue'
$env:GIT_TERMINAL_PROMPT = '0'; $env:GH_NO_UPDATE_NOTIFIER = '1'

# 2. Where it is, or where it should go. Asked of the person, never guessed.
$remote = 'github\.com[:/]playinghuman/luden(\.git)?$'
function IsIt($dir) {
    [IO.File]::Exists("$dir\harness\tools\setup.ps1") -and [IO.Directory]::Exists("$dir\.git") -and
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
$there = IsIt $At
# An older one would begin to install at once: it is not started.
if ($there -and -not [IO.File]::Exists("$At\harness\tools\setup-look.mjs")) { Stop-Here "the Luden in $At is from before setup looked first. Nothing was touched." "Ask the person: may it be brought to the newest (only when nothing unsaved is in it: git -C `"$At`" fetch origin main, then git -C `"$At`" merge --ff-only origin/main), or should a fresh one go to another place? Then run this again." }
if (-not $there) {
    if (Test-Path -LiteralPath (Join-Path $At '.git')) {
        $said = & git -C $At status 2>&1
        if ("$said" -match 'dubious ownership') { Stop-Here "$At belongs to another Windows user of this PC. Nothing was touched." 'Ask the person for another place, and run this again with it.' }
    }
    if ((Test-Path -LiteralPath $At) -and (Get-ChildItem -LiteralPath $At -Force | Select-Object -First 1)) { Stop-Here "$At holds something else. Nothing was touched." 'Ask the person for another place (an empty or a new folder), and run this again with it.' }
}

# 3. GitHub. An account that may read the repository is used as it is. Otherwise Luden gets a sign-in of its own, in its own
# folder, and the account the person uses elsewhere stays the active one.
$asked = 'playinghuman/luden'
$gh = if ($there) { "$At\harness\local\gh" } else { "$At.gh" }
if ([IO.File]::Exists("$gh\hosts.yml")) { $env:GH_CONFIG_DIR = $gh }
function Sees { $script:said = & gh repo view $asked --json name 2>&1; $LASTEXITCODE -eq 0 }
function Mine { $keep = $env:GH_CONFIG_DIR; $env:GH_CONFIG_DIR = $script:his; try { $t = & gh auth token --hostname github.com 2>$null; if ($t) { [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes("$t"))) } } finally { $env:GH_CONFIG_DIR = $keep } }
$script:his = if ($env:GH_CONFIG_DIR -eq $gh) { $null } else { $env:GH_CONFIG_DIR }
if (-not (Sees)) {
    if ("$said" -notmatch 'Could not resolve|gh auth login|401|Bad credentials') { Stop-Here 'GitHub did not answer.' 'Look at the internet, and run this again.' }
    $before = Mine
    $keep = $env:GH_CONFIG_DIR; $env:GH_CONFIG_DIR = $script:his; $his_login = if ($before) { & gh api user --jq .login 2>$null }; $env:GH_CONFIG_DIR = $keep
    [void](New-Item -ItemType Directory -Force -Path $gh)
    $env:GH_CONFIG_DIR = $gh
    $window = "$env:TEMP\luden-sign-in.ps1"
    @'
$Host.UI.RawUI.WindowTitle = 'STEP 1 of 1: sign in to GitHub'
try { (New-Object -ComObject WScript.Shell).AppActivate($PID) | Out-Null } catch { }
while ($true) {
    Clear-Host
    Write-Host 'STEP 1 of 1: sign in to GitHub' -ForegroundColor Yellow
    Write-Host ''
    Write-Host '  1. This window will show a code of 8 letters and signs. Copy it, or keep it in sight.'
    Write-Host '  2. Press Enter here. Your browser opens on GitHub''s page.'
    Write-Host '  3. Sign in there with the account below, type the code, and click Authorize.'
    Write-Host ''
    Write-Host 'Which account: the GitHub account that was INVITED to Playing Human.' -ForegroundColor Yellow
    Write-Host '               It is kept for Luden alone; the account you use elsewhere stays as it is.'
    Write-Host 'How it ends:   this window says "Logged in"; then press Enter once more.'
    Write-Host ''
    if ((Read-Host 'Enter: begin.   S and Enter: not now') -match '^\s*s') { break }
    & gh auth login --hostname github.com --git-protocol https --web --skip-ssh-key
    Write-Host ''
    if ((Read-Host 'Enter: finished.   R and Enter: again (it was the wrong account, or did not work)') -notmatch '^\s*r') { break }
}
'@ | Set-Content -LiteralPath $window -Encoding Ascii
    Write-Output 'A WINDOW OPENED on this PC (look behind the others): STEP 1 of 1, sign in to GitHub. It says what to do.'
    Start-Process powershell -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$window`""
    Remove-Item -LiteralPath $window -ErrorAction SilentlyContinue
    if ($before -and (Mine) -ne $before) {
        $env:GH_CONFIG_DIR = $script:his; & gh auth switch --hostname github.com --user $his_login 2>&1 | Out-Null; $env:GH_CONFIG_DIR = $gh
        if ((Mine) -ne $before) { Stop-Here 'the GitHub account the person uses elsewhere is not the active one any more.' "Run: gh auth switch --user $his_login   Then run this again." }
    }
    if (-not (Sees)) {
        if ("$said" -match 'Could not resolve') { Stop-Here 'the account that signed in has no access yet (it was not invited, or did not accept yet).' "The person accepts the invitation (https://github.com/playinghuman, or their mail), or signs in with the account that was invited, or asks who invited them. For another account delete the folder $gh first; then run: $(Again $At)" }
        Stop-Here 'not signed in to GitHub (the window was closed, or it was not now).' "Run it again when the person is ready: $(Again $At)"
    }
}

# 4. The repository, with settings of its own: nothing is set for the whole PC.
if (-not $there) {
    $own = if ($env:GH_CONFIG_DIR -eq $gh) { "GH_CONFIG_DIR='$($gh.Replace('\', '/'))' " } else { '' }
    $cred = 'credential.https://github.com.helper'
    $part = "$At.part"
    if (Test-Path -LiteralPath $part) { if ((& git -C $part remote get-url origin 2>$null) -match $remote) { Remove-Item -LiteralPath $part -Recurse -Force } else { Stop-Here "$part is in the way. Nothing was touched." 'The person moves it away, or names another place.' } }
    & git clone -c core.longpaths=true -c "$cred=" -c "$cred=!${own}gh auth git-credential" https://github.com/playinghuman/luden.git $part
    if ($LASTEXITCODE -ne 0) { Stop-Here 'the download did not finish.' ('Look at the internet (a VPN goes off) and the free space, and run: ' + (Again $At)) }
    if ($own) {
        $to = "$part\harness\local"; [void](New-Item -ItemType Directory -Force -Path $to)
        Move-Item -LiteralPath $gh -Destination "$to\gh"
        & git -C $part config --local --replace-all $cred '""'
        & git -C $part config --local --add $cred "!GH_CONFIG_DIR='$("$At\harness\local\gh".Replace('\', '/'))' gh auth git-credential"
        $env:GH_CONFIG_DIR = $null
    }
    if (Test-Path -LiteralPath $At) { Remove-Item -LiteralPath $At -Force }
    Move-Item -LiteralPath $part -Destination $At
    if (-not (IsIt $At)) { Stop-Here "$At could not be finished (a file is held by another program?)." ('Close editors that have it open, and run: ' + (Again $At)) }
}
Write-Output "The repository is in $At. Its own setup goes on from here: it looks at this PC first and changes nothing before the person says go."

# 5. The rest is the repository's.
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $At 'harness\tools\setup.ps1')
exit $LASTEXITCODE

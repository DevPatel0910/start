# Playing Human: the first step on a new Windows PC. Signs the person in to GitHub and fetches the team's repository,
# whose own setup goes on from there. Run it again whenever it stopped. No administrator window is needed.
param([string]$Into = 'C:\luden')
$ErrorActionPreference = 'Stop'
function Has($name) { [bool](Get-Command $name -CommandType Application -ErrorAction SilentlyContinue) }
function FindNew { $env:Path = ($env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) -join ';' }
function Stop-Here($text) { Write-Output ''; Write-Output "STOPPED: $text"; exit 3 }

foreach ($p in @(@('git', 'Git.Git', 'Git'), @('gh', 'GitHub.cli', 'the GitHub CLI'))) {
    if (Has $p[0]) { continue }
    if (-not (Has 'winget')) { Stop-Here 'Windows has no winget. The person installs "App Installer" from the Microsoft Store; then run this again.' }
    Write-Output "Installing $($p[2]). The person may see a Windows question: Yes."
    & winget install --id $p[1] --exact --source winget --accept-package-agreements --accept-source-agreements
    FindNew
    if (-not (Has $p[0])) { Stop-Here "$($p[2]) is installed but not found yet. Open a new terminal and run this again." }
}

$ErrorActionPreference = 'Continue'
& gh auth status --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'GitHub sign-in. The person opens https://github.com/login/device, types the code shown here, and signs in.'
    & gh auth login --hostname github.com --git-protocol https --web
    if ($LASTEXITCODE -ne 0) { Stop-Here 'not signed in to GitHub. Run this again, or the person runs: gh auth login --web' }
}
& gh auth setup-git --hostname github.com
$who = & gh api user --jq .login

if (Test-Path -LiteralPath (Join-Path $Into '.git')) { Write-Output "The repository is in $Into already." }
else {
    if ((Test-Path -LiteralPath $Into) -and (Get-ChildItem -LiteralPath $Into -Force | Select-Object -First 1)) { Stop-Here "$Into is there and holds something else. Nothing was touched: move it away, then run this again." }
    & gh repo view playinghuman/luden *> $null
    if ($LASTEXITCODE -ne 0) { Stop-Here "$who has no access yet. The person accepts the invitation (https://github.com/playinghuman or their mail), or asks who invited them; then run this again." }
    & git config --global core.longpaths true
    & gh repo clone playinghuman/luden $Into
    if ($LASTEXITCODE -ne 0) { Stop-Here 'the download did not finish. Run this again.' }
}
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Into 'harness\tools\setup.ps1')
exit $LASTEXITCODE

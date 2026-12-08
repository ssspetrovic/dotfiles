# install.ps1 - Windows entry point. Runs on the built-in Windows PowerShell 5.1,
# installs packages with winget, then hands off to setup.ps1 under PowerShell 7.
# Usage: powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\install.ps1
# Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.
[CmdletBinding()]
param(
    # oh-my-posh theme name from https://ohmyposh.dev/docs/themes
    [string]$Theme = 'clean-detailed',
    # Skip winget installs (only re-apply configuration)
    [switch]$SkipPackages
)
$ErrorActionPreference = 'Stop'

function Write-Info($msg) { Write-Host "[install] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "[install] $msg" -ForegroundColor Yellow }
function Write-Section($msg) { Write-Host "`n== $msg ==" -ForegroundColor Cyan }

function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

# -- step 1: allow local scripts (needed for $PROFILE) ------------------------
Write-Section 'Execution policy'
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -in 'Undefined', 'Restricted', 'AllSigned') {
    Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force
    Write-Info "CurrentUser policy: $policy -> RemoteSigned"
} else {
    Write-Info "CurrentUser policy already $policy"
}

# -- step 2: packages via winget ---------------------------------------------
Write-Section 'Packages (winget)'
if ($SkipPackages) {
    Write-Info 'Skipped (-SkipPackages)'
} elseif (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Warn 'winget not found; install "App Installer" from the Microsoft Store, then re-run'
} else {
    $ids = Get-Content (Join-Path $PSScriptRoot 'winget-packages.txt') |
        ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ }
    foreach ($id in $ids) {
        winget list --id $id --exact --accept-source-agreements *> $null
        if ($LASTEXITCODE -eq 0) {
            Write-Info "$id already installed"
            continue
        }
        Write-Info "Installing $id..."
        winget install --id $id --exact --source winget --silent `
            --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { Write-Warn "winget failed for $id (exit $LASTEXITCODE); continuing" }
    }
    Update-SessionPath
}

# -- step 3: hand off to PowerShell 7 ----------------------------------------
Write-Section 'Configuration (PowerShell 7)'
$pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
if (-not $pwsh) {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe'),
        (Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe')
    )
    $pwsh = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $pwsh) {
    throw 'PowerShell 7 (pwsh) not found. Install it with: winget install Microsoft.PowerShell'
}

& $pwsh -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'setup.ps1') -Theme $Theme
if ($LASTEXITCODE -ne 0) { throw "setup.ps1 failed (exit $LASTEXITCODE)" }

Write-Section 'Done! Open a new Windows Terminal tab'

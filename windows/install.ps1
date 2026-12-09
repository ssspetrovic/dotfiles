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

# -- step 1: unblock the repo -------------------------------------------------
# A ZIP download marks every file as coming from the internet, and RemoteSigned
# then refuses to load profile.ps1. Unblock-File is a no-op on cloned files.
Write-Section 'Unblock repo files'
$repoRoot = Split-Path $PSScriptRoot
Get-ChildItem -Path $repoRoot -Recurse -File -ErrorAction SilentlyContinue |
    Unblock-File -ErrorAction SilentlyContinue
Write-Info "Unblocked files under $repoRoot"

# -- step 2: allow local scripts (needed for $PROFILE) ------------------------
Write-Section 'Execution policy'
$policy = Get-ExecutionPolicy -Scope CurrentUser
# A Group Policy setting wins over CurrentUser, and Set-ExecutionPolicy errors under it
$gpoPolicy = Get-ExecutionPolicy -List |
    Where-Object { $_.Scope -in 'MachinePolicy', 'UserPolicy' -and $_.ExecutionPolicy -ne 'Undefined' } |
    Select-Object -First 1
if ($gpoPolicy) {
    Write-Warn "Execution policy is set by Group Policy ($($gpoPolicy.Scope): $($gpoPolicy.ExecutionPolicy)); leaving it alone"
} elseif ($policy -eq 'AllSigned') {
    # A deliberate hardening choice; don't weaken it
    Write-Warn 'CurrentUser policy is AllSigned; leaving it alone (an unsigned $PROFILE will not load)'
} elseif ($policy -in 'Undefined', 'Restricted') {
    try {
        Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force
        Write-Info "CurrentUser policy: $policy -> RemoteSigned"
    } catch {
        Write-Warn "Could not set execution policy: $($_.Exception.Message)"
    }
} else {
    Write-Info "CurrentUser policy already $policy"
}

# -- step 3: packages via winget ---------------------------------------------
Write-Section 'Packages (winget)'
if ($SkipPackages) {
    Write-Info 'Skipped (-SkipPackages)'
} else {
    # Registers or installs winget if it's missing; runs in Windows PowerShell
    # because Add-AppxPackage doesn't load in PowerShell 7
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'install-winget.ps1')
    $hasWinget = $LASTEXITCODE -eq 0
    Update-SessionPath   # pick up a newly registered winget
    if (-not $hasWinget) {
        Write-Warn 'winget unavailable; skipping packages. Install "App Installer" from the Microsoft Store, then re-run'
    } else {
        $ids = Get-Content (Join-Path $PSScriptRoot 'winget-packages.txt') |
            ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ }
        foreach ($id in $ids) {
            # In Windows PowerShell 5.1, redirected native stderr becomes error records,
            # which 'Stop' would turn into a terminating error
            $ErrorActionPreference = 'Continue'
            winget list --id $id --exact --accept-source-agreements *> $null
            $listed = $LASTEXITCODE -eq 0
            $ErrorActionPreference = 'Stop'
            if ($listed) {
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
}

# -- step 4: hand off to PowerShell 7 ----------------------------------------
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

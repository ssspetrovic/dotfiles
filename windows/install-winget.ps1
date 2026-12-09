# install-winget.ps1 - makes sure winget is available for the current user.
# Run by bootstrap.ps1 (downloaded before the repo is cloned) and install.ps1.
# Needs Windows PowerShell 5.1: Add-AppxPackage doesn't load in PowerShell 7.
# Exit code: 0 when winget is available afterwards, 1 otherwise.
# Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.
$ErrorActionPreference = 'Stop'

function Write-Info($msg) { Write-Host "[winget] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "[winget] $msg" -ForegroundColor Yellow }

function Test-WinGet {
    # A new App Installer registration only shows up after re-reading PATH
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
    [bool](Get-Command winget -ErrorAction SilentlyContinue)
}

if (Test-WinGet) { exit 0 }

# 1. App Installer is often installed but not yet registered for this user
#    (fresh install, first login), which leaves winget missing.
Write-Info 'winget not found; registering App Installer for this user...'
try {
    Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
} catch {
    Write-Warn "Could not register App Installer: $($_.Exception.Message)"
}
if (Test-WinGet) { Write-Info 'winget is ready'; exit 0 }

# 2. Not installed at all: Microsoft's WinGet.Client module installs winget
#    together with the packages it depends on.
Write-Info 'Installing winget with the Microsoft.WinGet.Client module...'
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor
        [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
    Install-Module Microsoft.WinGet.Client -Repository PSGallery -Scope CurrentUser -Force -AllowClobber
    Import-Module Microsoft.WinGet.Client
    Repair-WinGetPackageManager -Latest
} catch {
    Write-Warn "Could not install winget: $($_.Exception.Message)"
}
if (Test-WinGet) { Write-Info 'winget is ready'; exit 0 }

Write-Warn 'winget is still missing. Install "App Installer" from the Microsoft Store: https://apps.microsoft.com/detail/9NBLGGH4NNS1'
exit 1

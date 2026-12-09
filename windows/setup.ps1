#Requires -Version 7
# setup.ps1 - configures PowerShell 7, oh-my-posh and Windows Terminal.
# Called by install.ps1; safe to re-run on its own:
#   pwsh -NoProfile -File $HOME\.dotfiles\windows\setup.ps1 [-Theme <name>]
[CmdletBinding()]
param(
    # oh-my-posh theme name from https://ohmyposh.dev/docs/themes
    [string]$Theme = 'clean-detailed'
)
$ErrorActionPreference = 'Stop'

function Write-Info($msg) { Write-Host "[setup] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "[setup] $msg" -ForegroundColor Yellow }
function Write-Section($msg) { Write-Host "`n== $msg ==" -ForegroundColor Cyan }

function Backup-File([string]$Path) {
    if (Test-Path $Path) {
        $backup = "$Path.bak-$(Get-Date -Format yyyyMMdd-HHmmss)"
        Copy-Item $Path $backup
        Write-Info "Backed up $Path -> $backup"
    }
}

# Well-known GUIDs of Windows Terminal's auto-generated profiles
$Pwsh7Guid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
$WinPsGuid = '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}'

# -- execution policy (PowerShell 7) -------------------------------------------
# PowerShell 7 keeps its own policy, separate from the Windows PowerShell one
# install.ps1 sets. Its MSI installer already allows local scripts; the Store and
# ZIP builds may not, and then $PROFILE won't load.
Write-Section 'Execution policy (PowerShell 7)'
$policies = Get-ExecutionPolicy -List
$gpoPolicy = $policies |
    Where-Object { $_.Scope -in 'MachinePolicy', 'UserPolicy' -and $_.ExecutionPolicy -ne 'Undefined' } |
    Select-Object -First 1
# What a new shell gets: ignore the Process scope, which install.ps1's -ExecutionPolicy
# Bypass sets for this run only. Undefined everywhere means Restricted.
$effective = $policies |
    Where-Object { $_.Scope -in 'CurrentUser', 'LocalMachine' -and $_.ExecutionPolicy -ne 'Undefined' } |
    Select-Object -First 1 -ExpandProperty ExecutionPolicy
if (-not $effective) { $effective = 'Restricted' }
if ($gpoPolicy) {
    Write-Warn "Execution policy is set by Group Policy ($($gpoPolicy.Scope): $($gpoPolicy.ExecutionPolicy)); leaving it alone"
} elseif ($effective -eq 'Restricted') {
    try {
        Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force
        Write-Info "Effective policy: $effective -> RemoteSigned (CurrentUser)"
    } catch {
        Write-Warn "Could not set execution policy: $($_.Exception.Message)"
    }
} else {
    # Includes AllSigned, which is a deliberate choice and stays as it is
    Write-Info "Effective policy already $effective"
}

# -- PowerShell modules -------------------------------------------------------
Write-Section 'PowerShell modules'
if (Get-Module CompletionPredictor -ListAvailable) {
    Write-Info 'CompletionPredictor already installed'
} else {
    Write-Info 'Installing CompletionPredictor...'
    Install-Module CompletionPredictor -Repository PSGallery -Scope CurrentUser -Force
}

# -- oh-my-posh theme ---------------------------------------------------------
# Themes are MIT-licensed upstream files; they are downloaded at install time
# (pinned to the installed oh-my-posh version) instead of being committed here.
Write-Section "oh-my-posh theme ($Theme)"
$ompDir = Join-Path $HOME '.config\ohmyposh'
$themePath = Join-Path $ompDir 'theme.omp.json'
New-Item -ItemType Directory -Force $ompDir | Out-Null
if ($Theme -eq 'none') {
    Write-Info "Skipped download (-Theme none); using $themePath if it exists"
} else {
    $ref = 'main'
    if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
        $ref = "v$((oh-my-posh version).Trim())"
    } else {
        Write-Warn 'oh-my-posh not found on PATH; downloading theme from main'
    }
    $themeUrl = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/$ref/themes/$Theme.omp.json"
    $tmp = "$themePath.download"
    try {
        Invoke-WebRequest $themeUrl -OutFile $tmp
        $null = Get-Content -Raw $tmp | ConvertFrom-Json   # sanity check: valid JSON
        Move-Item $tmp $themePath -Force
        Write-Info "Saved $themeUrl -> $themePath"
    } catch {
        Remove-Item $tmp -ErrorAction SilentlyContinue
        Write-Warn "Could not download theme '$Theme' ($ref): $($_.Exception.Message)"
        Write-Warn 'Keeping any existing theme; oh-my-posh falls back to its default otherwise'
    }
}

# -- profile stub -------------------------------------------------------------
# $PROFILE only dot-sources the repo file, so edits in the repo apply directly.
Write-Section 'PowerShell profile'
$repoProfile = Join-Path $PSScriptRoot 'profile.ps1'
$quotedProfile = $repoProfile.Replace("'", "''")   # escape for a single-quoted string
$stub = @"
# Managed by dotfiles - edit $repoProfile instead.
# Machine-specific settings go in ~/.profile.local.ps1
. '$quotedProfile'
"@
$profilePath = $PROFILE.CurrentUserCurrentHost
New-Item -ItemType Directory -Force (Split-Path $profilePath) | Out-Null
$current = if (Test-Path $profilePath) { Get-Content -Raw $profilePath } else { $null }
if ($current -and $current.Trim() -eq $stub.Trim()) {
    Write-Info "$profilePath already points to the repo"
} else {
    Backup-File $profilePath
    Set-Content -Path $profilePath -Value $stub
    Write-Info "Wrote $profilePath"
}

# -- Nerd Font ----------------------------------------------------------------
# Use Cascadia Code NF if it is installed, else the Nerd Fonts build (CaskaydiaCove),
# installing it only when neither is present.
Write-Section 'Font'
$fontFace = 'Cascadia Code NF'
$nerdFace = 'CaskaydiaCove Nerd Font'
$fontKeys = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts',
            'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
$installedFonts = $fontKeys | Where-Object { Test-Path $_ } |
    ForEach-Object { (Get-Item $_).Property }
if ($installedFonts -match '^Cascadia Code NF\b') {
    Write-Info "$fontFace is installed"
} elseif ($installedFonts -match '^CaskaydiaCove') {
    $fontFace = $nerdFace
    Write-Info "$fontFace is installed"
} elseif (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    Write-Info "$fontFace not found; installing $nerdFace via oh-my-posh"
    oh-my-posh font install CascadiaCode --user
    if ($LASTEXITCODE -eq 0) {
        $fontFace = $nerdFace
    } else {
        Write-Warn "Font install failed (exit $LASTEXITCODE); leaving the Windows Terminal font unchanged"
        $fontFace = $null
    }
} else {
    Write-Warn "$fontFace not found and oh-my-posh is unavailable to install a Nerd Font"
    $fontFace = $null
}

# -- Windows Terminal ---------------------------------------------------------
Write-Section 'Windows Terminal'
$terminalSettings = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
) | Where-Object { Test-Path $_ }

function Add-NoLogo([string]$CommandLine) {
    if ($CommandLine -match '(?i)\s-NoLogo\b') { return $CommandLine }
    # Insert right after the executable: anything after -Command/-File belongs to them
    if ($CommandLine -match '^\s*("[^"]*"|\S+)(.*)$') {
        return "$($Matches[1]) -NoLogo$($Matches[2])"
    }
    return "$CommandLine -NoLogo"
}

# Update in place when present so settings.json keeps its key order
function Set-Prop($Object, [string]$Name, $Value) {
    if ($Object.PSObject.Properties[$Name]) {
        $Object.$Name = $Value
    } else {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    }
}

if (-not $terminalSettings) {
    Write-Warn 'No settings.json found. Open Windows Terminal once, close it, then re-run setup.ps1'
}
foreach ($path in $terminalSettings) {
    $settings = Get-Content -Raw $path | ConvertFrom-Json
    if ($null -eq $settings.profiles.list) {
        Write-Warn "Unexpected profiles layout in $path; skipped"
        continue
    }
    $list = @($settings.profiles.list)

    # PowerShell 7's entry appears only after Terminal has seen pwsh; add it if missing
    $ps7 = $list | Where-Object guid -eq $Pwsh7Guid
    if (-not $ps7) {
        $ps7 = [pscustomobject]@{
            guid   = $Pwsh7Guid
            hidden = $false
            name   = 'PowerShell'
            source = 'Windows.Terminal.PowershellCore'
        }
    }
    Set-Prop $ps7 'commandline' (Add-NoLogo ($ps7.commandline ?? 'pwsh.exe'))
    # It becomes the default profile below, which Terminal rejects while hidden
    Set-Prop $ps7 'hidden' $false

    $winPs = $list | Where-Object guid -eq $WinPsGuid
    if ($winPs) {
        $default = '%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe'
        Set-Prop $winPs 'commandline' (Add-NoLogo ($winPs.commandline ?? $default))
    }

    # Order: PowerShell 7 first, Windows PowerShell last, the rest unchanged
    $others = $list | Where-Object { $_.guid -notin $Pwsh7Guid, $WinPsGuid }
    $settings.profiles.list = @(@($ps7) + @($others) + @($winPs | Where-Object { $_ }))

    Set-Prop $settings 'defaultProfile' $Pwsh7Guid

    if ($fontFace) {
        if ($null -eq $settings.profiles.defaults) { Set-Prop $settings.profiles 'defaults' ([pscustomobject]@{}) }
        $defaults = $settings.profiles.defaults
        if ($null -eq $defaults.font) { Set-Prop $defaults 'font' ([pscustomobject]@{}) }
        Set-Prop $defaults.font 'face' $fontFace
    }

    $json = $settings | ConvertTo-Json -Depth 32
    if ($json -eq (Get-Content -Raw $path | ConvertFrom-Json | ConvertTo-Json -Depth 32)) {
        Write-Info "$path already configured"
        continue
    }
    Backup-File $path
    Set-Content -Path $path -Value $json
    Write-Info "Updated $path (default: PowerShell 7, order, -NoLogo, font: $(if ($fontFace) { $fontFace } else { 'unchanged' }))"
}

Write-Info 'Setup complete'

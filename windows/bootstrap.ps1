# bootstrap.ps1 - one-line entry point for a fresh Windows machine.
# Usage (Windows PowerShell or PowerShell 7):
#   irm https://raw.githubusercontent.com/ssspetrovic/dotfiles/main/windows/bootstrap.ps1 | iex
# Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

# Everything runs from Invoke-Bootstrap, called on the last line, so a truncated
# download never executes a partial script.
function Invoke-Bootstrap {
    $ErrorActionPreference = 'Stop'
    $repo = 'https://github.com/ssspetrovic/dotfiles.git'
    $raw = 'https://raw.githubusercontent.com/ssspetrovic/dotfiles/main'
    $dir = Join-Path $HOME '.dotfiles'

    function Write-Info($msg) { Write-Host "[bootstrap] $msg" -ForegroundColor Green }
    function Write-Warn($msg) { Write-Host "[bootstrap] $msg" -ForegroundColor Yellow }

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            # The repo isn't cloned yet, so fetch the shared helper on its own. It runs
            # in Windows PowerShell because Add-AppxPackage doesn't load in PowerShell 7.
            Write-Info 'winget not found; setting it up...'
            $helper = Join-Path ([IO.Path]::GetTempPath()) 'dotfiles-install-winget.ps1'
            Invoke-RestMethod "$raw/windows/install-winget.ps1" -OutFile $helper
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $helper
            $wingetExit = $LASTEXITCODE
            Remove-Item $helper -ErrorAction SilentlyContinue
            if ($wingetExit -ne 0) {
                throw 'Neither git nor winget found, and winget could not be set up. Install "App Installer" from the Microsoft Store, then re-run.'
            }
            $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                        [Environment]::GetEnvironmentVariable('Path', 'User')
        }
        Write-Info 'Installing git...'
        winget install --id Git.Git --exact --source winget --silent `
            --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw "winget could not install Git (exit $LASTEXITCODE)" }
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                    [Environment]::GetEnvironmentVariable('Path', 'User')
    }

    if (Test-Path (Join-Path $dir '.git')) {
        Write-Info "dotfiles already cloned, pulling latest..."
        git -C $dir pull --ff-only
        if ($LASTEXITCODE -ne 0) { Write-Warn "Could not fast-forward $dir; continuing with the existing checkout" }
    } else {
        Write-Info "Cloning dotfiles to $dir..."
        git clone $repo $dir
        if ($LASTEXITCODE -ne 0) { throw 'git clone failed' }
    }

    Write-Info 'Handing off to windows/install.ps1...'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir 'windows\install.ps1')
    # throw, not exit: under `irm | iex` exit would close the user's shell
    if ($LASTEXITCODE -ne 0) { throw "windows/install.ps1 failed (exit $LASTEXITCODE)" }
}

Invoke-Bootstrap

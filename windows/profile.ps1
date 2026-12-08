# profile.ps1 — PowerShell 7 profile, loaded from $PROFILE by a stub that
# windows/setup.ps1 writes. Edit this file in the repo; changes apply to new shells.

# ── prompt (oh-my-posh) ─────────────────────────────────────────────────────
# setup.ps1 downloads the chosen theme here; without it oh-my-posh uses its default.
$ompTheme = Join-Path $HOME '.config\ohmyposh\theme.omp.json'
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    if (Test-Path $ompTheme) {
        oh-my-posh init pwsh --config $ompTheme | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}

# ── autocomplete (PSReadLine) ───────────────────────────────────────────────
Import-Module PSReadLine

# Parameter-name suggestions from tab completion (on top of history)
if (Get-Module CompletionPredictor -ListAvailable) {
    Import-Module CompletionPredictor
}

# Predictions need a real console; skip them when output is redirected (scripts, CI)
if (-not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource HistoryAndPlugin
    Set-PSReadLineOption -PredictionViewStyle ListView   # F2 toggles List/Inline
}
Set-PSReadLineOption -HistoryNoDuplicates
Set-PSReadLineOption -MaximumHistoryCount 10000

# Tab: menu of completions (Ctrl+Space also shows descriptions)
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete

# Up/Down: search history for lines starting with what's typed
Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# Right accepts the whole suggestion, Ctrl+Right the next word
Set-PSReadLineKeyHandler -Key RightArrow      -Function ForwardChar
Set-PSReadLineKeyHandler -Key Ctrl+RightArrow -Function ForwardWord

# ── native completers ───────────────────────────────────────────────────────
if (Get-Command winget -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName winget -ScriptBlock {
        param($wordToComplete, $commandAst, $cursorPosition)
        [Console]::InputEncoding = [Console]::OutputEncoding = $OutputEncoding = [System.Text.Utf8Encoding]::new()
        $word = $wordToComplete.Replace('"', '""')
        $ast = $commandAst.ToString().Replace('"', '""')
        winget complete --word="$word" --commandline "$ast" --position $cursorPosition | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
    }
}

# ── machine-specific overrides (not in the repo) ────────────────────────────
$localProfile = Join-Path $HOME '.profile.local.ps1'
if (Test-Path $localProfile) { . $localProfile }

Remove-Variable ompTheme, localProfile -ErrorAction SilentlyContinue

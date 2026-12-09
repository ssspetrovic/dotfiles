# dotfiles

Personal development environment for macOS, common Linux distros and Windows.

**Stack:** zsh · vim · tmux · pure · chezmoi · Homebrew
**Windows:** PowerShell 7 · oh-my-posh · PSReadLine · Windows Terminal · winget ([see below](#windows))

---

## Quick Start

### Fresh machine (curl bootstrap)

```bash
curl -fsSL https://raw.githubusercontent.com/ssspetrovic/dotfiles/main/bootstrap.sh | bash
```

This will:
1. Install `git` via the native package manager if missing
2. Clone this repo to `~/.dotfiles`
3. Run `install.sh` — which handles everything including plugins

### Already cloned

```bash
cd ~/.dotfiles
bash install.sh
```

### Just the dotfiles (no package installs)

```bash
cd ~/.dotfiles
bash scripts/apply_dotfiles.sh
```

---

## Supported Platforms

| Platform | Native package manager |
| -------- | ---------------------- |
| macOS    | `xcode-select` + Homebrew |
| Debian / Ubuntu | `apt-get` |
| Fedora   | `dnf` |
| Arch Linux | `pacman` |
| openSUSE / SUSE | `zypper` |
| Windows 10 / 11 | `winget` (separate PowerShell flow, see [Windows](#windows)) |

Unsupported Linux distros fail fast with a clear message instead of guessing the wrong package manager.

---

## What Gets Installed

### Native package manager
Core system tools only: `git`, `curl`, `wget`, `zsh`, `vim`, `tmux`, plus `htop` and the clipboard tools `xclip` / `wl-clipboard` (skipped on RHEL-family distros, where they live in EPEL) and the platform compiler toolchain:

- Debian / Ubuntu: `build-essential`
- Fedora: `gcc`, `gcc-c++`, `make`
- Arch Linux: `base-devel`
- openSUSE / SUSE: `patterns-devel-base-devel_basis`
- macOS: Xcode Command Line Tools via `xcode-select`

### Homebrew (all platforms)
Dev tooling via `brew/Brewfile`. Highlights:

| Tool        | Purpose                                            |
| ----------- | -------------------------------------------------- |
| `pure`      | Minimal zsh prompt                                 |
| `zoxide`    | Smarter `cd`                                       |
| `eza`       | Modern `ls`                                        |
| `bat`       | `cat` with syntax highlighting                     |
| `ripgrep`   | Fast `grep`                                        |
| `fd`        | Fast `find`                                        |
| `fzf`       | Fuzzy finder                                       |
| `delta`     | Better git diffs                                   |
| `mise`      | Runtime version manager (replaces nvm/pyenv/rbenv) |
| `lazygit`   | Terminal git UI                                    |
| `gh`        | GitHub CLI                                         |
| `kubectl`   | Kubernetes CLI                                     |
| `helm`      | Kubernetes package manager                         |
| `k9s`       | Terminal Kubernetes UI                             |
| `btop`      | Modern top                                         |
| `fastfetch` | Display OS logo and PC specs                       |

`chezmoi` is also installed via the Brewfile and is used by `install.sh` / `scripts/apply_dotfiles.sh` to manage the dotfiles themselves.

Homebrew is detected from the active `PATH`, Apple Silicon (`/opt/homebrew`), Intel macOS (`/usr/local`), standard Linuxbrew (`/home/linuxbrew/.linuxbrew`), and user-local Linuxbrew (`~/.linuxbrew`).

### dotfiles (via chezmoi)

| Target | Managed files                                                 |
| ------ | ------------------------------------------------------------- |
| `zsh`  | `~/.zshrc`, `~/.zshenv`, `~/.aliases.zsh`, `~/.functions.zsh` |
| `vim`  | `~/.vimrc`                                                    |
| `tmux` | `~/.tmux.conf`                                                |
| `git`  | `~/.gitconfig`, `~/.gitignore_global`                         |

---

## Directory Structure

```
dotfiles/
├── bootstrap.sh        # curl-able entry point
├── install.sh          # main orchestrator (runs all steps including plugins)
├── brew/
│   └── Brewfile        # all Homebrew packages
├── chezmoi/            # chezmoi source state for files under $HOME
│   ├── dot_aliases.zsh
│   ├── dot_functions.zsh
│   ├── dot_gitconfig
│   ├── dot_gitignore_global
│   ├── dot_tmux.conf
│   ├── dot_vimrc
│   ├── dot_zshenv
│   └── dot_zshrc
├── os/
│   ├── macos.sh        # macOS defaults
│   ├── ubuntu.sh       # Ubuntu extras (locale, etc.)
│   └── fedora.sh       # Fedora extras
├── scripts/
│   ├── brew_shellenv.sh # shared Homebrew discovery helper
│   ├── detect_os.sh    # sets $OS / $DISTRO
│   ├── apply_dotfiles.sh
│   ├── install_brew.sh
│   └── install_packages.sh
└── windows/            # Windows flow (PowerShell, independent of the above)
    ├── bootstrap.ps1   # irm-able entry point
    ├── install.ps1     # winget packages, then runs setup.ps1 in PowerShell 7
    ├── install-winget.ps1 # registers or installs winget if it's missing
    ├── setup.ps1       # modules, theme, $PROFILE stub, font, Windows Terminal
    ├── profile.ps1     # the PowerShell 7 profile
    └── winget-packages.txt
```

---

## Windows

The Windows setup is a separate PowerShell flow; the bash/chezmoi steps above don't run on Windows.

### Fresh machine

In Windows PowerShell (or PowerShell 7):

```powershell
irm https://raw.githubusercontent.com/ssspetrovic/dotfiles/main/windows/bootstrap.ps1 | iex
```

This installs `git` with winget if missing, clones this repo to `~/.dotfiles`, and runs `windows/install.ps1`.

### Already cloned

```powershell
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\install.ps1
```

Options: `-Theme <name>` picks another [oh-my-posh theme](https://ohmyposh.dev/docs/themes) (default `clean-detailed`); `-SkipPackages` skips winget and only re-applies configuration. `setup.ps1` can also be run on its own with `pwsh -NoProfile -File`.

### Manual prerequisites

`install.ps1` (and `bootstrap.ps1`) do all of this automatically. These are the same steps done by hand, for when the installer stops with a warning or you want to prepare a machine yourself. Run them in a normal (non-admin) PowerShell window.

1. **Check that winget works.** winget comes with the "App Installer" app.

   ```powershell
   winget --version
   ```

   If the command isn't found, install or update [App Installer](https://apps.microsoft.com/detail/9NBLGGH4NNS1) from the Microsoft Store, then open a new window. winget is a normal program, so the execution policy below doesn't affect it.

2. **Install PowerShell 7.** Windows only ships Windows PowerShell 5.1; the profile here is for PowerShell 7 (`pwsh`).

   ```powershell
   winget install --id Microsoft.PowerShell --exact --source winget
   ```

   Accept the admin prompt, then open a new window and check with `pwsh --version`.

3. **Allow local scripts (execution policy).** The policy decides whether `.ps1` files, including `$PROFILE`, may run. `RemoteSigned` runs your own local scripts and only requires a signature on files downloaded from the internet. Windows PowerShell and PowerShell 7 each keep their own setting, so set it in both:

   ```powershell
   powershell -NoProfile -Command "Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force"
   ```

   ```powershell
   pwsh -NoProfile -Command "Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force"
   ```

   Check the result in each shell with `Get-ExecutionPolicy -List`. If `MachinePolicy` or `UserPolicy` shows a value, Group Policy controls it (common on work machines) and these commands can't change it; ask your IT admin.

4. **Unblock the repo if you downloaded it as a ZIP** (not needed for `git clone`). Windows marks downloaded files as coming from the internet, and `RemoteSigned` blocks them:

   ```powershell
   Get-ChildItem -Recurse $HOME\.dotfiles | Unblock-File
   ```

5. **Run the installer** as shown in [Already cloned](#already-cloned).

### What it does

| Step | Details |
| ---- | ------- |
| Unblock | Runs `Unblock-File` on the repo, so a ZIP download doesn't stop `profile.ps1` from loading |
| Execution policy | Sets `CurrentUser` to `RemoteSigned` in both Windows PowerShell and PowerShell 7 (they keep separate settings) when scripts are blocked; leaves `AllSigned` and Group Policy settings alone |
| winget setup | If winget is missing: registers App Installer for this user, or installs winget with the `Microsoft.WinGet.Client` module (`windows/install-winget.ps1`) |
| winget | Packages in `windows/winget-packages.txt`: Git, PowerShell 7, Windows Terminal, oh-my-posh, GitHub CLI |
| PowerShell modules | `CompletionPredictor` (parameter suggestions while typing) |
| oh-my-posh theme | Downloads the chosen theme to `~/.config/ohmyposh/theme.omp.json` |
| Profile | Writes a stub to `$PROFILE` (PowerShell 7) that dot-sources `windows/profile.ps1` |
| Font | Uses Cascadia Code NF or CaskaydiaCove Nerd Font if installed, otherwise installs CaskaydiaCove Nerd Font; the Terminal font is left alone if that fails |
| Windows Terminal | Default profile → PowerShell 7; order: PowerShell 7 first, Windows PowerShell last; `-NoLogo` on both; font face |

Existing `$PROFILE` and `settings.json` files are backed up as `*.bak-<timestamp>` before they are changed. Re-running is safe: unchanged files are left alone. Only the keys listed above are changed in `settings.json`; colour schemes, other profiles and their settings keep their values. The file is rewritten as plain JSON, so comments and custom formatting are lost (the `.bak` copy keeps them).

### Themes and licensing

oh-my-posh themes are **not** committed to this repo. They are MIT-licensed files from [JanDeDobbeleer/oh-my-posh](https://github.com/JanDeDobbeleer/oh-my-posh), downloaded at setup time from the tag matching the installed oh-my-posh version. To use a theme of your own instead, put it in `~/.config/ohmyposh/theme.omp.json` and run with `-Theme none`, which skips the download and keeps that file.

### PowerShell key bindings

| Key | Action |
| --- | ------ |
| *(typing)* | Suggestion list from history + parameter names |
| `F2` | Toggle list / inline suggestions |
| `→` / `Ctrl+→` | Accept suggestion / next word |
| `Tab` | Completion menu (commands, parameters, paths) |
| `Ctrl+Space` | Completion menu with descriptions |
| `↑` / `↓` | History search for lines starting with the typed text |

Machine-specific PowerShell settings go in `~/.profile.local.ps1`, which the profile loads if it exists.

---

## Per-Machine Configuration

Some things intentionally don't live in this repo:

### Git identity
`~/.gitconfig` includes `~/.gitconfig.local` which is machine-specific and never committed:

```ini
# ~/.gitconfig.local
[user]
  name = Your Name
  email = you@example.com

# work machine example:
# [url "git@github.com-work:"]
#   insteadOf = git@github.com:
```

### Machine-specific zsh config
Add a `~/.zshrc.local` for anything machine-specific. It is sourced at the end of `.zshrc` if it exists.

---

## Adding a New Tool

1. Create the chezmoi source entry mirroring the target path in `$HOME`:
   ```
   chezmoi/dot_config/newtool/config.toml
   ```
2. Run `bash scripts/apply_dotfiles.sh` to apply

---

## Updating

```bash
cd ~/.dotfiles
git pull
bash install.sh        # re-runs everything idempotently
```

Or just apply dotfiles:
```bash
bash scripts/apply_dotfiles.sh
```

Or update brew packages:
```bash
brew bundle --file=~/.dotfiles/brew/Brewfile
```

Or update vim/tmux plugins manually:
```bash
vim -Es -u ~/.vimrc +PlugUpdate +qall
~/.tmux/plugins/tpm/bin/update_plugins all
```

---

## Key Bindings Reference

### tmux (prefix: `Ctrl-a`)

The status bar shows prefix/copy-mode state plus CPU and RAM once TPM plugins have been installed with `prefix I`.

| Key              | Action                     |
| ---------------- | -------------------------- |
| `prefix \|`      | Split horizontal           |
| `prefix -`       | Split vertical             |
| `prefix h/j/k/l` | Navigate panes             |
| `prefix H/J/K/L` | Resize panes               |
| `prefix m`       | Toggle tmux mouse mode     |
| `prefix r`       | Reload config              |
| `prefix I`       | Install/update TPM plugins |

### vim (leader: `Space`)

| Key            | Action             |
| -------------- | ------------------ |
| `<leader>f`    | Fuzzy find files   |
| `<leader>b`    | Fuzzy find buffers |
| `<leader>g`    | Grep (ripgrep)     |
| `<leader>w`    | Save               |
| `Ctrl-h/j/k/l` | Navigate splits    |

### zsh

| Key        | Action                          |
| ---------- | ------------------------------- |
| `Ctrl-r`   | fzf history search              |
| `Ctrl-t`   | fzf file search                 |
| `Alt-c`    | fzf cd                          |
| `Esc Esc`  | Prepend sudo to current command |
| `z <name>` | zoxide jump                     |

---

## Troubleshooting

**chezmoi conflicts:** `scripts/apply_dotfiles.sh` runs `chezmoi apply --less-interactive`, so chezmoi will prompt before overwriting pre-existing targets or files changed since the last apply. Use `chezmoi diff --source ~/.dotfiles/chezmoi` to inspect the pending changes first.

**brew not found after install:** Run `exec zsh` or open a new terminal to pick up the updated PATH from `.zshenv`.

**Xcode Command Line Tools timeout on macOS:** If the macOS installer dialog is dismissed or stalls, complete `xcode-select --install` manually and re-run `bootstrap.sh` or `install.sh`.

**LDAP / SSSD users:** `usermod` only works for local `/etc/passwd` users. For directory-backed accounts, run `chsh -s /usr/bin/zsh` if your site allows it, or ask your admin to set `loginShell`.

**Running as root:** Homebrew does not support root, so `install.sh` skips Homebrew and the Brewfile when run as root (and applying dotfiles, unless chezmoi is already installed). A bare root shell also has no reliable target user, so it skips changing the login shell. Set `DOTFILES_TARGET_USER=<username>` if you intentionally need to manage another local user from root.

**Locale error on Ubuntu:** Run `sudo locale-gen en_US.UTF-8 && sudo update-locale LANG=en_US.UTF-8` then re-login.

**tmux copy on Linux / WSL:** `y` in copy mode and mouse selections pipe through `~/.local/bin/tmux-copy`, which uses `wl-copy` in Wayland sessions, `xclip`/`xsel` in X11 sessions, `pbcopy` on macOS and `clip.exe` on WSL without WSLg. Over SSH with none of those available, tmux falls back to OSC 52 if your terminal supports it.

**Icons look broken:** Install one of the Nerd Fonts (NF) and set it as the main font in your terminal of choice.

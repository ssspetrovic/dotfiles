#!/usr/bin/env bash
# bootstrap.sh — curl-able entry point
# Usage: curl -fsSL https://raw.githubusercontent.com/ssspetrovic/dotfiles/main/bootstrap.sh | bash
set -euo pipefail

DOTFILES_REPO="https://github.com/ssspetrovic/dotfiles.git"
DOTFILES_DIR="$HOME/.dotfiles"

# ── colours ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
info() { echo -e "${GREEN}[bootstrap]${NC} $*"; }
warning() { echo -e "${YELLOW}[bootstrap]${NC} $*"; }
error() {
  echo -e "${RED}[bootstrap]${NC} $*" >&2
  exit 1
}

as_root() {
  if [[ $(id -u) -eq 0 ]]; then
    "$@"
  elif command -v sudo &>/dev/null; then
    sudo "$@"
  else
    error "This step requires root privileges, but sudo is not installed"
  fi
}

# ── detect OS ─────────────────────────────────────────────────────────────────
detect_os() {
  if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "macos"
  elif [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    local os_id="${ID:-unknown}"
    local os_like=" ${ID_LIKE:-} "

    case "$os_id" in
      ubuntu | debian) echo "ubuntu" ;;
      fedora) echo "fedora" ;;
      arch) echo "arch" ;;
      opensuse* | suse | sles | sled) echo "opensuse" ;;
      *)
        case "$os_like" in
          *" debian "*) echo "ubuntu" ;;
          *" fedora "*) echo "fedora" ;;
          *" arch "*) echo "arch" ;;
          *" opensuse "* | *" suse "*) echo "opensuse" ;;
          *) error "Unsupported distro: $os_id. Supported: macOS, Debian/Ubuntu, Fedora, Arch, openSUSE/SUSE" ;;
        esac
        ;;
    esac
  else
    error "Cannot detect OS"
  fi
}

wait_for_clt() {
  local max_wait_seconds="${1:-600}"
  local waited=0

  while ! xcode-select -p &>/dev/null; do
    if (( waited >= max_wait_seconds )); then
      error "Xcode Command Line Tools did not finish within ${max_wait_seconds}s; complete the install manually and re-run bootstrap.sh"
    fi
    sleep 5
    waited=$((waited + 5))
  done
}

# ── install git if missing ─────────────────────────────────────────────────────
install_git() {
  # macOS ships a /usr/bin/git stub even without the Command Line Tools, so
  # `command -v git` is not enough there: check for the CLT themselves.
  if [[ "$OS" == "macos" ]]; then
    if xcode-select -p &>/dev/null; then
      info "Xcode Command Line Tools already installed"
    else
      info "Installing Xcode Command Line Tools..."
      xcode-select --install 2>/dev/null || true
      wait_for_clt
    fi
    return
  fi
  if command -v git &>/dev/null; then
    info "git already installed"
    return
  fi
  info "Installing git..."
  case "$OS" in
    ubuntu)
      as_root apt-get update -qq
      as_root apt-get install -y git
      ;;
    fedora) as_root dnf install -y git ;;
    arch) as_root pacman -Syu --needed --noconfirm git ;;
    opensuse)
      as_root zypper --non-interactive refresh
      as_root zypper --non-interactive install --no-recommends git
      ;;
  esac
}

# ── main ──────────────────────────────────────────────────────────────────────
# Everything runs from main, called on the last line, so a truncated
# `curl | bash` download never executes a partial script.
main() {
  OS=$(detect_os)
  info "Detected OS: $OS"

  install_git

  # ── clone or update dotfiles ──────────────────────────────────────────────
  if [[ -d "$DOTFILES_DIR/.git" ]]; then
    info "dotfiles already cloned, pulling latest..."
    if ! git -C "$DOTFILES_DIR" pull --ff-only; then
      warning "Could not fast-forward $DOTFILES_DIR (local changes or diverged history); continuing with the existing checkout"
    fi
  else
    info "Cloning dotfiles to $DOTFILES_DIR..."
    git clone "$DOTFILES_REPO" "$DOTFILES_DIR"
  fi

  # ── hand off to install.sh ────────────────────────────────────────────────
  info "Handing off to install.sh..."
  bash "$DOTFILES_DIR/install.sh"
}

main "$@"

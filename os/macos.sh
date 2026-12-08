#!/usr/bin/env bash
# os/macos.sh — macOS-specific extras and sensible defaults
set -euo pipefail

info() { echo -e "\033[0;32m[macos]\033[0m $*"; }

# `defaults write` targets the current user; under sudo that would be root.
if [[ $(id -u) -eq 0 ]]; then
  echo -e "\033[1;33m[macos]\033[0m Running as root: skipping macOS defaults (they would apply to root, not your user). Re-run without sudo." >&2
  exit 0
fi

info "Applying macOS defaults..."

# ── Finder ────────────────────────────────────────────────────────────────────
defaults write com.apple.finder AppleShowAllFiles -bool true    # show hidden files
defaults write com.apple.finder ShowPathbar -bool true          # show path bar
defaults write com.apple.finder ShowStatusBar -bool true        # show status bar
defaults write NSGlobalDomain AppleShowAllExtensions -bool true # show all extensions

# ── Dock ──────────────────────────────────────────────────────────────────────
defaults write com.apple.dock autohide -bool true      # auto-hide dock
defaults write com.apple.dock show-recents -bool false # no recent apps
defaults write com.apple.dock tilesize -int 48

# ── Keyboard ──────────────────────────────────────────────────────────────────
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false # key repeat over accents

# ── Trackpad ──────────────────────────────────────────────────────────────────
# tap to click: built-in trackpad, external Magic Trackpad, and the login-window/global setting
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# ── Screenshots ───────────────────────────────────────────────────────────────
defaults write com.apple.screencapture location -string "$HOME/Desktop"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true

# ── Activity Monitor ──────────────────────────────────────────────────────────
defaults write com.apple.ActivityMonitor ShowCategory -int 0 # show all processes

# ── apply ─────────────────────────────────────────────────────────────────────
killall Finder Dock SystemUIServer 2>/dev/null || true

info "macOS defaults applied (log out and back in for keyboard and trackpad settings to take effect)"

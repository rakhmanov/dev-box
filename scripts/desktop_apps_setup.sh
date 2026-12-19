#!/usr/bin/env bash
set -e

# Everyday desktop apps for someone coming from Windows:
# GNOME Tweaks, Extension Manager, codecs, VLC, Flatpak + Flathub,
# GNOME Camera, Google Chrome, VS Code.

source "$(dirname "$0")/../_bootstrap.sh"
source "$DEVBOX_ROOT/scripts/static/require_desktop.sh"
require_desktop "desktop apps"

sudo apt update
sudo apt install -y gnome-tweaks gnome-shell-extension-manager \
  ubuntu-restricted-extras vlc flatpak gnome-software-plugin-flatpak \
  p7zip-full

flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
# GNOME Camera (works with UVC webcams out of the box)
flatpak install -y --noninteractive flathub org.gnome.Snapshot

if ! command -v google-chrome >/dev/null 2>&1; then
  tmp="$(mktemp -d)"
  wget -q -O "$tmp/chrome.deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  # The package adds Google's apt repo, so Chrome updates with apt afterwards.
  sudo apt install -y "$tmp/chrome.deb"
  rm -rf "$tmp"
fi

if ! command -v code >/dev/null 2>&1; then
  sudo snap install code --classic
fi

# Firmware (BIOS, fingerprint, etc.) through LVFS; listing only, apply with: fwupdmgr update
fwupdmgr refresh --force >/dev/null 2>&1 || true
fwupdmgr get-updates || true

echo "Desktop apps done. Log out and back in so Flatpak apps show in the app grid."

#!/usr/bin/env bash
set -e

# GNOME settings that trip up people coming from Windows.

source "$(dirname "$0")/../_bootstrap.sh"
source "$DEVBOX_ROOT/scripts/static/require_desktop.sh"
require_desktop "desktop tweaks"

POWER=org.gnome.settings-daemon.plugins.power

# Laptops with an ambient light sensor ship with "Automatic Screen Brightness"
# on, which makes brightness jump around. Turn it off.
if gsettings get "$POWER" ambient-enabled >/dev/null 2>&1; then
  gsettings set "$POWER" ambient-enabled false
  echo "Automatic screen brightness: off (Settings > Power to re-enable)."
fi

# Touchpad scrolling is deliberately left alone: Ubuntu's default (natural
# scrolling) already matches the Windows precision-touchpad default.

echo "Tip: Shift + brightness keys changes brightness in fine steps."

#!/usr/bin/env bash
set -e

# Windows-like desktop: ArcMenu (Start menu) + Dash to Panel (taskbar).
# Ubuntu Dock is disabled because it clashes with Dash to Panel.
# Undo: disable both in Extension Manager and re-enable Ubuntu Dock.
# Set ARCMENU_LAYOUT=windows for the Windows 10 style menu (default: 11).

source "$(dirname "$0")/../_bootstrap.sh"
source "$DEVBOX_ROOT/scripts/static/require_desktop.sh"
require_desktop "Windows-style layout"

EXTENSIONS=(arcmenu@arcmenu.com dash-to-panel@jderose9.github.com)

for uuid in "${EXTENSIONS[@]}"; do
  if gnome-extensions info "$uuid" >/dev/null 2>&1; then
    gnome-extensions enable "$uuid"
    echo "$uuid: already installed, enabled."
  else
    # Downloads from extensions.gnome.org for the running GNOME version and
    # loads it without a re-login. GNOME shows a confirmation dialog: click Install.
    echo "$uuid: confirm the install dialog GNOME shows."
    gdbus call --session --dest org.gnome.Shell.Extensions \
      --object-path /org/gnome/Shell/Extensions \
      --method org.gnome.Shell.Extensions.InstallRemoteExtension "$uuid" --timeout 300
  fi
done

gnome-extensions disable ubuntu-dock@ubuntu.com 2>/dev/null || true

ARCMENU_SCHEMAS="$HOME/.local/share/gnome-shell/extensions/arcmenu@arcmenu.com/schemas"
if [ -d "$ARCMENU_SCHEMAS" ]; then
  gsettings --schemadir "$ARCMENU_SCHEMAS" set org.gnome.shell.extensions.arcmenu \
    menu-layout "${ARCMENU_LAYOUT:-11}"
fi

echo "Windows-style layout done: Super opens the Start menu."

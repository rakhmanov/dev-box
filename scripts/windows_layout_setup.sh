#!/usr/bin/env bash
set -e

# Windows-like desktop: ArcMenu (Start menu) + Dash to Panel (taskbar).
# Ubuntu Dock is disabled because it clashes with Dash to Panel.
# Undo: disable both in Extension Manager and re-enable Ubuntu Dock.
# Menu: Windows 10 style (all apps list + pinned apps side by side, no
# frequent apps). Set ARCMENU_LAYOUT=11 for the Windows 11 style instead.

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
  arcmenu() { gsettings --schemadir "$ARCMENU_SCHEMAS" set org.gnome.shell.extensions.arcmenu "$@"; }

  arcmenu menu-layout "${ARCMENU_LAYOUT:-windows}"
  arcmenu windows-show-frequent-apps false
  arcmenu windows-show-pinned-apps true
  arcmenu eleven-show-frequent-apps false

  # First installed .desktop id of the candidates (deb vs snap names differ,
  # and 25.10+ replaced GNOME Terminal with Ptyxis). ArcMenu silently shows
  # nothing for an id that doesn't exist, which its defaults hit on 26.04.
  first_app() {
    local id dir
    for id in "$@"; do
      for dir in /usr/share/applications /var/lib/snapd/desktop/applications \
                 /var/lib/flatpak/exports/share/applications "$HOME/.local/share/applications"; do
        if [ -f "$dir/$id" ]; then echo "$id"; return 0; fi
      done
    done
    return 1
  }

  FILES=$(first_app org.gnome.Nautilus.desktop || true)
  TERMINAL=$(first_app org.gnome.Ptyxis.desktop org.gnome.Terminal.desktop || true)
  SETTINGS=$(first_app org.gnome.Settings.desktop || true)

  pins=""
  for id in \
    "$(first_app google-chrome.desktop || true)" \
    "$(first_app code_code.desktop code.desktop || true)" \
    "$FILES" "$TERMINAL" \
    "$(first_app firefox_firefox.desktop firefox.desktop || true)" \
    "$SETTINGS"; do
    if [ -n "$id" ]; then pins+="{'id': '$id'}, "; fi
  done
  pins+="{'id': 'gnome-extensions prefs arcmenu@arcmenu.com', 'name': 'ArcMenu Settings', 'icon': 'ArcMenu_ArcMenuIcon'}"
  # Only replace ArcMenu's defaults: never overwrite pins the user changed.
  if [ -z "$(dconf read /org/gnome/shell/extensions/arcmenu/pinned-apps)" ]; then
    arcmenu pinned-apps "[$pins]"
  fi

  shortcuts=""
  for id in "$FILES" "$TERMINAL" "$SETTINGS"; do
    if [ -n "$id" ]; then shortcuts+="{'id': '$id'}, "; fi
  done
  shortcuts="[${shortcuts%, }]"
  if [ -z "$(dconf read /org/gnome/shell/extensions/arcmenu/windows-layout-extra-shortcuts)" ]; then
    arcmenu windows-layout-extra-shortcuts "$shortcuts"
    arcmenu eleven-layout-extra-shortcuts "$shortcuts"
  fi
fi

echo "Windows-style layout done: Super opens the Start menu."

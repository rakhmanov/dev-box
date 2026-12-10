#!/usr/bin/env bash
set -e

# Adds a "Fish (dev-box)" profile to the desktop terminal so fish is one
# click away while the login shell (and the default profile) stay untouched.
#   Ubuntu 25.10+ : Ptyxis
#   Ubuntu 24.04  : GNOME Terminal
# Set DEVBOX_DEFAULT_PROFILE=1 to also make it the default profile.

source "$(dirname "$0")/../_bootstrap.sh"

if [ "$DEVBOX_ENV" != "desktop" ]; then
  echo "Not a desktop session ($DEVBOX_ENV): skipping terminal profile."
  exit 0
fi

FISH_BIN="$(command -v fish || true)"
if [ -z "$FISH_BIN" ]; then
  echo "fish is not installed. Run apt_prepare first."
  exit 1
fi

LABEL="Fish (dev-box)"
# Fixed id so re-running updates the same profile instead of adding another.
PROFILE_ID="de7b0f15000000000000000000000001"

# Appends $2 to the gsettings string-list key $1 if missing.
add_to_list() {
  local schema_key="$1" value="$2"
  local current
  current="$(gsettings get $schema_key)"
  if [[ "$current" == *"'$value'"* ]]; then
    return 0
  fi
  if [[ "$current" == "@as []" || "$current" == "[]" ]]; then
    gsettings set $schema_key "['$value']"
  else
    gsettings set $schema_key "${current%]}, '$value']"
  fi
}

configured=false

if gsettings list-schemas | grep -qx org.gnome.Ptyxis; then
  path="/org/gnome/Ptyxis/Profiles/$PROFILE_ID/"
  schema="org.gnome.Ptyxis.Profile:$path"
  gsettings set "$schema" label "$LABEL"
  gsettings set "$schema" use-custom-command true
  gsettings set "$schema" custom-command "$FISH_BIN"
  add_to_list "org.gnome.Ptyxis profile-uuids" "$PROFILE_ID"
  if [ "${DEVBOX_DEFAULT_PROFILE:-0}" = 1 ]; then
    gsettings set org.gnome.Ptyxis default-profile-uuid "$PROFILE_ID"
  fi
  echo "Ptyxis: added profile '$LABEL'."
  configured=true
fi

if gsettings list-schemas | grep -qx org.gnome.Terminal.ProfilesList; then
  uuid="${PROFILE_ID:0:8}-${PROFILE_ID:8:4}-${PROFILE_ID:12:4}-${PROFILE_ID:16:4}-${PROFILE_ID:20:12}"
  schema="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$uuid/"
  gsettings set "$schema" visible-name "$LABEL"
  gsettings set "$schema" use-custom-command true
  gsettings set "$schema" custom-command "$FISH_BIN"
  add_to_list "org.gnome.Terminal.ProfilesList list" "$uuid"
  if [ "${DEVBOX_DEFAULT_PROFILE:-0}" = 1 ]; then
    gsettings set org.gnome.Terminal.ProfilesList default "$uuid"
  fi
  echo "GNOME Terminal: added profile '$LABEL'."
  configured=true
fi

if [ "$configured" = false ]; then
  echo "No supported terminal found (Ptyxis or GNOME Terminal). Start fish manually with: $FISH_BIN"
fi

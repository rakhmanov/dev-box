#!/usr/bin/env bash
set -e

# Bootstrap
source "$(dirname "$0")/../_bootstrap.sh"
source "$(dirname "$0")/static/write_with_backup.sh"

FISH_BIN="$(command -v fish || true)"
if [ -z "$FISH_BIN" ]; then
  echo "fish is not installed. Run apt_prepare first."
  exit 1
fi

if ! grep -qFx "$FISH_BIN" /etc/shells; then
  echo "$FISH_BIN" | sudo tee -a /etc/shells >/dev/null
fi

# Make fish the shell you land in, without breaking the host:
#   wsl      - the distro is dedicated to dev work: bash execs fish
#   headless - server/SSH box: fish becomes the login shell
#   desktop  - login shell stays bash; a "Fish (dev-box)" terminal profile is
#              added instead (scripts/terminal_profile_setup.sh)
case "$DEVBOX_ENV" in
  wsl)
    if ! grep -q "exec fish" ~/.bashrc; then
      echo 'exec fish' >> ~/.bashrc
    fi
    ;;
  headless)
    if [ "$(basename "$SHELL")" != "fish" ]; then
      chsh -s "$FISH_BIN"
    fi
    ;;
  desktop)
    echo "Desktop session detected: leaving login shell as $(basename "$SHELL"); fish gets its own terminal profile."
    ;;
esac

mkdir -p "$HOME/.config/fish"

ALIASES_SRC="$DEVBOX_ROOT/scripts/static/.fish_aliases"
ALIASES_FILE="$HOME/.config/fish/aliases.fish"
if [ ! -f "$ALIASES_FILE" ] || ! grep -qF "$(head -n 1 "$ALIASES_SRC")" "$ALIASES_FILE"; then
  cat "$ALIASES_SRC" >> "$ALIASES_FILE"
fi

FISH_CONF_DIR="$HOME/.config/fish/conf.d"
mkdir -p "$FISH_CONF_DIR"

write_with_backup "$FISH_CONF_DIR/30-aliases.fish" <<'EOF'
if test -f ~/.config/fish/aliases.fish
  source ~/.config/fish/aliases.fish
end
EOF

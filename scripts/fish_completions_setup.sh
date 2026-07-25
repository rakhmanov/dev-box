#!/usr/bin/env bash
set -e

COMPLETIONS_DIR="$HOME/.config/fish/completions"
mkdir -p "$COMPLETIONS_DIR"

write_placeholder() {
  local file="$1"
  local tool="$2"
  cat >"$file" <<EOF
# Auto-generated placeholder.
# '$tool' is not available, or its completion generation failed.
# Re-run bootstrap (or this script) after installing/fixing '$tool'.
EOF
}

resolve_command() {
  local tool="$1"

  if command -v "$tool" >/dev/null 2>&1; then
    command -v "$tool"
    return 0
  fi

  if [ -x "$HOME/.local/bin/mise" ] && "$HOME/.local/bin/mise" which "$tool" >/dev/null 2>&1; then
    "$HOME/.local/bin/mise" which "$tool"
    return 0
  fi

  return 1
}

# Resolves $tool and runs it with the given completion args, writing $file.
# Falls back to a placeholder if the tool can't be resolved OR the command
# fails (e.g. Docker Desktop leaves a `docker` shim on PATH in every WSL
# distro even when that distro's integration is off, so it resolves fine but
# errors out when run).
generate_completion() {
  local tool="$1" file="$2"
  shift 2
  local bin
  if bin="$(resolve_command "$tool")" && "$bin" "$@" >"$file" 2>/dev/null; then
    return 0
  fi
  write_placeholder "$file" "$tool"
}

generate_completion docker "$COMPLETIONS_DIR/docker.fish" completion fish

if mise_bin="$(resolve_command mise)" && "$mise_bin" completion fish >"$COMPLETIONS_DIR/mise.fish" 2>/dev/null; then
  :
elif [ -x "$HOME/.local/bin/mise" ] && "$HOME/.local/bin/mise" completion fish >"$COMPLETIONS_DIR/mise.fish" 2>/dev/null; then
  :
else
  write_placeholder "$COMPLETIONS_DIR/mise.fish" "mise"
fi

generate_completion starship "$COMPLETIONS_DIR/starship.fish" completions fish
generate_completion task "$COMPLETIONS_DIR/task.fish" --completion fish

#!/usr/bin/env bash
set -e

# This file must be included in all other shells to save time

DEVBOX_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DEVBOX_ROOT

# Path additions
[ -f "$HOME/.path_additions" ] && source "$HOME/.path_additions"

# Function to write single time to file
source "$DEVBOX_ROOT/scripts/static/add_once_to_file.sh"

# Detect wsl / desktop / headless (sets DEVBOX_ENV)
source "$DEVBOX_ROOT/scripts/static/detect_env.sh"

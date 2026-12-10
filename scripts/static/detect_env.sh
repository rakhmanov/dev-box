# Sets and exports DEVBOX_ENV to one of:
#   wsl      - Ubuntu running under WSL
#   desktop  - Ubuntu with a graphical desktop session (GNOME etc.)
#   headless - anything else (server, SSH-only box, container)
#
# Override detection by setting DEVBOX_ENV before running, e.g.
#   DEVBOX_ENV=headless just bootstrap
detect_devbox_env() {
  if [ -n "${DEVBOX_ENV:-}" ]; then
    export DEVBOX_ENV
    return 0
  fi

  if grep -qi microsoft /proc/version 2>/dev/null; then
    DEVBOX_ENV=wsl
  elif [ -n "${XDG_CURRENT_DESKTOP:-}" ] && command -v gsettings >/dev/null 2>&1; then
    DEVBOX_ENV=desktop
  else
    DEVBOX_ENV=headless
  fi
  export DEVBOX_ENV
}

detect_devbox_env

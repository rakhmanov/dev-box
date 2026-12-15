# Exit (successfully) unless running on a desktop session.
# Source after _bootstrap.sh. Usage: require_desktop "what is skipped"
require_desktop() {
  if [ "$DEVBOX_ENV" != "desktop" ]; then
    echo "Not a desktop session ($DEVBOX_ENV): skipping $1."
    exit 0
  fi
}

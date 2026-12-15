#!/usr/bin/env bash
set -e

# Docker from Ubuntu's own packages, plus the groups needed to hand the
# AMD GPU (/dev/dri, /dev/kfd) and NPU (/dev/accel) to containers.

source "$(dirname "$0")/../_bootstrap.sh"

sudo apt update
sudo apt install -y docker.io docker-compose-v2 docker-buildx

if [ "$DEVBOX_ENV" != "wsl" ]; then
  sudo systemctl enable --now docker
fi

# docker: run docker without sudo (root-equivalent group)
# render/video: access GPU/NPU device nodes
for g in docker render video; do
  if getent group "$g" >/dev/null; then
    sudo usermod -aG "$g" "$USER"
  fi
done

echo "Docker installed. Log out and back in so the new groups apply."
echo "Then check GPU access from a container with: just gpu_check"

#!/usr/bin/env bash
set -e

# Runs rocminfo in a throwaway container to prove it can see the AMD GPU.
# Groups are passed by numeric GID: the container image has no "render"
# group, so --group-add render fails with "Unable to find group render".

if [ ! -e /dev/kfd ]; then
  echo "/dev/kfd not found: no AMD GPU compute device on this host."
  exit 1
fi

VIDEO_GID="$(getent group video | cut -d: -f3)"
RENDER_GID="$(getent group render | cut -d: -f3)"

DOCKER=docker
docker info >/dev/null 2>&1 || DOCKER="sudo docker"

$DOCKER run --rm \
  --device /dev/kfd --device /dev/dri \
  --group-add "$VIDEO_GID" --group-add "$RENDER_GID" \
  --security-opt seccomp=unconfined \
  ubuntu:26.04 bash -c 'apt-get update -qq && apt-get install -y -qq rocminfo >/dev/null 2>&1 && rocminfo | grep -E "Marketing Name|Name: +gfx"'

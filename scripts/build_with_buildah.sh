#!/usr/bin/env bash
# builds a Dockerfile with Buildah, in a container of the Docker daemon in use, and saves the result as a Docker archive
# the context is empty, because no sample copies a file
set -euo pipefail

if [[ $# -ne 3 || -z "${BUILDAH_IMAGE:-}" ]]; then
  echo "Usage: BUILDAH_IMAGE=<image> scripts/build_with_buildah.sh <dockerfile> <tag> <archive>" >&2
  exit 1
fi

# Buildah creates a user namespace, which the default profiles of Docker refuse, and mounts its layers with FUSE
# these options only apply to this container, and never give it full privileges
# the archive goes through the standard output, so that the container mounts nothing from the job
docker run --rm --interactive \
  --security-opt seccomp=unconfined \
  --security-opt apparmor=unconfined \
  --device /dev/fuse \
  --env "TAG=$2" \
  "$BUILDAH_IMAGE" bash -c '
    set -euo pipefail
    mkdir /tmp/context
    cat > /tmp/context/Dockerfile
    buildah --version >&2
    buildah build --isolation chroot --tag "$TAG" /tmp/context >&2
    buildah push --quiet "$TAG" "docker-archive:/tmp/image.tar:${TAG}" >&2
    cat /tmp/image.tar
  ' < "$1" > "$3"

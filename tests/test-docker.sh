#!/usr/bin/env bash
# Module: Docker-based end-to-end test harness.
set -euo pipefail

# Builds a disposable container and runs the local test harness inside it.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_NAME="mac-setup-test"

cd "$ROOT_DIR"

if docker buildx version >/dev/null 2>&1; then
  DOCKER_BUILDKIT=1 docker build -f tests/Dockerfile -t "$IMAGE_NAME" .
else
  echo "Buildx not available; falling back to legacy builder."
  DOCKER_BUILDKIT=0 docker build -f tests/Dockerfile -t "$IMAGE_NAME" .
fi
docker run --rm "$IMAGE_NAME"

docker rmi "$IMAGE_NAME" >/dev/null 2>&1 || true

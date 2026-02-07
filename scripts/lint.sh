#!/usr/bin/env bash
# Module: Shellcheck + shfmt helper.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

files=(
  "$ROOT_DIR/install.sh"
  "$ROOT_DIR/bin/bootstrap-mac"
  "$ROOT_DIR/lib/common.sh"
  "$ROOT_DIR/lib/brew.sh"
  "$ROOT_DIR/lib/docker.sh"
  "$ROOT_DIR/lib/zsh.sh"
  "$ROOT_DIR/lib/verify.sh"
  "$ROOT_DIR/config.sh"
  "$ROOT_DIR/config/brew.sh"
  "$ROOT_DIR/config/zsh.sh"
  "$ROOT_DIR/config/docker.sh"
  "$ROOT_DIR/tests/test-local.sh"
  "$ROOT_DIR/tests/test-docker.sh"
  "$ROOT_DIR/tests/stubs/brew"
  "$ROOT_DIR/tests/stubs/curl"
  "$ROOT_DIR/tests/stubs/_stub"
)

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "${files[@]}"
else
  echo "WARNING: shellcheck not found; skipping."
fi

if command -v shfmt >/dev/null 2>&1; then
  shfmt -w -i 2 -ci -sr "${files[@]}"
else
  echo "WARNING: shfmt not found; skipping."
fi

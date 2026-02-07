#!/usr/bin/env bash
# Module: Local test harness (stubbed tools, isolated HOME).
set -euo pipefail

# Runs the installer with stubbed tools in an isolated HOME directory.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_HOME="$ROOT_DIR/tests/test-home"
TEST_LOG="$ROOT_DIR/tests/test-local.log"
TEST_LIST_LOG="$ROOT_DIR/tests/test-list.log"
TEST_CHECK_LOG="$ROOT_DIR/tests/test-check.log"
TEST_UNINSTALL_LOG="$ROOT_DIR/tests/test-uninstall.log"

rm -rf "$TEST_HOME"
mkdir -p "$TEST_HOME"

export HOME="$TEST_HOME"
export PATH="$ROOT_DIR/tests/stubs:$PATH"
export SCRIPT_DIR="$ROOT_DIR"
export MAC_SETUP_TEST=1

bash "$ROOT_DIR/install.sh" > "$TEST_LOG" 2>&1

# Ensure list/check modes run without errors in test mode.
bash "$ROOT_DIR/install.sh" --list > "$TEST_LIST_LOG" 2>&1
bash "$ROOT_DIR/install.sh" --check > "$TEST_CHECK_LOG" 2>&1

# Assertions
if [ ! -f "$HOME/.zshrc" ]; then
  echo "FAIL: .zshrc was not created"
  exit 1
fi

if [ ! -f "$HOME/.zshrc.local" ]; then
  echo "FAIL: .zshrc.local was not created"
  exit 1
fi

if ! grep -q 'ZSH_THEME="gentoo"' "$HOME/.zshrc"; then
  echo "FAIL: gentoo theme not set in .zshrc"
  exit 1
fi

if ! grep -q 'source ~/.zshrc.local' "$HOME/.zshrc"; then
  echo "FAIL: .zshrc does not source .zshrc.local"
  exit 1
fi

if ! grep -q 'fzf --zsh' "$HOME/.zshrc.local"; then
  echo "FAIL: fzf integration missing in .zshrc.local"
  exit 1
fi

if ! grep -q '.fzf-git.sh' "$HOME/.zshrc.local"; then
  echo "FAIL: fzf git extension missing in .zshrc.local"
  exit 1
fi

if ! grep -q 'kubectl completion zsh' "$HOME/.zshrc.local"; then
  echo "FAIL: kubectl completion missing in .zshrc.local"
  exit 1
fi

if ! grep -q '.kubectl_aliases' "$HOME/.zshrc.local"; then
  echo "FAIL: kubectl aliases sourcing missing in .zshrc.local"
  exit 1
fi

if ! grep -q 'google-cloud-sdk/path.zsh.inc' "$HOME/.zshrc.local"; then
  echo "FAIL: gcloud path.zsh.inc missing in .zshrc.local"
  exit 1
fi

if ! grep -q 'google-cloud-sdk/completion.zsh.inc' "$HOME/.zshrc.local"; then
  echo "FAIL: gcloud completion.zsh.inc missing in .zshrc.local"
  exit 1
fi

if ! grep -q 'CLOUDSDK_PYTHON' "$HOME/.zshrc.local"; then
  echo "FAIL: CLOUDSDK_PYTHON missing in .zshrc.local"
  exit 1
fi

if ! grep -q '.zshrc.personal' "$HOME/.zshrc.local"; then
  echo "FAIL: personal zshrc include missing in .zshrc.local"
  exit 1
fi

# Uninstall should remove the managed block.
bash "$ROOT_DIR/install.sh" --uninstall > "$TEST_UNINSTALL_LOG" 2>&1
if grep -q '# >>> mac-setup >>>' "$HOME/.zshrc.local"; then
  echo "FAIL: managed block not removed by uninstall"
  exit 1
fi

if [ ! -f "$HOME/.kubectl_aliases" ]; then
  echo "FAIL: kubectl aliases file not created"
  exit 1
fi

if [ ! -f "$HOME/.fzf-git.sh" ]; then
  echo "FAIL: fzf git extension file not created"
  exit 1
fi

if [ ! -f "$HOME/brew.log" ]; then
  echo "FAIL: brew.log not created"
  exit 1
fi

required=(python fzf kubernetes-cli kubectx colima docker docker-buildx minikube jq yq ripgrep fd bat k9s helm hashicorp/tap/terraform awscli kubie)
for pkg in "${required[@]}"; do
  if ! grep -q "install ${pkg}" "$HOME/brew.log"; then
    echo "FAIL: brew install for ${pkg} not recorded"
    exit 1
  fi
done

if ! grep -q "install --cask gcloud-cli" "$HOME/brew.log"; then
  echo "FAIL: brew install --cask gcloud-cli not recorded"
  exit 1
fi

echo "OK: All tests passed"

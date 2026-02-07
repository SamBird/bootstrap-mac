#!/usr/bin/env bash
# Module: Entry-point for macOS bootstrap installer.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Core helpers + configuration
source "$SCRIPT_DIR/lib/common.sh"

# Feature modules
source "$SCRIPT_DIR/lib/brew.sh"
source "$SCRIPT_DIR/lib/docker.sh"
source "$SCRIPT_DIR/lib/terminal.sh"
source "$SCRIPT_DIR/lib/zsh.sh"
source "$SCRIPT_DIR/lib/verify.sh"

main() {
  if [ "$MAC_SETUP_TEST" != "1" ]; then
    if [ "$(uname -s)" != "Darwin" ]; then
      echo "This installer targets macOS." >&2
      exit 1
    fi
  fi

  # Allow --config to override the config file path before loading defaults.
  local arg
  local next_is_config=0
  for arg in "$@"; do
    if [ "$next_is_config" = "1" ]; then
      CONFIG_FILE="$arg"
      next_is_config=0
      continue
    fi
    if [ "$arg" = "--config" ]; then
      next_is_config=1
    fi
  done

  if [ -f "$CONFIG_FILE" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_FILE"
  fi
  if [ -f "$CONFIG_DIR/brew.sh" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_DIR/brew.sh"
  fi
  if [ -f "$CONFIG_DIR/zsh.sh" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_DIR/zsh.sh"
  fi
  if [ -f "$CONFIG_DIR/docker.sh" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_DIR/docker.sh"
  fi
  if [ -f "$CONFIG_DIR/terminal.sh" ]; then
    # shellcheck disable=SC1090
    source "$CONFIG_DIR/terminal.sh"
  fi

  parse_args "$@"

  if [ "$NO_AUTO_UPDATE" = "1" ]; then
    export HOMEBREW_NO_AUTO_UPDATE=1
    export HOMEBREW_NO_ENV_HINTS=1
  fi

  if [ "$BREW_LOCK" = "1" ] && [ "$USE_BREWFILE" != "1" ]; then
    warn "--lock is enabled but --use-brewfile is not set (lock will be ignored)."
  fi

  TARGET_ZSH_THEME="${ZSH_THEME:-${TARGET_ZSH_THEME:-$TARGET_ZSH_THEME_DEFAULT}}"

  FORMULAE_DEFAULT=(python fzf kubernetes-cli kubectx colima docker docker-buildx minikube jq yq ripgrep fd bat k9s helm hashicorp/tap/terraform awscli kubie)
  CASKS_DEFAULT=(gcloud-cli)

  if ! declare -p FORMULAE >/dev/null 2>&1; then
    FORMULAE=("${FORMULAE_DEFAULT[@]}")
  fi

  if ! declare -p CASKS >/dev/null 2>&1; then
    CASKS=("${CASKS_DEFAULT[@]}")
  fi

  if [ "$RUN_VERIFY" = "0" ] && [ "${#ONLY_STEPS[@]}" -gt 0 ]; then
    if list_contains verify "${ONLY_STEPS[@]}"; then
      RUN_VERIFY=1
    fi
  fi

  if [ "$CHECK_ONLY" = "1" ]; then
    ONLY_STEPS=(verify)
    RUN_VERIFY=1
  fi

  if [ "$LIST_ONLY" = "1" ]; then
    list_plan
    exit 0
  fi

  if [ "$UNINSTALL" = "1" ]; then
    uninstall_zsh_managed
    summary
    exit 0
  fi

  run_step xcode ensure_xcode_cli
  run_step homebrew ensure_homebrew
  run_step brew install_brew_packages
  run_step docker configure_docker_cli_plugins
  run_step ohmyzsh install_oh_my_zsh
  run_step aliases install_kubectl_aliases
  run_step zshrc configure_zsh
  run_step terminal configure_terminal_profile
  if [ "$RUN_VERIFY" = "1" ]; then
    run_step verify verify_install
  fi

  summary
}

main "$@"

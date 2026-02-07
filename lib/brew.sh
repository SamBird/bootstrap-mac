# Module: Homebrew and package installation helpers.

ensure_xcode_cli() {
  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Skipping Xcode Command Line Tools check."
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    if xcode-select -p >/dev/null 2>&1; then
      log "Xcode Command Line Tools already installed."
    else
      log "DRY-RUN: would trigger Xcode Command Line Tools installer."
    fi
    return
  fi

  if xcode-select -p >/dev/null 2>&1; then
    log "Xcode Command Line Tools already installed."
    return
  fi

  log "Xcode Command Line Tools not found. Triggering installer..."
  xcode-select --install >/dev/null 2>&1 || true
  fail "Finish the Xcode Command Line Tools installation, then re-run this script."
}

ensure_homebrew() {
  # Installs Homebrew when missing; respects dry-run/test modes.
  if command_exists brew; then
    log "Homebrew already installed."
    return
  fi

  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Skipping Homebrew install."
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would install Homebrew."
    return
  fi

  log "Installing Homebrew..."
  local install_script
  install_script="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  NONINTERACTIVE=1 run_cmd /bin/bash -c "$install_script"

  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  else
    fail "Homebrew install finished, but brew was not found in /opt/homebrew or /usr/local."
  fi
}

install_brew_packages() {
  # Installs via Brewfile when enabled, otherwise uses inline lists.
  if ! command_exists brew; then
    fail "brew not found; cannot install packages."
  fi

  if [ "$DRY_RUN" = "1" ]; then
    if [ "$USE_BREWFILE" = "1" ]; then
      log "DRY-RUN: would run brew bundle using $BREWFILE"
    else
      log "DRY-RUN: would install formulae: ${FORMULAE[*]}"
      log "DRY-RUN: would install casks: ${CASKS[*]}"
    fi
    return
  fi

  if [ "$USE_BREWFILE" = "1" ]; then
    if [ ! -f "$BREWFILE" ]; then
      fail "Brewfile not found at $BREWFILE"
    fi
    log "Installing Homebrew packages via Brewfile..."
    if [ "$BREW_LOCK" = "1" ]; then
      run_cmd brew bundle --file "$BREWFILE" --lock
    else
      run_cmd brew bundle --file "$BREWFILE"
    fi
    return
  fi

  log "Installing Homebrew formulae..."
  for pkg in "${FORMULAE[@]}"; do
    if brew list --formula "$pkg" >/dev/null 2>&1; then
      log "- $pkg already installed."
    else
      log "- Installing $pkg"
      run_cmd brew install "$pkg"
    fi
  done

  log "Installing Homebrew casks..."
  for cask in "${CASKS[@]}"; do
    if brew list --cask "$cask" >/dev/null 2>&1; then
      log "- $cask already installed."
    else
      log "- Installing $cask"
      run_cmd brew install --cask "$cask"
    fi
  done
}

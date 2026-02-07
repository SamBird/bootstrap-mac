# Module: Zsh and shell configuration helpers.

ensure_cloudsdk_python_block() {
  # Pins gcloud to a supported python if available.
  local file="$1"
  local snippet
  snippet=$(cat <<'CLOUDSDK_EOF'

# Ensure gcloud uses a supported Python (avoid fallback to old system Python)
if command -v python3 >/dev/null 2>&1; then
  export CLOUDSDK_PYTHON="$(command -v python3)"
fi
CLOUDSDK_EOF
)
  ensure_block_snippet "$file" "# <<< mac-setup <<<" "CLOUDSDK_PYTHON" "$snippet"
}

ensure_gcloud_zsh_block() {
  # Prefer Google's official zsh init scripts; fallback to PATH when missing.
  local file="$1"
  local snippet
  snippet=$(cat <<'GCLOUD_EOF'

# gcloud CLI path and completion (Homebrew install)
if command -v brew >/dev/null 2>&1; then
  HOMEBREW_PREFIX="$(brew --prefix)"
  GCLOUD_PATH="$HOMEBREW_PREFIX/share/google-cloud-sdk/path.zsh.inc"
  GCLOUD_COMPLETION="$HOMEBREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc"
  if [ -f "$GCLOUD_PATH" ]; then
    source "$GCLOUD_PATH"
  else
    export PATH="$HOMEBREW_PREFIX/share/google-cloud-sdk/bin:$PATH"
  fi
  if [ -f "$GCLOUD_COMPLETION" ]; then
    source "$GCLOUD_COMPLETION"
  fi
fi
GCLOUD_EOF
)
  ensure_block_snippet "$file" "# <<< mac-setup <<<" "google-cloud-sdk/path.zsh.inc" "$snippet"
  # Clean legacy PATH-only line if present.
  if grep -Fq "google-cloud-sdk/bin" "$file"; then
    sed_in_place '/google-cloud-sdk\/bin/d' "$file"
    sed_in_place '/# gcloud extra components/d' "$file"
  fi
}

ensure_personal_zshrc_block() {
  # Allows user-specific overrides outside of the managed block.
  local file="$1"
  local snippet
  snippet=$(cat <<'PERSONAL_EOF'

# Optional personal overrides
if [ -f "$HOME/.zshrc.personal" ]; then
  source "$HOME/.zshrc.personal"
fi
PERSONAL_EOF
)
  ensure_block_snippet "$file" "# <<< mac-setup <<<" ".zshrc.personal" "$snippet"
}

ensure_fzf_git_block() {
  # Sources fzf-git.sh when present.
  local file="$1"
  local snippet
  snippet=$(cat <<'FZF_GIT_EOF'

# fzf git extension
if [ -f "$HOME/.fzf-git.sh" ]; then
  source "$HOME/.fzf-git.sh"
fi
FZF_GIT_EOF
)
  ensure_block_snippet "$file" "# <<< mac-setup <<<" ".fzf-git.sh" "$snippet"
}

install_oh_my_zsh() {
  # Installs Oh My Zsh in a non-interactive mode.
  if [ -d "$OH_MY_ZSH_DIR" ]; then
    log "Oh My Zsh already installed."
    return
  fi

  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Creating stub Oh My Zsh install."
    mkdir -p "$OH_MY_ZSH_DIR"
    cat > "$ZSHRC" <<'OHMYZSH_EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source $ZSH/oh-my-zsh.sh
OHMYZSH_EOF
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would install Oh My Zsh."
    return
  fi

  log "Installing Oh My Zsh..."
  RUNZSH=no CHSH=no run_cmd sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
}

set_zsh_theme() {
  # Forces the configured theme in ~/.zshrc.
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would configure .zshrc theme to $TARGET_ZSH_THEME"
    return
  fi

  if [ ! -f "$ZSHRC" ]; then
    log "Creating base .zshrc file."
    cat > "$ZSHRC" <<'ZSHRC_EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source $ZSH/oh-my-zsh.sh
ZSHRC_EOF
  fi

  if grep -q '^ZSH_THEME=' "$ZSHRC"; then
    sed_in_place "s/^ZSH_THEME=.*/ZSH_THEME=\"$TARGET_ZSH_THEME\"/" "$ZSHRC"
  else
    printf "\nZSH_THEME=\"%s\"\n" "$TARGET_ZSH_THEME" >> "$ZSHRC"
  fi
}

install_kubectl_aliases() {
  # Pulls a community-maintained alias pack for kubectl.
  if [ -f "$KUBECTL_ALIASES_FILE" ]; then
    log "kubectl aliases already present."
    return
  fi

  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Writing stub kubectl aliases."
    cat > "$KUBECTL_ALIASES_FILE" <<'ALIAS_EOF'
alias k='kubectl'
alias kg='kubectl get'
alias kgpo='kubectl get pod'
ALIAS_EOF
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would download kubectl aliases."
    return
  fi

  log "Installing kubectl aliases..."
  run_cmd curl -fsSL "$KUBECTL_ALIASES_URL" -o "$KUBECTL_ALIASES_FILE"
  chmod 0644 "$KUBECTL_ALIASES_FILE"
}

install_fzf_git_extension() {
  # Installs fzf-git.sh for git-specific fzf bindings.
  if [ -f "$FZF_GIT_FILE" ]; then
    log "fzf-git extension already present."
    return
  fi

  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Writing stub fzf-git extension."
    cat > "$FZF_GIT_FILE" <<'FZF_GIT_EOF'
# stub fzf-git.sh
FZF_GIT_EOF
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would install fzf-git extension."
    return
  fi

  log "Installing fzf-git extension..."
  run_cmd curl -fsSL "$FZF_GIT_URL" -o "$FZF_GIT_FILE"
  chmod 0644 "$FZF_GIT_FILE"
}

remove_managed_block() {
  local file="$1"
  if [ ! -f "$file" ]; then
    return
  fi
  if ! grep -q '# >>> mac-setup >>>' "$file"; then
    return
  fi
  local tmp
  tmp="$(mktemp "$TMP_DIR/remove.XXXXXX")"
  awk '
    /^# >>> mac-setup >>>/ {skip=1; next}
    /^# <<< mac-setup <<</ {skip=0; next}
    !skip {print}
  ' "$file" > "$tmp"
  mv "$tmp" "$file"
}

configure_zshrc_local() {
  # Writes a managed block in ~/.zshrc.local and keeps it idempotent.
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would update $LOCAL_ZSHRC"
    return
  fi

  backup_file "$LOCAL_ZSHRC"

  if [ ! -f "$LOCAL_ZSHRC" ]; then
    touch "$LOCAL_ZSHRC"
  fi

  if grep -q '# >>> mac-setup >>>' "$LOCAL_ZSHRC"; then
    if [ "$FORCE_ZSH" = "1" ]; then
      log "Rebuilding managed Zsh block."
      remove_managed_block "$LOCAL_ZSHRC"
    else
      log ".zshrc.local already configured."
    ensure_gcloud_zsh_block "$LOCAL_ZSHRC"
    ensure_cloudsdk_python_block "$LOCAL_ZSHRC"
    ensure_fzf_git_block "$LOCAL_ZSHRC"
    ensure_personal_zshrc_block "$LOCAL_ZSHRC"
    return
  fi
  fi

  cat >> "$LOCAL_ZSHRC" <<'LOCAL_EOF'

# >>> mac-setup >>>
# fzf shell integration (CTRL-R history search, CTRL-T, ALT-C)
if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

# fzf git extension
if [ -f "$HOME/.fzf-git.sh" ]; then
  source "$HOME/.fzf-git.sh"
fi

# kubectl completion
if command -v kubectl >/dev/null 2>&1; then
  source <(kubectl completion zsh)
fi

# kubectx/kubens shortcuts
if command -v kubectx >/dev/null 2>&1; then
  alias kctx=kubectx
fi
if command -v kubens >/dev/null 2>&1; then
  alias kns=kubens
fi

# kubectl aliases pack
if [ -f "$HOME/.kubectl_aliases" ]; then
  source "$HOME/.kubectl_aliases"
fi

# gcloud CLI path and completion (Homebrew install)
if command -v brew >/dev/null 2>&1; then
  HOMEBREW_PREFIX="$(brew --prefix)"
  GCLOUD_PATH="$HOMEBREW_PREFIX/share/google-cloud-sdk/path.zsh.inc"
  GCLOUD_COMPLETION="$HOMEBREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc"
  if [ -f "$GCLOUD_PATH" ]; then
    source "$GCLOUD_PATH"
  else
    export PATH="$HOMEBREW_PREFIX/share/google-cloud-sdk/bin:$PATH"
  fi
  if [ -f "$GCLOUD_COMPLETION" ]; then
    source "$GCLOUD_COMPLETION"
  fi
fi

# Ensure gcloud uses a supported Python (avoid fallback to old system Python)
if command -v python3 >/dev/null 2>&1; then
  export CLOUDSDK_PYTHON="$(command -v python3)"
fi

# Optional personal overrides
if [ -f "$HOME/.zshrc.personal" ]; then
  source "$HOME/.zshrc.personal"
fi
# <<< mac-setup <<<
LOCAL_EOF
}

configure_zshrc() {
  # Ensures ~/.zshrc sources ~/.zshrc.local for clean separation.
  backup_file "$ZSHRC"
  set_zsh_theme

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would ensure .zshrc sources .zshrc.local"
    return
  fi

  if [ ! -f "$ZSHRC" ]; then
    fail ".zshrc missing after setup."
  fi

  ensure_line "$ZSHRC" "source ~/.zshrc.local"
}

configure_zsh() {
  install_fzf_git_extension
  configure_zshrc_local
  configure_zshrc
}

uninstall_zsh_managed() {
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would remove managed Zsh block from $LOCAL_ZSHRC"
    return
  fi

  if [ -f "$LOCAL_ZSHRC" ]; then
    remove_managed_block "$LOCAL_ZSHRC"
    log "Removed managed block from $LOCAL_ZSHRC"
  else
    log "No $LOCAL_ZSHRC found; nothing to remove."
  fi
}

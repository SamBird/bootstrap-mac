# Module: Verification and summary helpers.

verify_install() {
  # Lightweight sanity checks for the main CLI tools and config files.
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: skipping verification."
    return
  fi

  log "Running verification checks..."
  local missing=0
  local cmds=(brew python3 fzf kubectl kubectx kubens colima docker docker-buildx minikube jq yq rg fd bat k9s helm terraform aws kubie gcloud)
  local cmd
  for cmd in "${cmds[@]}"; do
    if command_exists "$cmd"; then
      log "- $cmd: OK"
    else
      log "- $cmd: MISSING"
      missing=1
    fi
  done

  if [ -f "$ZSHRC" ] && grep -q 'source ~/.zshrc.local' "$ZSHRC"; then
    log "- .zshrc sources .zshrc.local: OK"
  else
    log "- .zshrc sources .zshrc.local: MISSING"
    missing=1
  fi

  if [ -f "$LOCAL_ZSHRC" ] && grep -q '# >>> mac-setup >>>' "$LOCAL_ZSHRC"; then
    log "- .zshrc.local mac-setup block: OK"
  else
    log "- .zshrc.local mac-setup block: MISSING"
    missing=1
  fi

  if [ "$missing" -ne 0 ]; then
    fail "Verification failed. Review the messages above."
  fi

  log "Verification passed."
}

summary() {
  log ""
  log "Setup complete."
  log "- Theme: $TARGET_ZSH_THEME"
  log "- Customizations: ~/.zshrc.local"
  if [ "$DRY_RUN" = "1" ]; then
    log "- Mode: dry-run"
  fi
  if [ "${#WARNINGS[@]}" -gt 0 ]; then
    log ""
    log "Warnings:"
    local warning
    for warning in "${WARNINGS[@]}"; do
      log "- $warning"
    done
  fi
  log ""
  log "Next steps:"
  log "1. Open a new terminal window or run: source ~/.zshrc"
  log "2. Start Colima when you want Docker: colima start"
  log "3. Initialize gcloud: gcloud init"
  log "4. Start minikube when needed: minikube start"
}

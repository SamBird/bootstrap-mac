# Module: Optional Terminal.app profile setup (not invoked by default).

: "${SCRIPT_DIR:?SCRIPT_DIR must be set before sourcing lib/terminal.sh}"

TERMINAL_PROFILE_NAME="${TERMINAL_PROFILE_NAME:-Bootstrap}"
TERMINAL_PROFILE_FILE="${TERMINAL_PROFILE_FILE:-$CONFIG_DIR/terminal/Bootstrap.terminal}"

is_terminal_placeholder_profile() {
  if [ ! -f "$TERMINAL_PROFILE_FILE" ]; then
    return 1
  fi
  grep -q "TerminalProfilePlaceholder" "$TERMINAL_PROFILE_FILE"
}

configure_terminal_profile() {
  if [ ! -f "$TERMINAL_PROFILE_FILE" ]; then
    warn "Terminal profile not found: $TERMINAL_PROFILE_FILE"
    return 1
  fi

  if is_terminal_placeholder_profile; then
    warn "Terminal profile is a placeholder. Replace it with an exported profile before applying."
    return 1
  fi

  # Import the profile and set it as the default startup profile.
  run_cmd open "$TERMINAL_PROFILE_FILE"
  run_cmd defaults write com.apple.Terminal "Default Window Settings" -string "$TERMINAL_PROFILE_NAME"
  run_cmd defaults write com.apple.Terminal "Startup Window Settings" -string "$TERMINAL_PROFILE_NAME"
  log "Restart Terminal to apply the new default profile."
}

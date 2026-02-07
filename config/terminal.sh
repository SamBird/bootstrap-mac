# Module: Terminal.app profile settings (optional).
# This file is sourced by install.sh but no terminal changes are applied by default.
# To apply, call configure_terminal_profile from lib/terminal.sh manually or wire a step.

# Name of the Terminal profile to set as default.
TERMINAL_PROFILE_NAME="${TERMINAL_PROFILE_NAME:-Bootstrap}"

# Path to the exported Terminal profile file.
TERMINAL_PROFILE_FILE="${TERMINAL_PROFILE_FILE:-$CONFIG_DIR/terminal/Bootstrap.terminal}"

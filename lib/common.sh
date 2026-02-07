# Module: Shared defaults and helpers for install.sh (sourced, not executed).

: "${SCRIPT_DIR:?SCRIPT_DIR must be set before sourcing lib/common.sh}"

# When set, the script runs in a test-safe mode without system changes.
MAC_SETUP_TEST="${MAC_SETUP_TEST:-0}"

CONFIG_FILE="$SCRIPT_DIR/config.sh"
CONFIG_DIR="$SCRIPT_DIR/config"
BREWFILE="$SCRIPT_DIR/Brewfile"

ZSHRC="$HOME/.zshrc"
LOCAL_ZSHRC="$HOME/.zshrc.local"
OH_MY_ZSH_DIR="$HOME/.oh-my-zsh"
KUBECTL_ALIASES_URL="https://raw.githubusercontent.com/ahmetb/kubectl-aliases/master/.kubectl_aliases"
KUBECTL_ALIASES_FILE="$HOME/.kubectl_aliases"
FZF_GIT_URL="https://raw.githubusercontent.com/junegunn/fzf-git.sh/main/fzf-git.sh"
FZF_GIT_FILE="$HOME/.fzf-git.sh"

DRY_RUN=0
NO_AUTO_UPDATE=0
USE_BREWFILE=0
BACKUP=0
RUN_VERIFY=0
CHECK_ONLY=0
LIST_ONLY=0
FORCE_ZSH=0
UNINSTALL=0
BREW_LOCK=0
declare -a ONLY_STEPS=()
declare -a SKIP_STEPS=()
declare -a WARNINGS=()

TARGET_ZSH_THEME_DEFAULT="gentoo"
TARGET_ZSH_THEME="$TARGET_ZSH_THEME_DEFAULT"

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

usage() {
  cat <<'USAGE'
Usage: ./install.sh [options]

Options:
  --only <steps>        Comma-separated steps to run (xcode,homebrew,brew,docker,ohmyzsh,aliases,zshrc,terminal,verify)
  --skip <steps>        Comma-separated steps to skip
  --use-brewfile        Use Brewfile with brew bundle instead of inline formulae/casks
  --brewfile <path>     Use a specific Brewfile path
  --config <path>       Use a specific config file (default: config.sh)
  --lock               Generate Brewfile.lock.json when using Brewfile
  --dry-run             Print actions without making changes
  --no-auto-update      Disable Homebrew auto-update during installs
  --backup              Backup .zshrc and .zshrc.local before editing
  --force               Rebuild the managed Zsh block even if it exists
  --verify              Run verification checks at the end
  --check               Verification-only mode (no installs)
  --list                Print the planned steps and exit
  --uninstall           Remove the managed Zsh block (does not uninstall tools)
  -h, --help            Show this help message

Examples:
  ZSH_THEME=gentoo ./install.sh --backup
  ./install.sh --only brew --no-auto-update
  ./install.sh --use-brewfile
  ./install.sh --verify
  ./install.sh --list
  ./install.sh --check
USAGE
}

log() {
  printf "%s\n" "$*"
}

warn() {
  local msg="$*"
  log "WARNING: $msg"
  WARNINGS+=("$msg")
}

fail() {
  log "ERROR: $*"
  exit 1
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

run_cmd() {
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: $*"
    return 0
  fi
  "$@"
}

sed_in_place() {
  local expr="$1"
  local file="$2"
  if sed --version >/dev/null 2>&1; then
    sed -i -E "$expr" "$file"
  else
    sed -i '' -E "$expr" "$file"
  fi
}

ensure_line() {
  local file="$1"
  local line="$2"
  if ! grep -Fqx "$line" "$file"; then
    printf "\n%s\n" "$line" >> "$file"
  fi
}

list_contains() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    if [ "$item" = "$needle" ]; then
      return 0
    fi
  done
  return 1
}

normalize_step() {
  case "$1" in
    brew-packages|brew-formulae|brew-casks) echo "brew" ;;
    docker-config|docker) echo "docker" ;;
    kubectl-aliases|aliases) echo "aliases" ;;
    oh-my-zsh|ohmyzsh) echo "ohmyzsh" ;;
    *) echo "$1" ;;
  esac
}

is_valid_step() {
  case "$1" in
    xcode|homebrew|brew|docker|ohmyzsh|aliases|zshrc|terminal|verify) return 0 ;;
    *) return 1 ;;
  esac
}

add_steps_from_arg() {
  local raw="$1"
  local IFS=','
  local steps=()
  read -r -a steps <<< "$raw"
  local step
  for step in "${steps[@]}"; do
    step="$(normalize_step "$step")"
    if ! is_valid_step "$step"; then
      fail "Unknown step: $step"
    fi
    echo "$step"
  done
}

parse_args() {
  # Simple flag parser to keep the script dependency-free and portable.
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --only)
        shift
        [ -n "${1:-}" ] || fail "--only requires a value"
        while read -r step; do
          ONLY_STEPS+=("$step")
        done < <(add_steps_from_arg "$1")
        shift
        ;;
      --skip)
        shift
        [ -n "${1:-}" ] || fail "--skip requires a value"
        while read -r step; do
          SKIP_STEPS+=("$step")
        done < <(add_steps_from_arg "$1")
        shift
        ;;
      --use-brewfile)
        USE_BREWFILE=1
        shift
        ;;
      --brewfile)
        shift
        [ -n "${1:-}" ] || fail "--brewfile requires a path"
        BREWFILE="$1"
        shift
        ;;
      --config)
        shift
        [ -n "${1:-}" ] || fail "--config requires a path"
        CONFIG_FILE="$1"
        shift
        ;;
      --lock)
        BREW_LOCK=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --no-auto-update)
        NO_AUTO_UPDATE=1
        shift
        ;;
      --backup)
        BACKUP=1
        shift
        ;;
      --force)
        FORCE_ZSH=1
        shift
        ;;
      --verify)
        RUN_VERIFY=1
        shift
        ;;
      --check)
        CHECK_ONLY=1
        RUN_VERIFY=1
        shift
        ;;
      --list)
        LIST_ONLY=1
        shift
        ;;
      --uninstall)
        UNINSTALL=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        fail "Unknown argument: $1"
        ;;
    esac
  done
}

should_run_step() {
  # Supports --only / --skip for targeted reruns.
  local step="$1"
  if [ "${#ONLY_STEPS[@]}" -gt 0 ]; then
    list_contains "$step" "${ONLY_STEPS[@]}"
    return $?
  fi
  if [ "${#SKIP_STEPS[@]}" -gt 0 ]; then
    if list_contains "$step" "${SKIP_STEPS[@]}"; then
      return 1
    fi
  fi
  return 0
}

run_step() {
  local step="$1"
  shift

  if ! should_run_step "$step"; then
    return 0
  fi

  local start end duration
  start="$(date +%s)"
  "$@"
  end="$(date +%s)"
  duration=$((end - start))
  log "Step \"$step\" completed in ${duration}s"
}

backup_file() {
  # Optional safety net for user shell config.
  local file="$1"
  if [ "$BACKUP" != "1" ]; then
    return
  fi
  if [ ! -f "$file" ]; then
    return
  fi
  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would backup $file"
    return
  fi
  local stamp
  stamp="$(date "+%Y%m%d-%H%M%S")"
  cp -p "$file" "$file.bak.$stamp"
  log "Backed up $file to $file.bak.$stamp"
}

ensure_block_snippet() {
  # Inserts a snippet before the managed block end marker if missing.
  local file="$1"
  local marker="$2"
  local token="$3"
  local snippet="$4"

  if grep -Fq "$token" "$file"; then
    return
  fi

  local tmp
  local snippet_file
  tmp="$(mktemp "$TMP_DIR/insert.XXXXXX")"
  snippet_file="$(mktemp "$TMP_DIR/snippet.XXXXXX")"
  printf "%s\n" "$snippet" > "$snippet_file"
  awk -v marker="$marker" -v snippet_file="$snippet_file" '
    $0 ~ marker {
      while ((getline line < snippet_file) > 0) {
        print line
      }
      close(snippet_file)
    }
    { print }
  ' "$file" > "$tmp"
  mv "$tmp" "$file"
}

list_plan() {
  log "Planned steps:"
  log "Config: $CONFIG_FILE"
  local steps=(xcode homebrew brew docker ohmyzsh aliases zshrc verify)
  local step
  for step in "${steps[@]}"; do
    if [ "$step" = "verify" ] && [ "$RUN_VERIFY" != "1" ]; then
      continue
    fi
    if should_run_step "$step"; then
      log "- $step"
    fi
  done

  if should_run_step brew; then
    if [ "$USE_BREWFILE" = "1" ]; then
      log "Brewfile: $BREWFILE"
      if [ "$BREW_LOCK" = "1" ]; then
        log "Brewfile lock: enabled"
      fi
    else
      log "Formulae: ${FORMULAE[*]}"
      log "Casks: ${CASKS[*]}"
    fi
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "Mode: dry-run"
  fi
}

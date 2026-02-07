# Module: Docker CLI plugin configuration helpers.

configure_docker_cli_plugins() {
  # Ensures Docker can discover Homebrew-installed CLI plugins like buildx.
  if [ "$MAC_SETUP_TEST" = "1" ]; then
    log "[test] Skipping Docker CLI plugin config."
    return
  fi

  if [ "$DRY_RUN" = "1" ]; then
    log "DRY-RUN: would ensure Docker CLI plugin path is configured."
    return
  fi

  if ! command_exists brew; then
    warn "brew not found; skipping Docker CLI plugin config."
    return
  fi

  if ! command_exists docker; then
    warn "docker not found; skipping Docker CLI plugin config."
    return
  fi

  local plugin_dir
  plugin_dir="$(brew --prefix)/lib/docker/cli-plugins"
  if [ ! -d "$plugin_dir" ]; then
    warn "Docker CLI plugin dir not found: $plugin_dir (buildx may be unavailable)."
    return
  fi

  if ! command_exists python3; then
    warn "python3 not found; skipping Docker CLI plugin config."
    return
  fi

  mkdir -p "$HOME/.docker"
  DOCKER_CLI_PLUGIN_DIR="$plugin_dir" python3 <<'PY'
import json
import os
import sys

path = os.path.expanduser("~/.docker/config.json")
plugin_dir = os.environ.get("DOCKER_CLI_PLUGIN_DIR")
data = {}

if os.path.exists(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except json.JSONDecodeError as exc:
        sys.exit(2)

dirs = data.get("cliPluginsExtraDirs", [])
if not isinstance(dirs, list):
    dirs = [str(dirs)]

if plugin_dir and plugin_dir not in dirs:
    dirs.append(plugin_dir)
    data["cliPluginsExtraDirs"] = dirs
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")
PY
  local status=$?
  if [ "$status" -eq 2 ]; then
    warn "Could not parse ~/.docker/config.json; skipped plugin dir update."
  elif [ "$status" -ne 0 ]; then
    warn "Failed to update ~/.docker/config.json (exit $status)."
  fi
}

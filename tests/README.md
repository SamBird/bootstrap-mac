# Tests

This folder contains a lightweight test harness that validates the installer logic
without changing your real machine.

## Local Test
Runs the installer with stubbed tools and an isolated HOME directory.

`./tests/test-local.sh`

Artifacts:
- `tests/test-home/` (generated HOME)
- `tests/test-local.log` (installer output)
- `tests/test-list.log` (plan output)
- `tests/test-check.log` (verify-only output)
- `tests/test-uninstall.log` (uninstall output)

## Docker Test
Builds a disposable container and runs the same local test inside it.

`./tests/test-docker.sh`

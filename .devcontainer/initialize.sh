#!/usr/bin/env bash
# Runs on the host before the container starts: stops while no profile is selected.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "$1 is missing: run 'mise run profile:switch <profile>'" >&2
  exit 1
}

[[ -f .devcontainer/.env ]] || fail .devcontainer/.env
profile=$(sed -n 's/^WS_PROFILE=//p' .devcontainer/.env | tail -n 1)
[[ -f "profiles/$profile/.env" ]] || fail "profiles/$profile/.env"

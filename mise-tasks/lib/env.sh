# Shared by the profile tasks. Sourced, not executable.

# Runs Compose on the workstation file with the given env file. Exported WS_* variables
# would beat the env file in Compose, so they are dropped here.
ws_compose() {
  local env_file=$1
  shift
  env $(compgen -e | grep '^WS_' | sed 's/^/-u /') \
    docker compose --env-file "$env_file" -f "$MISE_PROJECT_ROOT/.devcontainer/compose.yaml" "$@"
}

# Writes the Compose env file of a profile: WS_PROFILE, then defaults.env, then the profile
# .env (the example while the profile is new), so the last value wins.
ws_env() {
  local profile=$1 out=$2 f files=()
  [[ -f "$MISE_PROJECT_ROOT/.devcontainer/defaults.env" ]] && files+=("$MISE_PROJECT_ROOT/.devcontainer/defaults.env")
  f="$MISE_PROJECT_ROOT/profiles/$profile/.env"
  [[ -f $f ]] || f="$MISE_PROJECT_ROOT/.devcontainer/profile.env.example"
  files+=("$f")
  for f in "${files[@]}"; do
    if grep -Eq '^[[:space:]]*(export[[:space:]]+)?WS_PROFILE[[:space:]]*=' "$f"; then
      echo "$f sets WS_PROFILE; remove that line, the profile name sets it" >&2
      return 1
    fi
  done
  {
    echo "WS_PROFILE=$profile"
    for f in "${files[@]}"; do
      cat "$f"
      [[ -z $(tail -c 1 "$f") ]] || echo
    done
  } >"$out"
}

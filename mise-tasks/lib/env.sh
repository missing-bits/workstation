# Shared by the profile tasks. Sourced, not executable.

# Runs a command without the exported WS_* variables, which would beat the env file in Compose.
# WS_MISE_VERSION stays: the developer may export it to pick the build argument.
ws_clean_env() {
  local name names unset_args=()
  mapfile -t names < <(compgen -e)
  for name in "${names[@]}"; do
    [[ $name == WS_* && $name != WS_MISE_VERSION ]] && unset_args+=(-u "$name")
  done
  env "${unset_args[@]}" "$@"
}

# Creates or starts the container, with extra `devcontainer up` flags as arguments.
# The volume is VS Code's own: it keeps its server there, and removes old versions, in any container
# that mounts a volume of this name. VS Code adds it only to containers it creates itself.
ws_devcontainer_up() {
  docker volume create vscode >/dev/null
  ws_clean_env devcontainer up --workspace-folder "$MISE_PROJECT_ROOT" \
    --mount type=volume,source=vscode,target=/vscode,external=true "$@"
}

# Runs Compose on the workstation file with the given env file.
ws_compose() {
  local env_file=$1
  shift
  ws_clean_env docker compose --env-file "$env_file" -f "$MISE_PROJECT_ROOT/.devcontainer/compose.yaml" "$@"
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

# Prints the profile the running container mounts, from its /workspaces/profiles/<profile> mount.
# Empty when no container runs. It can differ from .devcontainer/.env after `profile:switch --no-up`.
ws_running_profile() {
  local id
  id=$(docker compose -p workstation ps -q --status running)
  [[ -n $id ]] || return 0
  docker inspect "$id" --format '{{range .Mounts}}{{println .Destination}}{{end}}' |
    sed -n 's|^/workspaces/profiles/\([^/]*\)$|\1|p'
}

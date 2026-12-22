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
# With the herdr environment on, it then runs herdr:machine.
ws_devcontainer_up() {
  docker volume create vscode >/dev/null
  ws_clean_env devcontainer up --workspace-folder "$MISE_PROJECT_ROOT" \
    --mount type=volume,source=vscode,target=/vscode,external=true "$@" || return
  # The herdr environment's machine in herdr-core; a failure only warns, the container is up.
  if ws_mise_envs "$MISE_PROJECT_ROOT/.devcontainer/.env" | grep -qx herdr; then
    "$MISE_PROJECT_ROOT/mise-tasks/herdr/machine" ||
      echo "herdr:machine failed: the container is up; run 'mise run herdr:machine' to retry" >&2
  fi
}

# Runs Compose on a Compose file with the given env file: ws_compose <env-file> <compose-file> ...
ws_compose() {
  local env_file=$1 compose_file=$2
  shift 2
  ws_clean_env docker compose --env-file "$env_file" -f "$compose_file" "$@"
}

# Prints MISE_ENV as Compose resolves it from WS_CONTAINER_MISE_ENV, the value the container gets,
# one environment per line.
ws_mise_envs() {
  ws_compose "$1" "$MISE_PROJECT_ROOT/.devcontainer/compose.yaml" config |
    sed -n 's/^ *MISE_ENV: *//p' | tr ',' '\n'
}

# Prints the Compose file the container starts from (devcontainer.json names it): compose.yaml plus
# the compose.<env>.yaml of each environment in MISE_ENV that has one. Variables stay unresolved,
# so the env file still supplies them at `up`. No jq: initialize.sh runs it from VS Code too.
ws_compose_generate() {
  local env_file=$1 dir=$MISE_PROJECT_ROOT/.devcontainer env envs files
  files=(-f "$dir/compose.yaml")
  envs=$(ws_mise_envs "$env_file") || return 1
  for env in $envs; do
    [[ -f "$dir/compose.$env.yaml" && " ${files[*]} " != *" $dir/compose.$env.yaml "* ]] &&
      files+=(-f "$dir/compose.$env.yaml")
  done
  ws_clean_env docker compose --env-file "$env_file" "${files[@]}" config --no-interpolate
}

# Prints the .mcp.json of a profile. Entries of the fragments .devcontainer/mcp/<env>.json, for each
# environment in MISE_ENV, are added when missing; the fragments mark theirs "x-generated": "<env>".
# An entry already there is kept as it is, edits included; delete it to get the fragment's again.
# Entries marked with an environment no longer in MISE_ENV are dropped; an entry without the mark
# was written by hand, stays, and wins over a generated one of the same name. Other keys stay.
# Fails on a current file that is not JSON.
# ws_mcp_generate <env-file> <current .mcp.json, may not exist>
ws_mcp_generate() {
  local env_file=$1 current=$2 dir=$MISE_PROJECT_ROOT/.devcontainer/mcp env envs files=(/dev/null) cur='{}'
  envs=$(ws_mise_envs "$env_file") || return 1
  for env in $envs; do
    [[ -f $dir/$env.json ]] && files+=("$dir/$env.json")
  done
  [[ ! -f $current ]] || cur=$(<"$current")
  # /dev/null keeps `jq -n` from reading stdin when no environment has a fragment.
  jq -n --argjson cur "$cur" --arg envs "$envs" '
    ($envs | split("\n")) as $on
    | (reduce inputs as $f ({}; . + ($f.mcpServers // {}))) as $new
    | ($cur.mcpServers // {}) as $old
    | ($old | with_entries(select(.value["x-generated"] == null))) as $hand
    | ($old | with_entries(select(.value["x-generated"] as $m | $m != null and ($on | index($m)) != null))) as $kept
    | (($new | keys) - (($new | keys) - ($hand | keys))) as $clash
    | (if ($clash | length) > 0 then "\($clash | join(", ")) in .mcp.json is written by hand: not replaced\n" | stderr else . end)
    | ($new | with_entries(select(.key as $k | $kept | has($k) | not))) as $add
    | $cur | .mcpServers = ($kept + $add + $hand)' "${files[@]}"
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

# Runs the host-side setup of each environment in MISE_ENV that has one, mise-tasks/init/<env>, with
# the profile as its argument. For files an environment mounts, which must exist before the container
# starts. Plain bash, no mise: initialize.sh runs it from VS Code too.
# ws_env_init <env-file> <profile>
ws_env_init() {
  local env_file=$1 profile=$2 envs env script
  envs=$(ws_mise_envs "$env_file") || return 1
  for env in $envs; do
    script=$MISE_PROJECT_ROOT/mise-tasks/init/$env
    [[ ! -x $script ]] || "$script" "$profile" || return 1
  done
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

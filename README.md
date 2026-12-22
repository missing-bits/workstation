# workstation

One dev container for Salesforce work. It mounts one client profile, `profiles/<profile>/`, at a
time; logins, Claude sessions and shell history live in Docker volumes.

## Requirements

- An x86_64 host with a running Docker engine and Compose.
- [mise](https://mise.jdx.dev) and git.
- VS Code with the Dev Containers extension: optional, but needed for `git push` and the browser steps
  (`org:login`, `org:open`).

## First start

Run these in the repository. Trust it before anything else: on some hosts `docker` is a mise shim,
which fails in an untrusted repository.

```sh
mise trust
mise install
```

Optionally, create `.devcontainer/defaults.env` (git-ignored) with values for every profile, for
example one Claude login for all clients, with separate sessions and project memory for each:

```sh
WS_STATE_CLAUDE=personal
WS_STATE_CLAUDE_PROJECTS=${WS_PROFILE}
```

Then select a profile and clone a project into it:

```sh
mise run profile:switch <profile>
mise run project:add <git-url>
```

`profile:switch` creates the profile and its volumes where missing and starts the container. It
asks first when the profile or a volume is new, or when it would recreate a running container.
`project:add` runs `git clone` from the profile directory, so a relative local path resolves from
there.

Work in the container with `mise run container:shell`, or open a project in VS Code with
`mise run project:open [project]`. `git push` works from VS Code terminals only, because VS Code forwards the
host's Git credentials; nothing else does.

## Salesforce

Log in from a VS Code terminal in the container with `mise run org:login -a <alias>`; it takes the
flags of `sf org login web`. Logins, `org:open`, `org:info` and where the logins live:
[docs/salesforce.md](docs/salesforce.md).

## Settings

- `profiles/<profile>/.env` picks the profile's volumes and mise settings; its comments explain each
  variable. It overrides `defaults.env`. After changing either file, run `profile:switch` again.
- `profiles/<profile>/mise.toml` holds the client's variables; put tokens in `mise.local.toml` beside
  it.
- By default the container trusts all mise config under `/workspaces`, so a cloned repository's
  config runs without a prompt. `WS_CONTAINER_MISE_TRUSTED` narrows this.

`profile:switch --no-up` changes the env file but leaves the container alone. To apply the switch to
an existing container, run `mise run container:rebuild`. Plain `container:up` and "Reopen in
Container" do not apply it.

## Optional mise environments

`WS_CONTAINER_MISE_ENV` in the profile `.env` turns them on, comma-separated; `profile:switch` applies
it and the new container installs their tools (`postCreateCommand`). Each is a file in
`.devcontainer/mise/`:

- `playwright`: Playwright with headless Chromium and its MCP server: [docs/playwright.md](docs/playwright.md).
- `atlassian`: Jira and Confluence MCP servers, read-only by default: [docs/atlassian.md](docs/atlassian.md).
- `hindsight`: Hindsight memory for Claude Code against your server on the host:
  [docs/hindsight.md](docs/hindsight.md).
- `herdr`: an SSH server in the container, so herdr on your machine can work in it:
  [docs/herdr.md](docs/herdr.md).

An environment that needs its own mounts has a `.devcontainer/compose.<env>.yaml` with only those
(e.g. `compose.playwright.yaml`). The container starts from `.devcontainer/compose.generated.yaml`
(git-ignored): `compose.yaml` plus the fragments of the environments in `MISE_ENV`, rebuilt by
`profile:switch` and before every start (`initialize.sh`), so editing a fragment needs no switch.

An environment that brings an MCP server has `.devcontainer/mcp/<env>.json`. `profile:switch` writes
the fragments of the environments in `MISE_ENV` to `profiles/<profile>/.mcp.json`, which Claude Code
reads in every project below it. An entry carries `"x-generated": "<env>"`: a switch drops entries
of environments no longer in `MISE_ENV`, adds the missing ones, and leaves the rest alone, edits to
a generated entry included (delete it to get the original back); an entry of the same name without
the mark wins. Servers
you need in one project only go in that project's `.mcp.json`.

A value in the profile's `mise.local.toml` reaches these tasks only in a project that has a
`mise.toml` of its own (mise 2026.12.7); otherwise put it in the project's `mise.local.toml`.

## Updating

```sh
mise run container:rebuild              # reuses cached layers
mise run container:rebuild --no-cache   # refreshes mise, sf and Claude Code
```

A rebuild removes the old container before it builds, so a failed build leaves you without one.

`WS_MISE_VERSION` picks the mise version in the image. Unset or `latest` means the newest release at
least a day old. Set it in one of these places, then rebuild:

- `[env]` in `mise.local.toml` or `mise.toml`: host tasks only. It beats `defaults.env`, as does a
  variable exported in your shell.
- `.devcontainer/defaults.env`: also reaches "Reopen in Container". Run `profile:switch` before the
  rebuild.

## Tasks

| Where | Task (`mise run ...`) | Does |
|---|---|---|
| host | `profile:list` | lists the profiles |
| host | `profile:switch <profile> [--no-up] [--yes]` | selects a profile and recreates the container; `--yes` skips the question |
| host | `project:add <git-url>` | clones into the active profile |
| host | `project:open [project]` | opens VS Code in the running container on a project of its profile |
| host | `project:list` | lists the projects of the running container's profile |
| host | `container:up` | starts the container |
| host | `container:rebuild [--no-cache]` | builds the image and recreates the container |
| host | `container:shell` | opens a shell in the running container |
| host | `container:stop` | stops the container |
| host | `test` | checks the running container, changing nothing |
| container | `org:login [sf org login web flags]` | logs in through the browser |
| container | `org:open <org>` | opens the org in the browser |
| container | `org:info <org>` | shows alias, username, ID, instance URL and status |
| container | `setup:claude:statusline [--reset]` | sets the status line to ccstatusline with the layout from `.devcontainer/claude/statusline.json`, keeping your own; runs in a new container |

## Stop and remove

The container keeps running when you close VS Code and returns with the Docker engine.
`mise run container:stop` stops it. To remove it:

```sh
docker compose -p workstation down
```

The volumes stay.

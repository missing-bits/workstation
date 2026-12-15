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

## Log in to an org

In a VS Code terminal in the container:

```sh
mise run org:login -a <alias>                                  # URL from the project
mise run org:login -a <alias> -r https://test.salesforce.com   # sandbox
```

The task takes the flags of `sf org login web`. Without `-r`, `sf` logs in at `sfdcLoginUrl` from
the project's `sfdx-project.json`, or at production outside a project. The login URL opens in a
VS Code tab: copy it into the browser profile you want. Do not let VS Code forward port 1717: its
forward takes the port the login callback needs.

## Settings

- `profiles/<profile>/.env` picks the profile's volumes and mise settings; its comments explain each
  variable. It overrides `defaults.env`. After changing either file, run `profile:switch` again.
- `profiles/<profile>/mise.toml` holds the client's variables; put tokens in `mise.local.toml` beside
  it.
- By default the container trusts all mise config under `/workspaces`, so a cloned repository's
  config runs without a prompt. `WS_CONTAINER_MISE_TRUSTED` narrows this.

`profile:switch --no-up` changes the env file but leaves the container alone. To apply the switch to
an existing container, run `mise run container:up --rebuild`. Plain `container:up` and "Reopen in
Container" do not apply it.

## Optional mise environments

`WS_CONTAINER_MISE_ENV` in the profile `.env` turns them on, comma-separated; `profile:switch` applies
it and the new container installs their tools (`postCreateCommand`). Each is a file in
`.devcontainer/mise/`:

- `playwright`: Playwright with headless Chromium; a project's `.mcp.json` starts `mise run
  mcp:playwright`.
- `atlassian`: mcp-atlassian as three servers for a project's `.mcp.json` to pick:
  `mise run mcp:jira`, `mise run mcp:confluence`, or `mise run mcp:atlassian` for both. Each is
  read-only unless its own `JIRA_READ_ONLY_MODE`, `CONFLUENCE_READ_ONLY_MODE` or
  `ATLASSIAN_READ_ONLY_MODE` is `"false"`; the three are independent. Put `JIRA_URL`,
  `JIRA_USERNAME`, `JIRA_API_TOKEN` and the `CONFLUENCE_` equivalents in `mise.local.toml`.
- `hindsight`: Hindsight memory for Claude Code against your Hindsight server on the host, set up
  below.

A value in the profile's `mise.local.toml` reaches these tasks only in a project that has a
`mise.toml` of its own (mise 2026.12.7); otherwise put it in the project's `mise.local.toml`.

### Hindsight

Nothing is installed globally: the profile turns it on for its projects, each project adds its hooks.

1. Add `hindsight` to `WS_CONTAINER_MISE_ENV` and run `profile:switch`.
2. `profiles/<profile>/hindsight.json`, the plugin's config; only the paths listed are remembered:

   ```json
   {
     "serverMode": "self-hosted",
     "apiUrl": "http://127.0.0.1:8888",
     "optInOnly": true,
     "optInPaths": ["/workspaces/profiles/<profile>/<project>"],
     "retainTags": ["project:{gitProject}"]
   }
   ```

3. `profiles/<profile>/.mcp.json`, read by Claude Code in every project below it:

   ```json
   { "mcpServers": { "hindsight": { "type": "stdio", "command": "mise", "args": ["run", "mcp:hindsight"] } } }
   ```

4. In each project: `mise run hindsight:enable`. It adds the hooks to `.claude/settings.local.json`
   and keeps that file out of git through `.git/info/exclude`. Then start a new Claude session.

The server has no authentication and its extraction runs on your Claude subscription: list a
client's project only when that is acceptable. To turn Hindsight off for a project, remove its
`mise run hindsight:hook` entries from `.claude/settings.local.json`.

## Updating

```sh
mise run container:up --rebuild              # reuses cached layers
mise run container:up --rebuild --no-cache   # refreshes mise, sf and Claude Code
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
| host | `container:up [--rebuild] [--no-cache]` | starts the container; `--no-cache` implies `--rebuild` |
| host | `container:shell` | opens a shell in the running container |
| host | `container:stop` | stops the container |
| host | `test` | checks the running container, changing nothing |
| container | `org:login [sf org login web flags]` | logs in through the browser |
| container | `org:open <org>` | opens the org in the browser |
| container | `org:info <org>` | shows alias, username, ID, instance URL and status |

## Stop and remove

The container keeps running when you close VS Code and returns with the Docker engine.
`mise run container:stop` stops it. To remove it:

```sh
docker compose -p workstation down
```

The volumes stay.

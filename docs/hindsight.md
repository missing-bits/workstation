# Hindsight environment

Hindsight memory for Claude Code, against your Hindsight server on the host. File:
`.devcontainer/mise/config.hindsight.toml`.

Nothing is installed globally: the profile turns it on for its projects, each project adds its
hooks. The plugin runs from a pinned version and never updates itself.

## Turn it on

1. Add `hindsight` to `WS_CONTAINER_MISE_ENV` in the profile `.env` and run `profile:switch`.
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

To turn it off for a project, run `mise run hindsight:disable` there; it keeps every other hook.

## Before you list a project

The server has no authentication, and its extraction runs on your Claude subscription: list a
client's project only when that is acceptable.

## Troubleshooting

The plugin logs to `~/.hindsight/coding-agents-logs/` in the container, which is not on a volume:
the logs go when the container is recreated.

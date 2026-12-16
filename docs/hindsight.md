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

## Send a spec to memory

The plugin remembers conversations and commit messages, not the files they write. Send a spec or
technical design once it is implemented:

```sh
mise run hindsight:ingest docs/specs/<file>.md <bank>
```

`hindsight_sync_status` shows the bank. The file name becomes the document's id, so sending the file
again replaces the earlier version; a document other than a spec or technical design gets its
directory's name in front. The frontmatter gives the date, which is required, the ticket tags
and the metadata.

Every document uses the plugin's general retain strategy, `document`. To extract each kind its own
way, set `HINDSIGHT_INGEST_STRATEGY=per-type`: `technical-design` for files named
`*technical-design.md`, `design-spec` for `*-design.md` and `*-spec.md`, `document` for the rest.
The task stops when the bank lacks the strategy. Add both in the bank's configuration
(`retain_strategies`), each with `retain_extraction_mode` `concise`, `retain_chunk_size` 12000 and
its `retain_mission`:

- `design-spec`: You are ingesting the design spec of an implemented change. Extract what it decided
  and why: the problem and goal, each decision with its rationale, rejected alternatives with the
  reason, constraints, non-goals, accepted risks and business rules. Skip implementation steps and
  test plans. Skip the document's own history: review rounds, verdicts, findings, statuses, who
  approved what and when. Keep identifiers, limits and literal values verbatim, and the ticket in each
  fact it explains.
- `technical-design`: You are ingesting the technical design of an implemented change. Extract how the
  solution is built: each component and its responsibility, contracts and interfaces, data model and
  ownership of state, behaviour on errors and under load, and the reason for each structural choice.
  Skip work breakdown and test plans. Skip the document's own history: review rounds, verdicts,
  findings, statuses, who approved what and when. Keep identifiers, limits and literal values
  verbatim, and the ticket in each fact it explains.

## Before you list a project

The server has no authentication, and its extraction runs on your Claude subscription: list a
client's project only when that is acceptable.

## Troubleshooting

The plugin logs to `~/.hindsight/coding-agents-logs/` in the container, which is not on a volume:
the logs go when the container is recreated.

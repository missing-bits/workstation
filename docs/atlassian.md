# Atlassian environment

mcp-atlassian, the Jira and Confluence MCP server for Claude. File:
`.devcontainer/mise/config.atlassian.toml`.

## Turn it on

1. Add `atlassian` to `WS_CONTAINER_MISE_ENV` in the profile `.env` and run `profile:switch`.
2. Put the values in `mise.local.toml` (see the note in the README on where it must sit):

   ```toml
   [env]
   JIRA_URL = "https://<site>.atlassian.net"
   JIRA_USERNAME = "<email>"
   JIRA_API_TOKEN = "<token>"
   CONFLUENCE_URL = "https://<site>.atlassian.net/wiki"
   CONFLUENCE_USERNAME = "<email>"
   CONFLUENCE_API_TOKEN = "<token>"
   ```

3. In a project's `.mcp.json`, pick the servers:

   ```json
   { "mcpServers": { "jira": { "type": "stdio", "command": "mise", "args": ["run", "mcp:jira"] } } }
   ```

## Servers

| Task | Serves | Needs | Writes only with |
|---|---|---|---|
| `mcp:jira` | Jira | `JIRA_URL`, `JIRA_USERNAME`, `JIRA_API_TOKEN` | `JIRA_READ_ONLY_MODE = "false"` |
| `mcp:confluence` | Confluence | `CONFLUENCE_URL`, `CONFLUENCE_USERNAME`, `CONFLUENCE_API_TOKEN` | `CONFLUENCE_READ_ONLY_MODE = "false"` |
| `mcp:atlassian` | both; Confluence when its URL is set | the Jira values | `ATLASSIAN_READ_ONLY_MODE = "false"` |

Each server is read-only (`--read-only`) by default; any value but `"false"`, empty included, keeps
it so. The three switches are independent: `JIRA_READ_ONLY_MODE` does not make `mcp:atlassian`
writable. A missing required value stops that task with a message naming the variable.

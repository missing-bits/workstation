# Playwright environment

Playwright with headless Chromium, and its MCP server for Claude. File:
`.devcontainer/mise/config.playwright.toml`.

## Turn it on

1. Add `playwright` to `WS_CONTAINER_MISE_ENV` in the profile `.env` and run `profile:switch`.
2. In a project's `.mcp.json`:

   ```json
   { "mcpServers": { "playwright": { "type": "stdio", "command": "mise", "args": ["run", "mcp:playwright"] } } }
   ```

## How it runs

- Playwright and its browser sit on the `mise-home` volume, so a new container reuses them.
- Chromium's system libraries are apt packages, which no volume keeps: `setup:playwright` installs
  them in each new container (`postCreateCommand`), about a minute.
- The server runs headless, without Chromium's sandbox (Docker's default seccomp profile blocks it),
  in an isolated profile. `PLAYWRIGHT_MCP_*` variables in a project's `mise.local.toml` override the
  defaults.
- A project's own `mise.playwright.toml` wins over this file too: one that sets
  `PLAYWRIGHT_MCP_HEADLESS = "false"` breaks the server in the container, which has no display.

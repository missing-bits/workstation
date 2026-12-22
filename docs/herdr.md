# herdr environment

Adds the container as a machine to the herdr window on your computer, so its agents show up there
and Claude sessions resume. Files: `.devcontainer/mise/config.herdr.toml`,
`.devcontainer/compose.herdr.yaml`.

## Turn it on

1. Put your public SSH key in `profiles/herdr_authorized_keys` (all profiles) or
   `profiles/<profile>/herdr_authorized_keys` (one profile), one key per line. Both are optional;
   `profile:switch` and every start put them together in `.devcontainer/herdr_authorized_keys`.
2. Add `herdr` to `WS_CONTAINER_MISE_ENV` in the profile `.env` and run `profile:switch`.
3. Add a host to the SSH config of the machine that runs the herdr window
   (on Windows `%USERPROFILE%\.ssh\config`). All profiles share one host key on the same port,
   so one entry serves them all. Use `127.0.0.1`: `localhost` resolves to `::1` first on Windows,
   and sshd does not listen there:

   ```
   Host workstation
       HostName 127.0.0.1
       Port 2223
       User vscode
       IdentityFile ~/.ssh/<your key>
   ```

   Without an entry, `ssh://vscode@127.0.0.1:2223` works as well, if your key is one ssh tries
   by default.
4. `ssh workstation` once to accept the host key, then `herdr machine add workstation`
   (or `hc machine add workstation`).

Only the active profile's machine answers. Disable the others with `herdr machine disable`.

## herdr and herdr-core

Both work over the same SSH server. herdr runs from mise (`herdr server`); herdr-core
(`hc machine add`) copies its own binary to `~/.local/bin` and keeps its state in
`~/.local/state/herdr-core`. Both directories are on the shell history volume, per profile, so a
rebuild keeps the binary; `hc machine update` brings it up to date.
herdr-core starts terminals with an empty environment: `setup:herdr` writes the container's
variables to `/etc/zsh/zshenv`, so mise finds the optional environments in them.

## What to know

- sshd listens on `127.0.0.1:2223` only, with key login only.
- The session and `authorized_keys` are on the shell history volume, per profile. The host key is
  `.devcontainer/herdr_ssh_host_key`, made once and shared by all profiles; delete it to get a new
  one, and the client then asks again. A rebuild ends the running panes.
- A changed key file applies at the next start of the container or `profile:switch`; in a running
  container, after that run `mise run setup:herdr` (it also restarts sshd).
- `setup:herdr` adds herdr's hook to the Claude home, which other containers may share. The hook
  does nothing outside a herdr pane.

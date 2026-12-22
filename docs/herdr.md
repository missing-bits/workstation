# herdr environment

Adds the container as a machine to the herdr window on your computer, so its agents show up there
(herdr's own panes also resume Claude sessions; herdr-core's do not). Files:
`.devcontainer/mise/config.herdr.toml`, `.devcontainer/compose.herdr.yaml`, `mise-tasks/init/herdr`
(keys, before the container starts) and `mise-tasks/herdr/machine` (the machine, after it is up).

## Turn it on

1. Put your public SSH key in `profiles/herdr_authorized_keys` (all profiles) or
   `profiles/<profile>/herdr_authorized_keys` (one profile), one key per line. Both are optional;
   `profile:switch` and every start put them together in `.devcontainer/herdr_authorized_keys`.
2. Add `herdr` to `WS_CONTAINER_MISE_ENV` in the profile `.env` and run `profile:switch`.
3. Once the container is up (`profile:switch`, `container:up`, `container:rebuild`), the host runs
   `mise run herdr:machine`, which keeps the container as the one machine `workstation-<profile>`
   in herdr-core (see below). Run it by hand to retry.
4. The task writes the SSH host to `~/.ssh/config.d/workstation-<profile>.config` and asks for one
   line at the very top of `~/.ssh/config`, before the first `Host`, if it is missing. Add it yourself:

   ```
   Include config.d/*.config
   ```

   The task picks the private key whose public key is in `herdr_authorized_keys`. Use `127.0.0.1`:
   `localhost` resolves to `::1` first on Windows, and sshd does not listen there. Without the
   machine, `ssh://vscode@127.0.0.1:2223` works as well, if your key is one ssh tries by default.

## Which computer runs the herdr window

Settings → Machines → "This computer" decides where the saved machines and the SSH client live.
The two lists are independent, and `herdr:machine` updates both when it finds them:

| "This computer" is | `hc` and saved machines | SSH config |
|---|---|---|
| WSL (Ubuntu) | `hc` in WSL; `~/.local/state/herdr-core/default/machines.json` | `~/.ssh/` in WSL |
| Windows | `hc.exe`; `%LOCALAPPDATA%\herdr-core\default\machines.json` | `%USERPROFILE%\.ssh\` |

In Windows mode WSL is a saved machine (for example `ubuntu-wsl`); in WSL mode it is "This
computer", which cannot be renamed or removed. `herdr:machine` touches only `workstation-*`.

## The machine in herdr-core

Only one container runs at a time, so the list holds one machine, `workstation-<active profile>`.
`herdr:machine` removes the `workstation-*` machines of other profiles, and the active one when
it is not connected (a rebuild gives the container's core a new id, which shows as "a different
core answers there"), and adds it again. New terminals that start in the home directory start in
`/workspaces/profiles/<profile>` instead; a terminal opened in a folder stays there. sshd's port
is fixed, 2223, and shared by all profiles.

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

# Salesforce in the container

The container has the `sf` CLI and three tasks around it: `org:login`, `org:open` and `org:info`.

## Log in to an org

In a VS Code terminal in the container:

```sh
mise run org:login -a <alias>                                  # URL from the project
mise run org:login -a <alias> -r https://test.salesforce.com   # sandbox
```

The task takes the flags of `sf org login web`. Without `-r`, `sf` logs in at `sfdcLoginUrl` from
the project's `sfdx-project.json`, or at production outside a project; the task runs in the
directory you call it from.

The login URL opens in a VS Code tab: copy it into the browser profile you want, and keep the tab open
until you have logged in, because closing it ends the task. The task needs a VS Code terminal, where
`code` works. Do not let VS Code forward port 1717: its forward takes the port the login callback
needs.

## Open an org and check it

```sh
mise run org:open <org>   # alias or username; opens the org in the browser
mise run org:info <org>   # alias, username, ID, instance URL and status
```

The tasks print only what they select from `sf`'s output: no login URL, session ID or token, also in
error messages.

## Where the logins live

`~/.sf` and `~/.sfdx` are one Docker volume, `sf-home-<state>`. `WS_STATE_SF` in the profile `.env`
picks the state, the profile name by default: profiles with the same value share their orgs. The
volume outlives the container.

## Claude and org credentials

`/etc/claude-code/managed-settings.json` makes Claude ask before it runs `sf org open --url-only`
or `-r`, and `sf org auth show-*`: those print a URL or token that logs in to the org.

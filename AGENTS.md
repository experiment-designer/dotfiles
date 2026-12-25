# Dotfiles repo — how to make config changes persistent

This repo is the single source of truth for this machine's configuration.
Live config files are **symlinks into this repo**, so editing a tracked file
here changes the live system immediately — and committing it makes it
persistent. There are no separate "repo copy" and "real copy" to keep in sync.

## Rule 1: edit the repo file, never the home path

For any managed path, edit the file inside `~/dotfiles`. The symlink makes it
live instantly. Never copy files between `~` and the repo by hand.

Managed paths are declared in `dotfiles-manifest.sh` (arrays:
`HOME_DOTFILES`, `CONFIG_DIRS`, `FIREFOX_PROFILE_FILES`, `USER_SCRIPTS`,
`XORG_CONFIGS`, `UDEV_RULES`, `PAM_CONFIGS`, `SYSTEM_SLEEP_SCRIPTS`,
`SYSTEMD_LOGIND_CONFIGS`, `UPOWER_CONFIGS`, `TLP_CONFIGS`, `SUDOERS_CONFIGS`). Read it
before deciding where a change goes.

| Change to…                        | Edit…                                   | Takes effect |
|-----------------------------------|------------------------------------------|--------------|
| shell, vim, X resources, git      | `~/dotfiles/.zshrc`, `.vimrc`, …         | next shell / immediately |
| an app in `CONFIG_DIRS` (awesome, nvim, alacritty, wezterm, powerline) | `~/dotfiles/.config/<app>/…` | app reload (awesome: `Mod4+Ctrl+r`) |
| Firefox Developer Edition         | `~/dotfiles/.config/firefox/…`           | Firefox restart |
| user scripts                      | `~/dotfiles/BMT.sh`, `bin/…`             | immediately |
| Red VM connections                | see [Red VMs](#red-vms) | next shell / next connection / awesome reload |
| agent skills, Claude Code mods and keys (the agy recipe: `agy-task` skill, `bin/gemini-task`, `agy-live` mod) | `~/dotfiles/.agents/skills/…`, `.claude/skills/…`, `.claude/keybindings.json` | skills and keys immediately; a mod on save |
| X11 / udev system config          | repo file, then rerun `./dotfiles-install.sh` (copies to `/etc`, needs sudo) | after install + device replug/X restart |
| PAM service config                | `~/dotfiles/pam.d/…`, then rerun `./dotfiles-install.sh` (copies to `/etc`, needs sudo) | after install |
| Nano passwordless sudo for `guy` | `~/dotfiles/sudoers.d/90-dotfiles-guy`, validated with `visudo` and installed as a root-owned 0440 copy | after install |
| system sleep hooks                | `~/dotfiles/system-sleep/…`, then rerun `./dotfiles-install.sh` (copies to `/usr/lib/systemd/system-sleep`, needs sudo) | after install |
| systemd-logind config             | `~/dotfiles/systemd/logind.conf.d/…`, then rerun `./dotfiles-install.sh` (copies to `/etc/systemd/logind.conf.d`, needs sudo) | after install + logind reload/restart |

System files (`/etc` and the systemd sleep-hook directory under `/usr/lib`) are
the one exception to the symlink rule: they are installed as **copies**, so
after editing the repo file you must rerun `./dotfiles-install.sh` (or
`sudo install` the single file) to deploy.

## Rule 2: new config files need a manifest entry

If the user asks to manage something not yet tracked:

1. Move/copy the real file into the repo (`~/dotfiles/.config/<app>/` etc.).
2. Add it to the right array in `dotfiles-manifest.sh`.
3. Run `./dotfiles-install.sh` (or `--user-only`) — it backs up the original
   to `*.pre-dotfiles` and creates the symlink.
4. Verify with `./dotfiles-setup.sh --check`.

Adding a file inside an already-managed `CONFIG_DIRS` directory needs no
manifest change — the whole directory is one symlink.

## Rule 3: finish with a commit

A change is persistent only once committed. After verifying the change works:

```sh
git add <files> && git commit && git push
```

Commit only the files related to the change; leave unrelated dirty files alone.

## Scripts

- `./dotfiles-install.sh [--user-only]` — deploy: symlink repo → home, copy
  system files to `/etc`. Idempotent; backs up anything it replaces.
- `./dotfiles-setup.sh` — collect: copy live files → repo for paths that are
  not yet symlinked (bootstrap/migration only; a no-op for linked paths).
  Refuses to run if the repo has uncommitted changes (`--force` overrides).
- `./dotfiles-setup.sh --check` — audit: reports managed paths that are
  missing/unlinked/diverged, and lists unmanaged `~/.config` dirs and
  `~/.local/bin` scripts as candidates. Run this when unsure of the state.

## Red VMs

One client's VM is one SSH host, `red-<tenant>`. This repo names no client: the hosts are in
`~/.ssh/config` and the ports in `~/.config/red-repo.ports`, both only on this machine.

| Part | Where |
|---|---|
| Terminal: `ssh red-<tenant>` opens Herdr there and reconnects after a drop | `ssh` in `.zshrc` |
| What the VM gets from here at each connection, logged in `~/.cache/red-sync.log` | `bin/red-sync`, `red/` |
| The tenant's initial in red on the tag, and the keys Herdr gets | `.config/awesome/red.lua` |
| Client repo and Artifacts in Firefox | `red-repo@.service`, `bin/red-repo-router` |

To add a tenant:

1. Add its `Host` to `~/.ssh/config`, and its name to the shared `Host` line there.
2. Add `<tenant>=` and `<tenant>_artifacts=` with free ports to `~/.config/red-repo.ports`, then
   `systemctl --user restart red-repo-router`.
3. The person, not an agent, connects: an org hook keeps agents off Red VMs. Run
   `ssh red-<tenant>`, then `systemctl --user enable --now red-repo@<tenant>`.

## Low-battery protection

`upower/UPower.conf` is installed as a system copy in `/etc/UPower`.
Install the `upower` package, then run `./dotfiles-install.sh` to deploy the
policy and enable/restart its service. On battery power, UPower hibernates
at 10%, with low/critical levels of 20%/15%. This operates independently
of Awesome's notification widget. Working hibernation and resume are required.
Verify with `systemctl is-enabled upower`, `upower -d` (critical-action:
Hibernate), and `./dotfiles-setup.sh --check`.

The ThinkPads start charging below 75% and stop at 80%. The udev rule sets
the firmware thresholds. On machines running TLP, the installer also deploys
`tlp.d/60-dotfiles-charge.conf` and applies it with `tlp setcharge`.

## Hard rules

- **Never commit secrets.** Put personal API keys in
  `~/.config/zsh/secrets.zsh` with mode 0600. The installer enables
  repository-local hooks that scan staged changes and outgoing commits with
  Gitleaks and reject ignored private paths. Collection also scans unlinked
  sources before copying. Track only the Firefox files named in the manifest.
- Never edit through the home-path symlink target confusion: `~/.config/awesome/rc.lua`
  and `~/dotfiles/.config/awesome/rc.lua` are the same file — fine — but if
  `--check` reports "copy, DIFFERS", reconcile before editing (diff both, keep
  the intended version, then link).
- Verify before claiming done: config syntax check where possible
  (`luac -p` for awesome, `bash -n` for shell scripts), then reload the app.

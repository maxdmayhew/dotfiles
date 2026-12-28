# dotfiles

My Arch + i3 laptop setup: configs, packages, and one script to rebuild it.

![Arch + i3 desktop with a terminal showing fastfetch](images/screenshot.png)



## New laptop, start to finish

1. Boot the Arch ISO and run `archinstall`. Pick the **i3** desktop profile,
   NetworkManager, pipewire, and create your user with sudo.
2. Reboot, log in, connect to wifi (`nmtui`), then:

   ```sh
   sudo pacman -S --needed git
   git clone https://github.com/maxdmayhew/dotfiles ~/code/dotfiles
   ~/code/dotfiles/install.sh
   ```
3. Set up GitHub over SSH (once per laptop, see below), then log out and back in.

`install.sh` is meant to be re-run: change something in this repo, run it
again, and it applies whatever isn't in place yet. Steps that are already done
are skipped (no pacman run if nothing is missing, no sudo prompts for services
that are already enabled), so a re-run takes a few seconds. It:
- installs anything missing from `packages/pacman.txt`
- installs `yay` and anything missing from `packages/aur.txt` (ddev, 1Password, Slack)
- symlinks every file under `home/` into `~`, and backs up anything it would
  overwrite to `~/.dotfiles-backup/<timestamp>/`
- enables the units in `packages/services.txt` and turns on ufw
- copies `system/` into `/etc`, sets the timezone to America/New_York, makes zsh the login shell
- installs Claude Code if it's missing
- sets dark mode and Firefox as the default browser
- reloads i3 / Xresources if you're in a graphical session
- **ends with a summary**: `ok` for each thing in place, `MISS` for anything it
  couldn't do, and `note` for packages you installed by hand that aren't in
  `packages/*.txt` (a new laptop wouldn't get those)

Flags: `--no-packages`, `--no-aur`, `--no-services`, `--no-claude`, `--links-only`.

## GitHub over SSH

Git talks to GitHub over SSH only: `home/.gitconfig` rewrites every
`https://github.com/` URL to `git@github.com:`, so all repos (personal and work)
use the same key. Once per laptop:

```sh
ssh-keygen -t ed25519 -C "maxdmayhew@gmail.com"   # pick a passphrase
cat ~/.ssh/id_ed25519.pub                        # paste at github.com/settings/keys
ssh -T git@github.com                            # should greet you by username
```

If a work org uses SSO, click **Configure SSO -> Authorize** next to the key on
that page, or its repos will still say "not found". `ssh-agent` runs as a user
service, so the passphrase is asked once per login.

## Changing things

The files in `~` are symlinks into this repo, so editing `~/.config/i3/config`
*is* editing the repo. Afterwards:

```sh
cd ~/code/dotfiles && git add -A && git commit -m "what changed" && git push
```

- **New package?** Add it to `packages/pacman.txt` (or `packages/aur.txt` for AUR).
  The summary at the end of a run reminds you if you forget.
- **New config file?** Move it into `home/` at the same relative path and re-run
  `./install.sh --links-only`.
- **Notable change?** Add a line to `SETUP-LOG.md`.

## Layout

```
install.sh              the bootstrap script
packages/pacman.txt     packages to install
packages/aur.txt        AUR packages (via yay)
packages/omarchy.txt    built from Omarchy's package recipes (Folio)
packages/services.txt   systemd units to enable
home/                   mirrors $HOME, symlinked in
SETUP-LOG.md            what was done on each machine and why
archive/                the old macOS dotfiles (yabai, Vial layouts), kept for reference
```

## Ideas / TODO
- Pick one login screen (`cosmic-greeter` vs `lightdm`) and drop the other

# dotfiles

My Arch + i3 laptop setup: configs, packages, and one script to rebuild it.

## New laptop, start to finish

1. Boot the Arch ISO and run `archinstall`. Pick the **i3** desktop profile,
   NetworkManager, pipewire, and create your user with sudo.
2. Reboot, log in, connect to wifi (`nmtui`), then:

   ```sh
   sudo pacman -S --needed git
   git clone <your-repo-url> ~/dotfiles
   ~/dotfiles/install.sh
   ```
3. Log out and back in. That's it.

`install.sh` is meant to be re-run: change something in this repo, run it
again, and it applies whatever isn't in place yet. Steps that are already done
are skipped (no pacman run if nothing is missing, no sudo prompts for services
that are already enabled), so a re-run takes a few seconds. It:
- installs anything missing from `packages/pacman.txt`
- installs `yay` and anything missing from `packages/aur.txt` (VS Code)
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

## Changing things

The files in `~` are symlinks into this repo, so editing `~/.config/i3/config`
*is* editing the repo. Afterwards:

```sh
cd ~/dotfiles && git add -A && git commit -m "what changed" && git push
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
packages/services.txt   systemd units to enable
home/                   mirrors $HOME, symlinked in
SETUP-LOG.md            what was done on each machine and why
```

## Ideas / TODO
- Pick one login screen (`cosmic-greeter` vs `lightdm`) and drop the other
- Push this repo to a private GitHub repo so a new laptop can just clone it

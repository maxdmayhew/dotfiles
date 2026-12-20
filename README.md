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

`install.sh` is safe to re-run. It:
- installs everything in `packages/pacman.txt` (`--needed`, so nothing is reinstalled)
- symlinks every file under `home/` into `~`, and backs up anything it would
  overwrite to `~/.dotfiles-backup/<timestamp>/`
- enables the units in `packages/services.txt` and turns on ufw
- installs Claude Code if it's missing
- reloads i3 / Xresources if you're in a graphical session

Flags: `--no-packages`, `--no-services`, `--no-claude`, `--links-only`.

## Changing things

The files in `~` are symlinks into this repo, so editing `~/.config/i3/config`
*is* editing the repo. Afterwards:

```sh
cd ~/dotfiles && git add -A && git commit -m "what changed" && git push
```

- **New package?** Add it to `packages/pacman.txt`.
- **New config file?** Move it into `home/` at the same relative path and re-run
  `./install.sh --links-only`.
- **Notable change?** Add a line to `SETUP-LOG.md`.

## Layout

```
install.sh              the bootstrap script
packages/pacman.txt     packages to install
packages/services.txt   systemd units to enable
home/                   mirrors $HOME, symlinked in
SETUP-LOG.md            what was done on each machine and why
```

## Ideas / TODO
- Touchpad: tap-to-click and natural scrolling via an xorg libinput snippet
- Pick one login screen (`cosmic-greeter` vs `lightdm`) and drop the other
- Push this repo to a private GitHub repo so a new laptop can just clone it

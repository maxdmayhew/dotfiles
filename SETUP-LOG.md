# Setup log

## Laptop: Arch Linux + i3, Dec 19–20 2026

Rebuilt from `/var/log/pacman.log`, `~/.bash_history`, file timestamps,
and the i3 config backup. Times are local (EST).

### 1. Base install via archinstall (Dec 19, ~22:20)
- Kernel `linux` + `intel-ucode`, `linux-firmware`, `sudo`, `efibootmgr`, `zram-generator`
- Networking: `networkmanager`, `wpa_supplicant`, `network-manager-applet`
- Bluetooth: `bluez`, `bluez-utils`
- Audio: `pipewire` (+ alsa/jack/pulse), `wireplumber`, `sof-firmware`
- Power: `power-profiles-daemon`. Firewall: `ufw`
- Graphics: mesa + Intel/AMD/nouveau drivers and Vulkan (archinstall's "all open-source" profile)
- Desktop: `i3-wm`, `i3status`, `i3blocks`, `i3lock`, `xss-lock`, `dmenu`, `xterm`, `xorg-server`, `xorg-xinit`
- Login screen: both `lightdm` and `cosmic-greeter` are installed; **`cosmic-greeter` is the one enabled**
- Tools: `vim`, `nano`, `htop`, `wget`, `openssh`, `smartmontools`, `xdg-utils`, `noto-fonts`
- Enabled services: NetworkManager, bluetooth, power-profiles-daemon, ufw, fstrim.timer, systemd-timesyncd
- Keyboard: `/etc/X11/xorg.conf.d/00-keyboard.conf` (US layout, written by `localectl`)

### 2. First boot (Dec 19, 23:29)
- `sudo pacman -Syu firefox`

### 3. Getting Claude Code running (Dec 20, 02:10–02:20)
- `pacman -S wl-clipboard`: Wayland clipboard tool, which doesn't help on X11
- `pacman -S xclip`: the X11 clipboard tool you actually need under i3
- `pacman -S neofetch` failed because it's no longer in the Arch repos. Use `fastfetch`
- `pacman -Syu curl git base-devel`
- Installed Claude Code: `curl -fsSL https://claude.ai/install.sh | bash`
- Added `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc`. The first attempt
  had a quoting typo and was fixed in vim

### 4. i3 theming with Claude (Dec 20, 02:24–02:26)
- Backed up the original config to `~/.config/i3/config.bak-2026-12-20`
- `~/.config/i3/config`:
  - Font: DejaVu Sans Mono / Adwaita Mono 9
  - Palette: dark grey `#1c1c1c`, blue accent `#4a86c8`, orange `#e6762c`
  - Gaps (inner 10 / outer 2), 2px borders, no title bars
  - Autostart: `picom` (compositor), `feh` (wallpaper), `xrdb` (terminal colors)
  - `$mod+Return` opens alacritty, or xterm if it's missing
  - Themed dmenu on `$mod+d`
  - Bar at the bottom, matching colors
- New files: `~/.config/i3/wallpaper.png`, `~/.config/i3status/config`,
  `~/.config/alacritty/alacritty.toml`, `~/.config/picom/picom.conf`,
  `~/.Xresources` (xterm colors)
- **Gap:** `alacritty`, `picom`, `feh` and `ttf-dejavu` were never installed, so the
  wallpaper, transparency and alacritty didn't work yet. They're now in
  `packages/pacman.txt`, so running `install.sh` fixes it.

### 5. Touchpad (Dec 20)
- Checked: **no touchpad config was changed.** There's no libinput or xorg touchpad
  file and no xinput commands. Any difference in behavior came from X/i3
  restarting with libinput defaults.
- TODO: if you want tap-to-click or natural scrolling, add
  `system/etc/X11/xorg.conf.d/30-touchpad.conf` (see README).

### 6. Ctrl+Backspace = delete word (Dec 20)
- In xterm, Ctrl+Backspace sends the same code as plain Backspace, so it only deleted one character.
- `.Xresources`: an XTerm translation maps Ctrl+Backspace to `^W` (0x17).
- `alacritty.toml`: a `[keyboard]` binding does the same.
- `^W` deletes the previous word in bash, vim insert mode and Claude Code.
- Applies to **new** xterm windows (i3 runs `xrdb -merge ~/.Xresources` at login).

### 7. Made this repo (Dec 20)
- `~/dotfiles`: configs, package list, services list, `install.sh`, this log.

### 8. Caps Lock = Ctrl (Dec 20)
- First done with a one-off `setxkbmap -option ctrl:nocaps`, which only lasts for the current X session, so it was gone after a restart.
- Now in the i3 config: `exec_always --no-startup-id setxkbmap -option ctrl:nocaps`.
- System-wide alternative (also covers the login screen, needs sudo):
  `sudo localectl set-x11-keymap us pc105+inet "" ctrl:nocaps,terminate:ctrl_alt_bksp`

### 9. Smaller terminal font (Dec 20)
- Terminal text was too large; Alacritty `size` 9.5 → 7, XTerm `faceSize` 9 → 7.
- Alacritty picks this up live; XTerm needs `xrdb -merge ~/.Xresources` (or a re-login) and a new window.

### 10. Screen tearing when scrolling in Firefox (Dec 20)
- Graphics drivers checked and fine: Intel integrated graphics, `modesetting` X driver, Mesa `iris`, hardware accelerated. picom was already running with `vsync = true`.
- Fix: turn on the X server's `TearFree` option in `/etc/X11/xorg.conf.d/20-modesetting.conf` (kept in this repo under `system/`).
- `install.sh` now copies everything under `system/` into `/etc` (needs sudo; skipped with `--no-services`).
- Takes effect after restarting X (log out and back in, or reboot).

### 11. Touchpad tap to click (Dec 20)
- libinput leaves tapping off by default.
- Fix: `/etc/X11/xorg.conf.d/30-touchpad.conf` (kept in this repo under `system/`) turns on `Tapping`, with 1/2/3-finger taps = left/right/middle click.
- Added `xf86-input-libinput` to `packages/pacman.txt` (was already installed here).
- Takes effect after restarting X.

### 12. Caps Lock = Ctrl kept getting lost (Dec 20)
- The i3 `setxkbmap` line (entry 8) was in place, but Caps was back to normal after the laptop woke from suspend at 19:56. i3 had started at 04:14 and never re-ran the line.
- Cause: `setxkbmap` changes the keyboards present at that moment. When X re-adds a keyboard (after resume, or a USB/Bluetooth one plugged in), it gets the X server's defaults from `/etc/X11/xorg.conf.d/00-keyboard.conf`, which don't include `ctrl:nocaps`.
- Fix: `/etc/X11/xorg.conf.d/10-keyboard-caps.conf` (in `system/`) sets `ctrl:nocaps` as the server default for every keyboard. The i3 line stays, so a running session can be fixed without restarting X.

### 13. Apps, zsh, dark theme, 12-hour clock, run summary (Dec 20)
- Discord and zsh had been installed by hand (19:57, 20:03) but weren't in the package list. Added both.
- **VS Code:** official Microsoft build, `visual-studio-code-bin` from the AUR. New `packages/aur.txt`; `install.sh` bootstraps `yay` (from `yay-bin`) and installs that list.
- **zsh:** `home/.zshrc` with history, completion, the same colors as the i3 theme in the prompt (plus git branch), autosuggestions and syntax highlighting (pacman plugins). `install.sh` makes zsh the login shell with `sudo chsh`.
- **Theme:** Adwaita-dark GTK theme (`gnome-themes-extra`), Papirus-Dark icons, `noto-fonts-emoji`. Set in `~/.config/gtk-3.0` and `gtk-4.0/settings.ini`, `~/.gtkrc-2.0`, plus `gsettings color-scheme prefer-dark` so Firefox and GTK4 apps go dark too.
- **Bar clock:** i3status shows `Sun Dec 20  8:07 PM`, pinned to America/New_York. `install.sh` also sets the system timezone to that.
- **Summary at the end of every `install.sh` run:** lists what's in place, what's missing, and packages installed by hand that aren't in the lists. Re-runs skip finished steps (no pacman/yay if nothing is missing, no sudo for services already enabled), so it's quick to run again after each change. (There was briefly a `--check` dry-run flag; dropped because you'd rather just run the script.)

### 14. GitHub (Dec 20)
- Added `github-cli` (`gh`) to the package list and `home/.gitconfig` (name, email, `main` as default branch, and git uses `gh`'s login for github.com).
- Log in once per laptop with `gh auth login` (interactive, so it isn't in `install.sh`).

### 15. fastfetch on new terminals (Dec 20)
- `home/.zshrc` runs `fastfetch` when an interactive shell starts. Used instead of neofetch, which was abandoned in 2024 and is no longer in the official repos. `fastfetch` was already in `packages/pacman.txt`.

### 16. Moving a window follows it (Dec 21)
- `$mod+Shift+<n>` now moves the window to workspace n and switches you there too. Stock i3 leaves you on the old workspace; following the window is Hyprland's default (`movetoworkspace`).

### 17. Tap to click stopped after resume (Dec 21)
- The xorg setting was still installed and active (X reported tapping enabled), but taps stopped working after the 11:52 resume. Turning the touchpad off and on in X didn't help.
- Reloading the driver brought it back: `sudo modprobe psmouse` (after `modprobe -r psmouse`). Not yet confirmed whether taps work after that, or whether a resume hook is needed.

### 18. GitHub Desktop and a keyring (Dec 21)
- Installed `github-desktop-bin` from the AUR (added to `packages/aur.txt`). The from-source `github-desktop` build was tried first and removed.
- GitHub Desktop stores its login in the Secret Service, so `gnome-keyring` (the daemon) and `seahorse` (a GUI to manage it) are now in `packages/pacman.txt`. A "Default keyring" was created in `~/.local/share/keyrings/`. It's a secret, so it isn't in this repo; each laptop makes its own the first time an app asks.
- GitHub Desktop changed `home/.gitconfig`: name is now `max mayhew`, plus a `git-lfs` filter. Added `git-lfs` to the package list so the filter works from the command line too (GitHub Desktop bundles its own copy).
- The login screen is cosmic-greeter, which doesn't unlock gnome-keyring at login. Expect a keyring password prompt the first time an app needs it after each login.

### 19. Moved to ~/code/dotfiles; GitHub over SSH (Dec 21)
- This repo now lives at `~/code/dotfiles`, merged into the old `maxdmayhew/dotfiles` GitHub repo. The old macOS files are in `archive/`. Symlinks in `~` were re-pointed here.
- Dropped GitHub Desktop: it couldn't see some work repos (orgs can block its OAuth app). Removed from `packages/aur.txt`.
- Git now uses SSH for everything: `home/.gitconfig` rewrites `https://github.com/` to `git@github.com:` (replacing the `gh` credential helper), and `home/.ssh/config` points github.com at `~/.ssh/id_ed25519`. `ssh-agent.socket` is enabled as a systemd user service and `SSH_AUTH_SOCK` is set in `.zshrc`. Make the key and add it to GitHub once per laptop (README, "GitHub over SSH").

### 20. rofi launcher instead of dmenu (Dec 21)
- `$mod+d` opens `rofi -show drun`: a centered, rounded launcher with app icons and fuzzy search, styled like Hyprland's default launcher (wofi, which is Wayland-only so it can't run under i3). Colors match the i3 theme; config in `home/.config/rofi/config.rasi`.
- Inside rofi, `Ctrl+Tab` switches between apps, commands (`run`) and open windows.
- Falls back to the old themed dmenu if rofi isn't installed. Added `rofi` to `packages/pacman.txt`.

### 21. System menu on Super+Space (Dec 21)
- `home/.local/bin/sysmenu`: a nested rofi menu, modeled on Omarchy's. Main menu: Apps, Capture (region / full / window screenshots to `~/Pictures/Screenshots` + clipboard), Toggle (Wi-Fi, Bluetooth, mute), Setup (Wi-Fi, Bluetooth, audio, edit i3/alacritty/rofi/zsh configs, dotfiles in VS Code), Install / Remove a package, Update (system or `install.sh`), About (fastfetch), System (lock, suspend, log out, reboot, shut down; the last three ask first).
- Esc in a submenu goes back to the main menu. Bound to `Mod4+space` (Super) in the i3 config, since `$mod` is Alt.
- Added `maim` and `xdotool` (screenshots) and `dunst` (notifications) to `packages/pacman.txt`.
- Restyled to look like Omarchy's menu in the i3 colors (`home/.config/rofi/sysmenu.rasi`): narrow box with a square 2px blue border, a search line on top, and a Nerd Font glyph in blue before each label instead of app icons. The selected row turns blue on dark grey. The glyphs come from `ttf-dejavu-nerd` (the same DejaVu Sans Mono, plus icons), now in `packages/pacman.txt`. The app launcher on `$mod+d` keeps its own look.
- Fix: rofi was mixing its built-in light theme into ours, so rows kept the stock beige/teal colors. Both looks now start with `@theme "/dev/null"`. The launcher's look moved out of `config.rasi` into `launcher.rasi` (config.rasi now holds only settings plus `@theme "launcher"`), so `-theme sysmenu.rasi` fully replaces it for the Super+Space menu.

## 2026-12-21 — Docker + DDEV (for the Emory Libraries Drupal site)
- Added `docker`, `docker-buildx`, `docker-compose`, `mkcert`, `nss` to `packages/pacman.txt`, `ddev-bin` to `packages/aur.txt`, `docker.service` to `packages/services.txt`.
- `install.sh` now adds you to the `docker` group, starts docker if it's enabled but not running, and runs `mkcert -install` once (local CA so `https://*.ddev.site` is trusted). The summary checks all three.
- The docker group only takes effect after logging out and back in (or `newgrp docker` in one shell).

### 22. Omarchy-style menu, cheatsheet, notifications (Dec 21)
- `sysmenu` main menu is now Apps, Learn, Trigger, Style, Setup, Install, Remove, Update, About, System, with a "Go…" search hint (each submenu's hint is its name). Learn: keybindings, i3 user guide, Arch Wiki, this log, the README. Trigger: Capture + Toggle. Style: wallpaper picker (`~/Pictures/Wallpapers` + the default; the pick is saved in `~/.local/state/sysmenu/wallpaper` and restored by i3 at login) and shortcuts to edit the i3/alacritty/rofi/dunst looks.
- Look (`sysmenu.rasi`): solid dark panel, thin grey border, dark search field, roomy rows, selected row in blue on dark grey.
- **Super+K**: keybinding cheatsheet, read live from the i3 config, so new bindings show up automatically.
- **Notifications** (`home/.config/dunst/dunstrc`): cards in the top-right with a thin grey border, bold title, dark background. Left click runs the card's action, right click dismisses.
- **Welcome cards at login** (`home/.local/bin/welcome`, started by i3): "Click to set up Wi-Fi" whenever you log in offline; "Update system" and "Learn keybindings" on the first login only (marker in `~/.local/state/sysmenu/welcomed`).
- picom no longer dims rofi and dunst (they're never "focused", so `inactive-opacity` made them see-through).

### 23. polybar top bar replaces i3bar + i3status (Dec 21)
- `home/.config/polybar/config.ini`, started by `launch.sh` from i3 (`exec_always`, so an i3 reload restarts it; one bar per monitor via `xrandr`). Top of the screen, `#161616` like the old bar, DejaVu Sans Mono Nerd Font.
- Left: Arch logo (click = system menu, right click = app launcher), i3 workspaces (current one white with a blue underline). Center: clock, same format as before (`Mon Dec 21  2:35 PM`); click for the full date with seconds. Right: tray (nm-applet), Bluetooth (click toggles, right click opens `bluetoothctl`; shows the connected device), Wi-Fi signal (click opens `nmtui`), volume (scroll to change, click to mute), CPU, battery (red under 15%, green animation while charging).
- Removed the old bar: the `bar {}` block, `~/.config/i3status/config`, and `i3status` / `i3blocks` from `packages/pacman.txt`. Added `polybar` and `xorg-xrandr`. The volume keys no longer need to poke i3status (polybar updates live).

### 24. Gentler login lockout (Dec 21)
- `system/etc/security/faillock.conf`: the account locks after **10** failed password attempts within 15 minutes (Arch default: 3), and the lock lasts **2 minutes** (default: 10). This applies to every password prompt: the lock screen, sudo and login.
- Why: on Dec 21 two sudo prompts with no terminal (from a Claude session) plus one typo locked the account, so i3lock refused the correct password after resume and the only way back in was a reboot.
- If it locks anyway: Ctrl+Alt+F2, log in, `faillock --user giz --reset`, then Ctrl+Alt+F1. Or just wait 2 minutes.

### 25. Touchpad in PS/2 mode for reliable tap-to-click (Dec 21)
- `system/etc/modprobe.d/psmouse.conf`: `options psmouse synaptics_intertouch=0`, so the Synaptics TM3471 touchpad uses plain PS/2 instead of RMI4 over SMBus.
- Why: tap-to-click stopped working twice (once after resume, once after a plain reboot), even though X had `Tapping` on. The cursor still moved, but taps were lost until `sudo modprobe -r psmouse` then `sudo modprobe psmouse` (run separately) reloaded the driver. The X config (`30-touchpad.conf`) was fine.
- Takes effect after `install.sh` + reboot. Check: `cat /sys/module/psmouse/parameters/synaptics_intertouch` prints `0`.
- If tracking feels worse, delete the file (and `/etc/modprobe.d/psmouse.conf`) to revert. If taps still break, the fallback is a systemd unit that reloads psmouse after boot and resume.

### 26. System menu on Alt+Space (Dec 21)
- `sysmenu` (rofi) now opens with **Alt+Space** instead of Super+Space. i3's `focus mode_toggle` (switch focus between tiled and floating windows), which was on Alt+Space, moved to **Super+Space**.

### 27. Removed dmenu (Dec 21)
- rofi does everything now: `$mod+d` runs `rofi -show drun` directly with no dmenu fallback, and `dmenu` is gone from `packages/pacman.txt`. On a machine that already has it: `sudo pacman -Rns dmenu`. (`rofi -dmenu` in the scripts is a rofi mode and doesn't need the package.)

### 28. Fixed the polybar clock (Dec 21)
- The bar showed `Mon Dec %-d  %-I:29 PM`: polybar doesn't support the no-padding codes `%-d` / `%-I`. Now uses `%e` and `%l`, which pad single digits with a space.

### 29. Type an app name in the system menu; Alt+Space also closes it (Dec 21)
- Alt+Space now searches installed apps as well as the menu entries (rofi `combi` mode): type `firefox`, press Enter. It opens looking the same, with the apps listed below the menu entries.
- **Alt+Space** closes rofi too, from any submenu; Esc in a submenu still goes back. Set with `kb-cancel` in `config.rasi`, and `pick()` in `sysmenu` for submenus, because i3 never sees the key while rofi has the keyboard.

### 30. VS Code is the default editor (Dec 21)
- `.zshrc`: `EDITOR` / `VISUAL` are `code --wait` (git commit, sudoedit), or vim when there's no desktop (Ctrl+Alt+F2 console, ssh).
- `install.sh` points text and code file types at VS Code with `xdg-mime` (html stays with Firefox) and checks it in the summary.
- `sysmenu`: Style and Setup > Shell open configs straight in VS Code. i3 reloads, and dunst restarts, once you close the file's tab.

### 31. Zed replaces VS Code (Dec 21)
- For performance: Zed is a native app, VS Code is Electron. `zed` added to `packages/pacman.txt`, `visual-studio-code-bin` removed from `packages/aur.txt`. The command is `zeditor` on Arch.
- `EDITOR` / `VISUAL`, text file types and the `sysmenu` edit entries all point at Zed now (still vim without a desktop).
- On a machine that has VS Code: run `install.sh`, then `sudo pacman -Rns visual-studio-code-bin`. Its settings stay in `~/.config/Code` and `~/.vscode`.

### 32. Memory in polybar + btop (Dec 21)
- New `memory` module next to CPU: memory in use, red above 85% (CPU does the same).
- Clicking CPU or memory opens `btop` in a terminal (`home/.config/polybar/monitor.sh`), or htop if btop isn't installed. Added `btop` to `packages/pacman.txt`.

### 33. Zed settings in the dotfiles (Dec 21)
- `home/.config/zed/settings.json` is now tracked and linked, with the file explorer (project panel) docked on the left. Changes made in Zed's settings land here, so commit them to keep them.

### 34. Zed scale and alias (Dec 21)
- `.Xresources`: `Xft.dpi: 96`, because Zed guessed a 1.67x scale from the panel size.
- `.zshrc`: `z` runs `zeditor`.

### 35. Zed git panel on the left (Dec 21)
- `git_panel` docked left in `home/.config/zed/settings.json`, next to the file explorer.

### 36. Zed: PHP/Drupal, no AI panel, scale fix everywhere (Dec 21)
- `settings.json`: installs the PHP and Twig extensions, treats `.module`, `.install`, `.theme`, `.inc`, `.profile` and `.engine` as PHP, saves when you leave a file, turns off the AI panel and usage data.
- Scale: `GPUI_X11_SCALE_FACTOR=1` replaces the `Xft.dpi: 96` from 34, so only Zed is affected. Set in `.zshrc` (terminals), `sysmenu`, and a copy of Zed's desktop entry in `home/.local/share/applications/` (rofi, opening files).

### 37. System stats card (Dec 21)
- Left click on CPU or memory in polybar shows a card (`home/.config/polybar/stats.py`): CPU, memory and disk bars, CPU temperature, and the top 5 apps by memory with all their processes added up. Click again to close it; it updates every 5 seconds while open. Right click opens btop (or htop).
- Fix: dunst couldn't start ("Cannot open X11 display"), so no notifications appeared. i3 now passes `DISPLAY` and `XAUTHORITY` to systemd/dbus services at startup.
- Notifications sit just below the bar instead of covering it.

### 38. Audit (Dec 21)
- Added `libnotify` (notifications), `python` (stats card) and `xorg-setxkbmap` (Caps as Ctrl in the i3 config) to `packages/pacman.txt`: they were only here because other packages pulled them in.
- `install.sh` marks every listed package as explicitly installed. Before this, `pacman -Rns lightdm` would have removed `xorg-server` too.
- Leftovers safe to remove after running `install.sh`: `lightdm-gtk-greeter lightdm i3status i3blocks ddev-bin-debug github-desktop-bin-debug`, with plain `pacman -R`.

### 39. Folio file manager (Dec 21)
- [Folio](https://github.com/omacom/folio) ("Files", Omarchy's file manager): **Super+Shift+F**, and the default for opening folders. Runs fine on X11/i3; about 95 MB of memory.
- It isn't in the repos or the AUR. `install.sh` builds it from Omarchy's PKGBUILD (`packages/omarchy.txt`, about 3 minutes) and rebuilds it when there's a new version. cmake is removed again afterwards.
- Colors: `home/.local/state/omarchy/current/theme/colors.toml`, the path Folio reads an Omarchy theme from.
- Added `udisks2` + `gvfs` (USB drives, trash), `ffmpegthumbnailer`, and `xdg-terminal-exec` (Open Terminal Here, set to Alacritty in `xdg-terminals.list`).
- Touchpad: the PS/2 fix from 25 had been installed but never loaded (no reboot since). psmouse loads after root is mounted, so `/etc/modprobe.d` is enough and the initramfs doesn't need rebuilding.

### 40. Power actions in the main menu search (Dec 21)
- Alt+Space, then type `shut down`, `reboot`, `suspend`, `lock` or `log out`. They're hidden below the visible entries; System still lists them too. Shut down, reboot and log out ask first.

### 41. Slack, Chromium, PHP (Dec 22)
- Added `slack-desktop` to `packages/aur.txt`, `chromium` and `php` to `packages/pacman.txt`.
- The Slack app is `slack-desktop`. The AUR package called `slack` is an unrelated timer tool.

### 42. Monitor GUI tried and removed (Dec 22)
- Tried ARandR + autorandr (Setup > Displays in the menu); didn't like it, so it's all gone again.
- i3 doesn't turn on an external monitor by itself: `xrandr --output HDMI-2 --auto --right-of eDP-1`.

### 43. Cursor size (Dec 22)
- `.Xresources`: `Xcursor.size: 24` (and the Adwaita theme). With no size set, some apps scale the cursor to the combined height of all monitors, so it got huge with an external monitor stacked above the laptop.

### 44. Screenshot keys (Dec 23)
- **Alt+T** takes the full screen, **Alt+Shift+T** lets you drag a region. Both save to `~/Pictures/Screenshots` and copy to the clipboard, same as Trigger > Capture in the menu (`sysmenu shot full|region`).

### 45. Mirror to a TV (Dec 27)
- Alt+Space, then **Mirror** (also found by `cast`, `tv` or `roku`): pick a TV, pick Mirror again to stop. It's `home/.local/bin/mirror`, which runs [doubletake](https://github.com/omarroth/doubletake) (AirPlay, over normal Wi-Fi, with sound). The first time on a TV, type the code it shows.
- A TV that isn't listed probably has AirPlay turned off in its settings.
- Added `doubletake-bin` to `packages/aur.txt` and `gst-plugin-va` to `packages/pacman.txt`. `install.sh` opens UDP 60000:60010 to the local network for it.
- Tried and dropped: Chromium's Cast (Rokus don't support it) and Miracast with `gnome-network-displays` (the Rokus never start the video).

### 46. Monitors in the launcher (Dec 27)
- Alt+Space, then type `monitor` or `display`. Opens `lxqt-config-monitor` (used since Dec 22), which its own launcher entry hides outside LXQt.
- Added `lxqt-config` to `packages/pacman.txt`.

### 47. One Wi-Fi icon (Dec 27)
- Removed polybar's own Wi-Fi module: it duplicated the `nm-applet` icon and couldn't be clicked.

### 48. Godot and ares (Dec 29)
- Added `godot` (game engine) and `ares-emu` (multi-system emulator) to `packages/pacman.txt`. Both had been installed by hand.

### 49. Screen recording (Dec 29)
- **Alt+Y** starts recording the full screen, Alt+Y again stops. Saves an MP4 to `~/Pictures/Videos`, with desktop sound but no microphone (`sysmenu record`).
- Also in the menu: Alt+Space, then type `record` (full screen or a region), or Trigger > Record.
- Added `ffmpeg` and `slop` to `packages/pacman.txt`: they were only here because other packages pulled them in.

### 50. Window layouts (Dec 29)
- New windows place themselves: the first is full width, the second takes the right 30%, more stack on the right, and from the fourth side window on they become tabs. Each workspace remembers its own layout until logout.
- **Super+L** shows the six layouts as pictures (1-6 picks). **Super+1..6** switches directly, **Super+0** is manual (stock i3), **Super+Enter** puts the focused window in the main spot.
- First version flashed: windows were drawn at wrong sizes on the way. i3 redraws whenever a container runs empty, so the script now reuses containers and trades windows between them.
- Alt+Shift+arrows / J K L ; go through `i3-layout move`: with plain i3 moves, a window with nowhere to go flickered (moved out, then put back).
- `~/.local/bin/i3-layout` (plain Python, no new packages), look in `~/.config/rofi/layout.rasi`. Started from the i3 config; the default is `DEFAULT` at the top of the script.

### 51. Webcam (Dec 30)
- Added `snapshot` (GNOME's camera app: photos and videos) to `packages/pacman.txt`. Alt+Space, then **Webcam** (renamed from "Camera" in `org.gnome.Snapshot.desktop`).
- The webcam needs no driver or setup. If the picture is black, slide open the shutter above the screen.
- `~/.config/user-dirs.dirs` says where Pictures and Videos are. Without it the app fails with "could not take picture". Photos go to `~/Pictures/Camera`, videos to `~/Pictures/Videos/Camera`.
- Tried and dropped: a launcher entry for `ffplay`. It only shows the picture, it can't take one.

### 52. Spotify (Jan 1)
- Added `spotify` to `packages/aur.txt`. It had been installed by hand. Alt+Space finds it by name, like any app that installs a `.desktop` file.

### 53. Bluetooth icon (Jan 2)
- Added `blueman` to `packages/pacman.txt`. Its tray icon (`blueman-applet`, started from the i3 config) sits next to the Wi-Fi one: click it to pair, connect and forget devices. Alt+Space > Setup > Bluetooth opens the same window.
- Removed polybar's own Bluetooth module, which could only turn it on and off.

### 54. Brightness keys, mute light (Jan 2)
- The brightness keys work, 5% a step. Added `brightnessctl` to `packages/pacman.txt`. The bar shows the current brightness, left of the volume.
- The mute key's light didn't come on with Bluetooth headphones: it follows the laptop's own speaker, and the key only muted the headphones. The key now mutes every output (`sysmenu mute`).

### 55. Lock after 20 minutes (Jan 2)
- The screen locks and turns off after 20 idle minutes instead of X's default 10: `system/etc/X11/xorg.conf.d/40-idle.conf`. Takes effect at the next login after `install.sh`.

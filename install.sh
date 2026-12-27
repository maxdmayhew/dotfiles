#!/usr/bin/env bash
# Rebuild my Arch + i3 setup on a fresh laptop.
#
#   git clone https://github.com/maxdmayhew/dotfiles ~/code/dotfiles && ~/code/dotfiles/install.sh
#
# Re-run it whenever you change something in this repo: steps that are already
# done are skipped, existing files are backed up before being replaced with
# symlinks, and it ends with a summary of anything still missing.
#
# Flags:
#   --no-packages   skip pacman + AUR installs
#   --no-aur        skip AUR installs (yay, ddev, 1Password, Slack)
#   --no-services   skip systemd units, /etc files, timezone, login shell
#   --no-claude     skip installing Claude Code
#   --links-only    skip all of the above, just symlink dotfiles
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMEZONE="America/New_York"
SHELL_BIN="/usr/bin/zsh"
OMARCHY_PKGS="https://raw.githubusercontent.com/omacom/omarchy-pkgs/HEAD/pkgbuilds"
DO_PKGS=1 DO_AUR=1 DO_SVCS=1 DO_CLAUDE=1
for a in "$@"; do
  case "$a" in
    --no-packages) DO_PKGS=0 DO_AUR=0 ;;
    --no-aur)      DO_AUR=0 ;;
    --no-services) DO_SVCS=0 ;;
    --no-claude)   DO_CLAUDE=0 ;;
    --links-only)  DO_PKGS=0 DO_AUR=0 DO_SVCS=0 DO_CLAUDE=0 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "unknown flag: $a" >&2; exit 1 ;;
  esac
done

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
list() { grep -vE '^\s*(#|$)' "$1"; }

# text and code files that open in Zed (html stays with Firefox)
EDITOR_DESKTOP=dev.zed.Zed.desktop
TEXT_TYPES=(text/plain text/markdown text/css text/csv text/javascript text/rust
  text/x-c text/x-c++ text/x-chdr text/x-csrc text/x-c++hdr text/x-c++src text/x-go
  text/x-java text/x-log text/x-lua text/x-makefile text/x-patch text/x-python
  text/x-python3 text/x-tex application/json application/sql application/toml
  application/typescript application/x-php application/x-ruby application/x-shellscript
  application/xml application/yaml application/x-zerosize inode/x-empty)
# prints the types above that don't open in Zed yet
not_editor() {
  local t
  for t in "${TEXT_TYPES[@]}"; do
    [[ $(xdg-mime query default "$t" 2>/dev/null) == "$EDITOR_DESKTOP" ]] || echo "$t"
  done
}

# --- summary: what's in place and what isn't (changes nothing) ---------------
summary() {
  local bad=0
  ok()   { printf '  \033[32mok\033[0m    %s\n' "$*"; }
  miss() { printf '  \033[31mMISS\033[0m  %s\n' "$*"; bad=$((bad+1)); }
  note() { printf '  \033[33mnote\033[0m  %s\n' "$*"; }

  say "Summary"

  local want_pkgs missing extra
  want_pkgs=$( { list "$DOT/packages/pacman.txt"; list "$DOT/packages/aur.txt"; list "$DOT/packages/omarchy.txt"; } | sort -u)
  missing=$(comm -23 <(echo "$want_pkgs") <(pacman -Qq | sort))
  if [[ -z $missing ]]; then ok "all $(wc -l <<<"$want_pkgs") packages installed"
  else for p in $missing; do miss "package not installed: $p"; done; fi

  # Things installed by hand that the lists don't know about: a new laptop
  # wouldn't get them. Add to pacman.txt/aur.txt, or uninstall.
  extra=$(comm -13 <(echo "$want_pkgs") <(pacman -Qqe | sort))
  for p in $extra; do note "installed but not in packages/*.txt: $p"; done

  local n=0 f
  while IFS= read -r -d '' f; do
    f="${f#"$DOT/home/"}"
    if [[ -L "$HOME/$f" && "$(readlink "$HOME/$f")" == "$DOT/home/$f" ]]; then n=$((n+1))
    else miss "not linked: ~/$f"; fi
  done < <(find "$DOT/home" -type f -print0)
  ok "$n dotfiles linked"

  local u
  while read -r u; do
    if systemctl is-enabled --quiet "$u" 2>/dev/null; then ok "enabled $u"
    else miss "service not enabled: $u"; fi
  done < <(list "$DOT/packages/services.txt")

  if [[ -d "$DOT/system" ]]; then
    while IFS= read -r -d '' f; do
      f="${f#"$DOT/system"}"
      if cmp -s "$DOT/system$f" "$f"; then ok "$f"
      else miss "not installed or out of date: $f"; fi
    done < <(find "$DOT/system" -type f -print0)
  fi

  local tz shell
  tz=$(timedatectl show -p Timezone --value 2>/dev/null || true)
  [[ $tz == "$TIMEZONE" ]] && ok "timezone $tz" || miss "timezone is '$tz', want $TIMEZONE"

  shell=$(getent passwd "$USER" | cut -d: -f7)
  [[ $shell == "$SHELL_BIN" ]] && ok "login shell $shell" || miss "login shell is $shell, want $SHELL_BIN"

  systemctl --user is-enabled --quiet ssh-agent.socket 2>/dev/null \
    && ok "ssh-agent (user service) enabled" || miss "ssh-agent.socket not enabled (systemctl --user enable --now ssh-agent.socket)"
  [[ -f $HOME/.ssh/id_ed25519 ]] && ok "ssh key ~/.ssh/id_ed25519" \
    || miss "no ssh key: ssh-keygen -t ed25519, then add ~/.ssh/id_ed25519.pub at github.com/settings/keys"

  id -nG "$USER" | grep -qw docker && ok "$USER in docker group" \
    || miss "$USER not in docker group (re-run install.sh, then log out/in)"
  systemctl is-active --quiet docker.service && ok "docker running" || miss "docker.service not running"
  grep -q "udp 60000:60010" /etc/ufw/user.rules 2>/dev/null && ok "firewall allows screen mirroring" \
    || miss "firewall blocks screen mirroring (re-run install.sh)"
  if command -v mkcert >/dev/null && [[ -f "$(mkcert -CAROOT)/rootCA.pem" ]]; then ok "mkcert CA installed"
  else miss "mkcert CA not installed (mkcert -install)"; fi

  if command -v claude >/dev/null || [[ -x "$HOME/.local/bin/claude" ]]; then ok "claude installed"
  else miss "claude not installed"; fi

  if command -v xdg-settings >/dev/null && [[ -n "${DISPLAY:-}" ]]; then
    [[ $(xdg-settings get default-web-browser 2>/dev/null) == firefox.desktop ]] \
      && ok "firefox is the default browser" || miss "firefox is not the default browser"
  fi

  if command -v xdg-mime >/dev/null; then
    [[ -z $(not_editor) ]] && ok "Zed opens text files" || miss "not opening in Zed:" $(not_editor)
    [[ $(xdg-mime query default inode/directory) == folio.desktop ]] \
      && ok "Folio opens folders" || miss "Folio doesn't open folders (xdg-mime default folio.desktop inode/directory)"
  fi

  echo
  if (( bad )); then
    printf '\033[1;31m%d thing(s) still missing.\033[0m See MISS lines above.\n' "$bad"
    return 1
  fi
  printf '\033[1;32mEverything is in place.\033[0m\n'
}

# 1. packages -----------------------------------------------------------------
if (( DO_PKGS )); then
  # only touch pacman when something is missing, so re-runs are quick
  need=$(comm -23 <(list "$DOT/packages/pacman.txt" | sort -u) <(pacman -Qq | sort))
  if [[ -n $need ]]; then
    say "Installing packages: $(echo $need)"
    # shellcheck disable=SC2086
    sudo pacman -Syu --needed --noconfirm $need
  fi
  # listed packages that came in as a dependency: mark them as wanted, so removing
  # something else with -Rs can't take them along (lightdm would take xorg-server)
  deps=$(comm -12 <(list "$DOT/packages/pacman.txt" | sort -u) <(pacman -Qqd | sort))
  if [[ -n $deps ]]; then
    say "Marking as explicitly installed: $(echo $deps)"
    # shellcheck disable=SC2086
    sudo pacman -D --asexplicit $deps >/dev/null
  fi
fi

# 1b. AUR (yay, then everything in aur.txt) ------------------------------------
if (( DO_AUR )); then
  if ! command -v yay >/dev/null; then
    say "Bootstrapping yay (AUR helper)"
    tmp=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$tmp"
  fi
  need=$(comm -23 <(list "$DOT/packages/aur.txt" | sort -u) <(pacman -Qq | sort))
  if [[ -n $need ]]; then
    say "Installing AUR packages: $(echo $need)"
    # shellcheck disable=SC2086
    yay -S --needed --noconfirm --answerdiff None --answerclean None $need
  fi
fi

# 1c. packages from Omarchy's recipes (not in the repos or the AUR; yay won't update
# them, so a re-run of this script does) ----------------------------------------
if (( DO_AUR )); then
  while read -r pkg <&3; do   # fd 3, so makepkg can't eat the list
    tmp=$(mktemp -d)
    if ! curl -fsSL -m 10 "$OMARCHY_PKGS/$pkg/PKGBUILD" -o "$tmp/PKGBUILD"; then
      echo "  couldn't check $pkg for updates (offline?)"
    else
      want=$(sed -nE 's/^pkgver=//p' "$tmp/PKGBUILD")-$(sed -nE 's/^pkgrel=//p' "$tmp/PKGBUILD")
      if [[ $(pacman -Q "$pkg" 2>/dev/null) != "$pkg $want" ]]; then
        say "Building $pkg $want (takes a few minutes)"
        had_cmake=$(pacman -Qq cmake 2>/dev/null || true)
        (cd "$tmp" && makepkg -si --noconfirm --nocheck) || echo "  building $pkg failed, carrying on"
        # cmake is 100 MB and only needed for the build
        if [[ -z $had_cmake ]] && pacman -Qq cmake >/dev/null 2>&1; then
          sudo pacman -Rs --noconfirm cmake >/dev/null || true
        fi
      fi
    fi
    rm -rf "$tmp"
  done 3< <(list "$DOT/packages/omarchy.txt")
fi

# 2. symlink dotfiles ---------------------------------------------------------
say "Linking dotfiles into \$HOME"
BACKUP="$HOME/.dotfiles-backup/$(date +%F_%H%M%S)"
cd "$DOT/home"
while IFS= read -r -d '' f; do
  rel="${f#./}"
  src="$DOT/home/$rel"
  dst="$HOME/$rel"
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
    continue                                    # already linked
  fi
  if [[ -e "$dst" || -L "$dst" ]]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "  backed up $rel"
  fi
  ln -s "$src" "$dst"
  echo "  linked    $rel"
done < <(find . -type f -print0)
cd - >/dev/null

# 3. services, /etc files, timezone, shell -------------------------------------
if (( DO_SVCS )); then
  while read -r unit; do
    if ! systemctl is-enabled --quiet "$unit" 2>/dev/null; then
      sudo systemctl enable "$unit" && echo "  enabled $unit"
    fi
  done < <(list "$DOT/packages/services.txt")
  # firewall: block incoming, allow outgoing (once; after that ufw.service keeps it on)
  if command -v ufw >/dev/null && ! grep -qx "ENABLED=yes" /etc/ufw/ufw.conf 2>/dev/null; then
    say "Turning on the firewall"
    sudo ufw default deny incoming >/dev/null
    sudo ufw default allow outgoing >/dev/null
    sudo ufw --force enable >/dev/null && echo "  ufw on"
  fi
  # screen mirroring (~/.local/bin/mirror): the TV answers on these ports
  if command -v ufw >/dev/null && ! grep -q "udp 60000:60010" /etc/ufw/user.rules 2>/dev/null; then
    sudo ufw allow from 192.168.0.0/16 to any port 60000:60010 proto udp >/dev/null && echo "  ufw: allowed screen mirroring"
  fi

  if [[ -d "$DOT/system" ]]; then
    cd "$DOT/system"
    while IFS= read -r -d '' f; do
      if ! cmp -s "$f" "/${f#./}"; then
        sudo install -Dm644 "$f" "/${f#./}" && echo "  installed /${f#./}"
      fi
    done < <(find . -type f -print0)
    cd - >/dev/null
  fi

  # docker without sudo (takes effect at next login, or `newgrp docker`)
  if getent group docker >/dev/null && ! id -nG "$USER" | grep -qw docker; then
    say "Adding $USER to the docker group"
    sudo usermod -aG docker "$USER"
  fi
  if systemctl is-enabled --quiet docker.service 2>/dev/null && ! systemctl is-active --quiet docker.service; then
    sudo systemctl start docker.service && echo "  started docker.service"
  fi

  if [[ $(timedatectl show -p Timezone --value) != "$TIMEZONE" ]]; then
    say "Setting timezone to $TIMEZONE"
    sudo timedatectl set-timezone "$TIMEZONE"
  fi
  if [[ $(timedatectl show -p NTP --value) != yes ]]; then
    sudo timedatectl set-ntp true
  fi

  if [[ -x $SHELL_BIN && $(getent passwd "$USER" | cut -d: -f7) != "$SHELL_BIN" ]]; then
    say "Changing login shell to $SHELL_BIN"
    sudo chsh -s "$SHELL_BIN" "$USER"
  fi
fi

# 3b. ssh: private ~/.ssh, ssh-agent as a user service (no sudo) --------------
chmod 700 "$HOME/.ssh" 2>/dev/null || true
if ! systemctl --user is-enabled --quiet ssh-agent.socket 2>/dev/null; then
  systemctl --user enable --now ssh-agent.socket && echo "  enabled ssh-agent.socket (user)"
fi

# 3c. mkcert local CA, so ddev's https://*.ddev.site works in Firefox ----------
if command -v mkcert >/dev/null && [[ ! -f "$(mkcert -CAROOT)/rootCA.pem" ]]; then
  say "Installing mkcert local CA (for ddev HTTPS)"
  mkcert -install
fi

# 4. Claude Code --------------------------------------------------------------
if (( DO_CLAUDE )) && ! command -v claude >/dev/null && [[ ! -x "$HOME/.local/bin/claude" ]]; then
  say "Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
fi

# 5. desktop prefs (dark mode for GTK4/portal apps, default browser) -----------
if command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
fi
if [[ -n "${DISPLAY:-}" ]] && command -v firefox >/dev/null; then
  xdg-settings set default-web-browser firefox.desktop 2>/dev/null || true
fi
if command -v xdg-mime >/dev/null && [[ -f /usr/share/applications/$EDITOR_DESKTOP ]]; then
  types=$(not_editor)
  # shellcheck disable=SC2086
  [[ -z $types ]] || xdg-mime default "$EDITOR_DESKTOP" $types
fi
if command -v xdg-mime >/dev/null && [[ -f /usr/share/applications/folio.desktop ]] \
   && [[ $(xdg-mime query default inode/directory) != folio.desktop ]]; then
  xdg-mime default folio.desktop inode/directory
fi

# 6. apply now if we're inside X ---------------------------------------------
if [[ -n "${DISPLAY:-}" ]]; then
  say "Reloading X resources and i3"
  xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
  i3-msg restart >/dev/null 2>&1 || true
fi

summary || true
say "Done. Log out and back in (or reboot) for the new shell and /etc files."

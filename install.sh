#!/usr/bin/env bash
# Rebuild my Arch + i3 setup on a fresh laptop.
#
#   git clone <this repo> ~/dotfiles && ~/dotfiles/install.sh
#
# Safe to re-run: packages use --needed, and existing files are backed up
# before being replaced with symlinks into this repo.
#
# Flags:
#   --no-packages   skip pacman install
#   --no-services   skip enabling systemd units and copying system/ into /etc
#   --no-claude     skip installing Claude Code
#   --links-only    same as all three of the above
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DO_PKGS=1 DO_SVCS=1 DO_CLAUDE=1
for a in "$@"; do
  case "$a" in
    --no-packages) DO_PKGS=0 ;;
    --no-services) DO_SVCS=0 ;;
    --no-claude)   DO_CLAUDE=0 ;;
    --links-only)  DO_PKGS=0 DO_SVCS=0 DO_CLAUDE=0 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "unknown flag: $a" >&2; exit 1 ;;
  esac
done

say() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
list() { grep -vE '^\s*(#|$)' "$1"; }

# 1. packages -----------------------------------------------------------------
if (( DO_PKGS )); then
  say "Installing packages from packages/pacman.txt"
  # shellcheck disable=SC2046
  sudo pacman -Syu --needed --noconfirm $(list "$DOT/packages/pacman.txt")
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

# 3. services -----------------------------------------------------------------
if (( DO_SVCS )); then
  say "Enabling services from packages/services.txt"
  while read -r unit; do
    sudo systemctl enable "$unit" && echo "  enabled $unit"
  done < <(list "$DOT/packages/services.txt")
  # firewall: block incoming, allow outgoing
  if command -v ufw >/dev/null; then
    sudo ufw default deny incoming >/dev/null
    sudo ufw default allow outgoing >/dev/null
    sudo ufw --force enable >/dev/null && echo "  ufw on"
  fi
fi

# 3b. system config files (system/etc/... -> /etc/...) -------------------------
if (( DO_SVCS )) && [[ -d "$DOT/system" ]]; then
  say "Copying system config files into /etc"
  cd "$DOT/system"
  while IFS= read -r -d '' f; do
    sudo install -Dm644 "$f" "/${f#./}" && echo "  installed /${f#./}"
  done < <(find . -type f -print0)
  cd - >/dev/null
fi

# 4. Claude Code --------------------------------------------------------------
if (( DO_CLAUDE )) && ! command -v claude >/dev/null && [[ ! -x "$HOME/.local/bin/claude" ]]; then
  say "Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
fi

# 5. apply now if we're inside X ---------------------------------------------
if [[ -n "${DISPLAY:-}" ]]; then
  say "Reloading X resources and i3"
  xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
  i3-msg restart >/dev/null 2>&1 || true
fi

say "Done. Log out and back in (or reboot) if anything looks off."

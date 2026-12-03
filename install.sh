#!/usr/bin/env bash
# p6s terminal preset installer
#
# Fresh machine (one line):
#   curl -fsSL https://p6s.in/linux/archbash/install.sh | bash
#
# Options (pass after `bash -s --` when piping, e.g. `| bash -s -- --banner "HELLO"`):
#   --banner "TEXT"   text for the rainbow banner (skips the question)
#   --no-banner       don't show a banner
#
# Or from a clone:
#   ./install.sh [options]
#
# Safe to run again: it updates the repo, re-links configs and never duplicates .bashrc lines.

# Piped into `sh` instead of `bash`? Re-run the installer with bash.
if [ -z "${BASH_VERSION:-}" ]; then
    if command -v bash >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
        exec bash -c "$(curl -fsSL https://raw.githubusercontent.com/P6s-fx/p6s-ArchBash/main/install.sh)" install.sh "$@"
    fi
    echo "This installer needs bash and curl." >&2
    exit 1
fi

set -euo pipefail

REPO_URL="https://github.com/P6s-fx/p6s-ArchBash.git"
REPO_DIR="${P6S_DIR:-$HOME/p6s-ArchBash}"
BANNER_FILE="$HOME/.config/p6s/banner"
DEFAULT_BANNER="ZERO TO ONE"
STAMP="$(date +%Y%m%d-%H%M%S)"

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*"; }

BANNER="${P6S_BANNER-}"
BANNER_SET=""; [[ -n "${P6S_BANNER+x}" ]] && BANNER_SET=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        --banner)    BANNER="${2-}"; BANNER_SET=1; shift 2 || shift ;;
        --banner=*)  BANNER="${1#*=}"; BANNER_SET=1; shift ;;
        --no-banner) BANNER=""; BANNER_SET=1; shift ;;
        -h|--help)   sed -n '2,15p' "${BASH_SOURCE[0]:-/dev/null}" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)           warn "Unknown option: $1"; shift ;;
    esac
done

if [[ $EUID -eq 0 ]]; then SUDO=""; else SUDO="sudo"; fi

# ---------------------------------------------------------------- banner text
# Ask now, before the long install, so it can be left to run.
# Reads from the terminal even when the script itself arrives through a pipe.
if [[ -z "$BANNER_SET" ]]; then
    current="$DEFAULT_BANNER"
    [[ -f "$BANNER_FILE" ]] && current="$(cat "$BANNER_FILE")"
    if { exec 3</dev/tty; } 2>/dev/null; then
        printf '\033[1;36m==>\033[0m Banner text to show under the ASCII art\n'
        printf '    (Enter = "%s", type "none" for no banner): ' "${current:-none}"
        IFS= read -r answer <&3 || answer=""
        exec 3<&-
        case "$answer" in
            "")   BANNER="$current" ;;
            none) BANNER="" ;;
            *)    BANNER="$answer" ;;
        esac
    else
        BANNER="$current"
    fi
fi

# ---------------------------------------------------------------- packages
install_pkgs() {
    # Install each package on its own so one missing package doesn't stop the rest
    local pkg
    if command -v pacman >/dev/null; then
        $SUDO pacman -Sy --noconfirm --needed git curl >/dev/null
        for pkg in neofetch starship toilet lolcat; do
            $SUDO pacman -S --noconfirm --needed "$pkg" >/dev/null 2>&1 || warn "pacman: $pkg not available"
        done
    elif command -v apt-get >/dev/null; then
        $SUDO apt-get update -qq
        $SUDO apt-get install -y -qq git curl >/dev/null
        for pkg in neofetch toilet lolcat; do
            $SUDO apt-get install -y -qq "$pkg" >/dev/null 2>&1 || warn "apt: $pkg not available"
        done
    elif command -v dnf >/dev/null; then
        $SUDO dnf install -y -q git curl
        for pkg in neofetch toilet lolcat; do
            $SUDO dnf install -y -q "$pkg" >/dev/null 2>&1 || warn "dnf: $pkg not available"
        done
    else
        warn "Unknown package manager: install git, curl, neofetch, toilet, lolcat yourself"
    fi
}

say "Installing packages..."
install_pkgs

# neofetch is dropped from some distros: fall back to the upstream script
if ! command -v neofetch >/dev/null; then
    say "Installing neofetch from upstream..."
    $SUDO curl -fsSL -o /usr/local/bin/neofetch \
        https://raw.githubusercontent.com/dylanaraps/neofetch/master/neofetch
    $SUDO chmod +x /usr/local/bin/neofetch
fi

if ! command -v starship >/dev/null; then
    say "Installing starship..."
    curl -fsSL https://starship.rs/install.sh | $SUDO sh -s -- -y >/dev/null
fi

# ---------------------------------------------------------------- repo
# Use the folder this script lives in if it's a clone, otherwise clone/update ~/p6s-ArchBash
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/p6s.bash" ]]; then
    REPO_DIR="$SCRIPT_DIR"
elif [[ -d "$REPO_DIR/.git" ]]; then
    say "Updating $REPO_DIR..."
    git -C "$REPO_DIR" pull --ff-only -q || warn "Could not update repo, using existing copy"
else
    if [[ -e "$REPO_DIR" ]]; then
        mv "$REPO_DIR" "$REPO_DIR.bak-$STAMP"
        warn "$REPO_DIR was not a git clone, moved to $REPO_DIR.bak-$STAMP"
    fi
    say "Cloning into $REPO_DIR..."
    git clone -q "$REPO_URL" "$REPO_DIR"
fi

# ---------------------------------------------------------------- configs
link() {  # link <source> <target>, backing up a real file/dir that's in the way
    local src="$1" dst="$2"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mv "$dst" "$dst.bak-$STAMP"
        warn "Backed up existing $dst -> $dst.bak-$STAMP"
    fi
    ln -sfn "$src" "$dst"
}

say "Linking configs..."
mkdir -p "$HOME/.config"
link "$REPO_DIR/.config/starship.toml" "$HOME/.config/starship.toml"
link "$REPO_DIR/.config/neofetch"      "$HOME/.config/neofetch"

mkdir -p "$(dirname "$BANNER_FILE")"
printf '%s\n' "$BANNER" > "$BANNER_FILE"
if [[ -n "$BANNER" ]]; then say "Banner: $BANNER"; else say "Banner: off"; fi

# ---------------------------------------------------------------- .bashrc
BASHRC="$HOME/.bashrc"
MARK_START="# >>> p6s preset >>>"
touch "$BASHRC"

if ! grep -qF "$MARK_START" "$BASHRC"; then
    cp "$BASHRC" "$BASHRC.bak-$STAMP"
    # Remove the lines from the old manual setup so nothing runs twice
    sed -i \
        -e '/^# p6s preset$/d' \
        -e '/^neofetch$/d' \
        -e '/^eval "\$(starship init bash)"$/d' \
        -e '/^toilet "ZERO TO ONE" | lolcat$/d' \
        "$BASHRC"
    cat >> "$BASHRC" <<EOF

$MARK_START
[ -f "$REPO_DIR/p6s.bash" ] && . "$REPO_DIR/p6s.bash"
# <<< p6s preset <<<
EOF
    say "Added p6s preset to $BASHRC (backup: $BASHRC.bak-$STAMP)"
else
    say "$BASHRC already loads the preset"
fi

say "Done! Open a new terminal or run: source ~/.bashrc"
say "Prompt icons need a Nerd Font in your terminal app (e.g. JetBrainsMono Nerd Font)."

#!/usr/bin/env bash
# p6s terminal preset installer for Linux (Arch, Ubuntu/Debian, WSL, Fedora) and macOS
#
# Fresh machine (one line):
#   curl -fsSL https://p6s.in/linux/archbash/install.sh | bash
#   curl -fsSL https://p6s.in/macos/archbash/install.sh | bash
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
OS="$(uname -s)"
if [[ "$OS" == Darwin ]]; then DEFAULT_BANNER="P6S"; else DEFAULT_BANNER="ZERO TO ONE"; fi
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
load_brew() {
    local b
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [[ -x "$b" ]] && eval "$("$b" shellenv)" && return 0
    done
    return 1
}

install_pkgs() {
    # Install each package on its own so one missing package doesn't stop the rest
    local pkg
    if [[ "$OS" == Darwin ]]; then
        if ! command -v brew >/dev/null && ! load_brew; then
            say "Installing Homebrew (it will ask for your Mac password)..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty
            load_brew || { warn "Homebrew install failed"; return; }
        fi
        for pkg in git fastfetch starship toilet lolcat; do
            brew list --formula "$pkg" >/dev/null 2>&1 || brew install -q "$pkg" || warn "brew: could not install $pkg"
        done
        brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1 ||
            brew install -q --cask font-jetbrains-mono-nerd-font || warn "brew: could not install the Nerd Font"
    elif command -v pacman >/dev/null; then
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

# neofetch is dropped from some distros: fall back to the upstream script (macOS uses fastfetch)
if [[ "$OS" != Darwin ]] && ! command -v neofetch >/dev/null; then
    say "Installing neofetch from upstream..."
    $SUDO curl -fsSL -o /usr/local/bin/neofetch \
        https://raw.githubusercontent.com/dylanaraps/neofetch/master/neofetch
    $SUDO chmod +x /usr/local/bin/neofetch
fi

if [[ "$OS" != Darwin ]] && ! command -v starship >/dev/null; then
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
[[ "$OS" != Darwin ]] && link "$REPO_DIR/.config/neofetch" "$HOME/.config/neofetch"

mkdir -p "$(dirname "$BANNER_FILE")"
printf '%s\n' "$BANNER" > "$BANNER_FILE"
if [[ -n "$BANNER" ]]; then say "Banner: $BANNER"; else say "Banner: off"; fi

# ---------------------------------------------------------------- shell startup file
# zsh (macOS default) -> ~/.zshrc + p6s.zsh
# bash on macOS       -> ~/.bash_profile + p6s.bash (Terminal.app opens login shells)
# bash on Linux       -> ~/.bashrc + p6s.bash
case "${SHELL:-}" in
    */zsh) RC="$HOME/.zshrc"; SNIPPET="p6s.zsh" ;;
    *)     if [[ "$OS" == Darwin ]]; then RC="$HOME/.bash_profile"; else RC="$HOME/.bashrc"; fi
           SNIPPET="p6s.bash" ;;
esac
MARK_START="# >>> p6s preset >>>"
touch "$RC"

if ! grep -qF "$MARK_START" "$RC"; then
    cp "$RC" "$RC.bak-$STAMP"
    # Remove the lines from the old manual setup so nothing runs twice.
    # (No `sed -i`: it differs between GNU and macOS.)
    sed -e '/^# p6s preset$/d' \
        -e '/^neofetch$/d' \
        -e '/^eval "\$(starship init bash)"$/d' \
        -e '/^toilet "ZERO TO ONE" | lolcat$/d' \
        "$RC.bak-$STAMP" > "$RC"
    cat >> "$RC" <<EOF

$MARK_START
[ -f "$REPO_DIR/$SNIPPET" ] && . "$REPO_DIR/$SNIPPET"
# <<< p6s preset <<<
EOF
    say "Added p6s preset to $RC (backup: $RC.bak-$STAMP)"
else
    say "$RC already loads the preset"
fi

# ---------------------------------------------------------------- macOS Terminal font
if [[ "$OS" == Darwin ]]; then
    if osascript -e 'tell application "Terminal" to set font name of default settings to "JetBrainsMonoNF-Regular"' >/dev/null 2>&1; then
        say "Terminal.app font set to JetBrainsMono Nerd Font"
    else
        warn "Set the font by hand: Terminal > Settings > Profiles > Text > Font > JetBrainsMono Nerd Font"
    fi
fi

say "Done! Open a new terminal window or run: source $RC"
if [[ "$OS" != Darwin ]]; then
    say "Prompt icons need a Nerd Font in your terminal app (e.g. JetBrainsMono Nerd Font)."
fi

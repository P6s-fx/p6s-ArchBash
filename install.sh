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
#   --yes             install missing tools without asking
#
# Or from a clone:
#   ./install.sh [options]
#
# Remove it again:
#   curl -fsSL https://p6s.in/linux/archbash/uninstall.sh | bash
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
YES="${P6S_YES-}"
BANNER_SET=""; [[ -n "${P6S_BANNER+x}" ]] && BANNER_SET=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        --banner)    BANNER="${2-}"; BANNER_SET=1; shift 2 || shift ;;
        --banner=*)  BANNER="${1#*=}"; BANNER_SET=1; shift ;;
        --no-banner) BANNER=""; BANNER_SET=1; shift ;;
        --yes|-y)    YES=1; shift ;;
        -h|--help)   sed -n '2,16p' "${BASH_SOURCE[0]:-/dev/null}" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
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

# Everything this script installs is written to ~/.config/p6s/installed,
# so uninstall.sh --purge removes only what was not there before.
INSTALLED=""
note() { INSTALLED="${INSTALLED}$1"$'\n'; }
pkg_has() {
    case "$1" in
        pacman) pacman -Q "$2" ;;
        apt)    dpkg -s "$2" ;;
        dnf)    rpm -q "$2" ;;
        brew)   brew list --formula "$2" ;;
    esac >/dev/null 2>&1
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
            pkg_has brew "$pkg" && continue
            if brew install -q "$pkg"; then
                if [[ "$pkg" != git ]]; then note "brew $pkg"; fi
            else
                warn "brew: could not install $pkg"
            fi
        done
        if ! brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1; then
            if brew install -q --cask font-jetbrains-mono-nerd-font; then
                note "brew-cask font-jetbrains-mono-nerd-font"
            else
                warn "brew: could not install the Nerd Font"
            fi
        fi
    elif command -v pacman >/dev/null; then
        $SUDO pacman -Sy --noconfirm --needed git curl >/dev/null
        for pkg in neofetch starship toilet lolcat; do
            pkg_has pacman "$pkg" && continue
            if $SUDO pacman -S --noconfirm --needed "$pkg" >/dev/null 2>&1; then note "pacman $pkg"
            else warn "pacman: $pkg not available"; fi
        done
    elif command -v apt-get >/dev/null; then
        $SUDO apt-get update -qq
        $SUDO apt-get install -y -qq git curl >/dev/null
        for pkg in neofetch toilet lolcat; do
            pkg_has apt "$pkg" && continue
            if $SUDO apt-get install -y -qq "$pkg" >/dev/null 2>&1; then note "apt $pkg"
            else warn "apt: $pkg not available"; fi
        done
    elif command -v dnf >/dev/null; then
        $SUDO dnf install -y -q git curl
        for pkg in neofetch toilet lolcat; do
            pkg_has dnf "$pkg" && continue
            if $SUDO dnf install -y -q "$pkg" >/dev/null 2>&1; then note "dnf $pkg"
            else warn "dnf: $pkg not available"; fi
        done
    else
        warn "Unknown package manager: install git, curl, neofetch, toilet, lolcat yourself"
    fi
}

# ---------------------------------------------------------------- what's missing
# Check first, then ask before installing anything.
have() { command -v "$1" >/dev/null 2>&1 || { [[ "$1" == lolcat && -x /usr/games/lolcat ]]; }; }
nerd_font_ok() { command -v brew >/dev/null && brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1; }
find_missing() {
    local list="" t
    if [[ "$OS" == Darwin ]]; then
        command -v brew >/dev/null || load_brew || list="$list, Homebrew"
        for t in git fastfetch starship toilet lolcat; do have "$t" || list="$list, $t"; done
        nerd_font_ok || list="$list, JetBrainsMono Nerd Font"
    else
        for t in git curl neofetch starship toilet lolcat; do have "$t" || list="$list, $t"; done
    fi
    printf '%s' "${list#, }"
}

MISSING="$(find_missing)"
if [[ -z "$MISSING" ]]; then
    say "All needed tools are already installed"
else
    say "Needed and not installed yet: $MISSING"
    if [[ -z "$YES" ]] && { exec 3</dev/tty; } 2>/dev/null; then
        printf '\033[1;36m==>\033[0m Install them now? [Y/n] '
        IFS= read -r answer <&3 || answer=""
        exec 3<&-
        case "$answer" in
            ""|y|Y|yes|YES|Yes) ;;
            *) say "Nothing was installed or changed. Run this again when you're ready."; exit 0 ;;
        esac
    fi
    say "Installing packages..."
    install_pkgs
fi

# neofetch is dropped from some distros: fall back to the upstream script (macOS uses fastfetch)
if [[ "$OS" != Darwin ]] && ! command -v neofetch >/dev/null; then
    say "Installing neofetch from upstream..."
    if $SUDO curl -fsSL -o /usr/local/bin/neofetch \
            https://raw.githubusercontent.com/dylanaraps/neofetch/master/neofetch &&
        $SUDO chmod +x /usr/local/bin/neofetch; then
        note "file /usr/local/bin/neofetch"
    else
        warn "Could not download neofetch"
    fi
fi

# A failed download warns and carries on, so the rest of the setup still finishes
if [[ "$OS" != Darwin ]] && ! command -v starship >/dev/null; then
    say "Installing starship..."
    if curl -fsSL https://starship.rs/install.sh | $SUDO sh -s -- -y >/dev/null; then
        note "file /usr/local/bin/starship"
    else
        warn "Could not install starship"
    fi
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
    git -C "$REPO_DIR" pull --ff-only -q >/dev/null 2>&1 || warn "Could not update repo, using existing copy"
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

RECORD="$HOME/.config/p6s/installed"
{ [[ -f "$RECORD" ]] && cat "$RECORD"; printf '%s' "$INSTALLED"; } | sed '/^$/d' | sort -u > "$RECORD.tmp"
mv "$RECORD.tmp" "$RECORD"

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

STILL_MISSING="$(find_missing)"
if [[ -n "$STILL_MISSING" ]]; then
    warn "Could not install: $STILL_MISSING. The preset still works and skips what is missing."
fi

say "Done! Open a new terminal window or run: source $RC"
say "To remove it later: $REPO_DIR/uninstall.sh"
if [[ "$OS" != Darwin ]]; then
    say "Prompt icons need a Nerd Font in your terminal app (e.g. JetBrainsMono Nerd Font)."
fi

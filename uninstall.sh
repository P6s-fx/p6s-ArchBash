#!/usr/bin/env bash
# p6s terminal preset uninstaller for Linux and macOS
#
#   curl -fsSL https://p6s.in/linux/archbash/uninstall.sh | bash
#   curl -fsSL https://p6s.in/macos/archbash/uninstall.sh | bash
#   ~/p6s-ArchBash/uninstall.sh
#
# Options (pass after `bash -s --` when piping):
#   --purge   also remove the packages the installer added (only those, never ones you had before)
#   --yes     don't ask for confirmation
#
# Removes the preset lines from ~/.bashrc, ~/.zshrc and ~/.bash_profile, the config links,
# ~/.config/p6s and ~/p6s-ArchBash, and puts back configs the installer had backed up.

if [ -z "${BASH_VERSION:-}" ]; then
    if command -v bash >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
        exec bash -c "$(curl -fsSL https://raw.githubusercontent.com/P6s-fx/p6s-ArchBash/main/uninstall.sh)" uninstall.sh "$@"
    fi
    echo "This uninstaller needs bash and curl." >&2
    exit 1
fi

set -euo pipefail

MARK_START="# >>> p6s preset >>>"
MARK_END="# <<< p6s preset <<<"
CONFIG_DIR="$HOME/.config/p6s"
DEFAULT_REPO="$HOME/p6s-ArchBash"
STAMP="$(date +%Y%m%d-%H%M%S)"

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*"; }

PURGE=""; YES=""
for arg in "$@"; do
    case "$arg" in
        --purge) PURGE=1 ;;
        --yes|-y) YES=1 ;;
        -h|--help) sed -n '2,14p' "${BASH_SOURCE[0]:-/dev/null}" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) warn "Unknown option: $arg" ;;
    esac
done

if [[ $EUID -eq 0 ]]; then SUDO=""; else SUDO="sudo"; fi

# ---------------------------------------------------------------- confirm
if [[ -z "$YES" ]]; then
    if { exec 3</dev/tty; } 2>/dev/null; then
        if [[ -n "$PURGE" ]]; then what="the p6s preset and the packages it installed"; else what="the p6s preset"; fi
        printf '\033[1;36m==>\033[0m Remove %s? [y/N] ' "$what"
        IFS= read -r answer <&3 || answer=""
        exec 3<&-
        case "$answer" in y|Y|yes|YES) ;; *) say "Nothing removed."; exit 0 ;; esac
    else
        warn "No terminal to confirm on. Run again with --yes (e.g. | bash -s -- --yes)."
        exit 1
    fi
fi

# ---------------------------------------------------------------- shell startup files
REPO_DIRS=""
for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.bash_profile"; do
    [[ -f "$rc" ]] && grep -qF "$MARK_START" "$rc" || continue
    # Remember which repo the block points at, so we know what to delete
    repo_line="$(sed -n "/^$MARK_START\$/,/^$MARK_END\$/p" "$rc" | grep -o '"[^"]*/p6s\.[a-z]*"' | head -1 || true)"
    if [[ -n "$repo_line" ]]; then
        repo_line="${repo_line//\"/}"
        REPO_DIRS="$REPO_DIRS${repo_line%/*}"$'\n'
    fi
    cp "$rc" "$rc.bak-$STAMP"
    # Drop the block and the blank line the installer put before it (no `sed -i`: GNU vs macOS)
    awk -v s="$MARK_START" -v e="$MARK_END" '
        $0 == s { skip = 1; if (held) held = 0; next }
        skip && $0 == e { skip = 0; next }
        skip { next }
        { if (held) print ""; held = 0 }
        $0 == "" { held = 1; next }
        { print }
        END { if (held) print "" }
    ' "$rc.bak-$STAMP" > "$rc"
    say "Removed preset from $rc (backup: $rc.bak-$STAMP)"
done

# ---------------------------------------------------------------- config links
restore_backup() {  # put back the newest <path>.bak-<stamp> the installer made, if any
    local path="$1" newest
    newest="$(ls -1d "$path".bak-* 2>/dev/null | sort | tail -1 || true)"
    if [[ -n "$newest" && ! -e "$path" ]]; then
        mv "$newest" "$path"
        say "Restored your earlier $path"
    fi
}

points_at_repo() {  # is this symlink one of ours?
    local dest dir
    dest="$(readlink "$1")"
    [[ "$dest" == *p6s-ArchBash* ]] && return 0
    while IFS= read -r dir; do
        [[ -n "$dir" && "$dest" == "$dir"/* ]] && return 0
    done <<< "$REPO_DIRS"
    return 1
}

for target in "$HOME/.config/starship.toml" "$HOME/.config/neofetch"; do
    if [[ -L "$target" ]] && points_at_repo "$target"; then
        rm "$target"
        say "Removed link $target"
        restore_backup "$target"
    fi
done

# ---------------------------------------------------------------- packages
if [[ -n "$PURGE" ]]; then
    if [[ -f "$CONFIG_DIR/installed" ]]; then
        while read -r kind name; do
            [[ -n "${kind:-}" ]] || continue
            case "$kind" in
                pacman)    $SUDO pacman -Rns --noconfirm "$name" >/dev/null 2>&1 ;;
                apt)       $SUDO apt-get remove -y -qq "$name" >/dev/null 2>&1 ;;
                dnf)       $SUDO dnf remove -y -q "$name" >/dev/null 2>&1 ;;
                brew)      brew uninstall -q "$name" >/dev/null 2>&1 ;;
                brew-cask) brew uninstall -q --cask "$name" >/dev/null 2>&1 ;;
                file)      $SUDO rm -f "$name" ;;
                *)         false ;;
            esac && say "Removed $name" || warn "Could not remove $name ($kind)"
        done < "$CONFIG_DIR/installed"
    else
        warn "No record of installed packages (installed by an older version), so none were removed."
    fi
fi

# ---------------------------------------------------------------- p6s files
if [[ -d "$CONFIG_DIR" ]]; then
    rm -rf "$CONFIG_DIR"
    say "Removed $CONFIG_DIR"
fi

# Delete the downloaded copy, but never a clone you keep somewhere else
[[ -d "$DEFAULT_REPO" ]] && REPO_DIRS="$REPO_DIRS$DEFAULT_REPO"$'\n'
printf '%s' "$REPO_DIRS" | sed '/^$/d' | sort -u | while IFS= read -r dir; do
    [[ -d "$dir" ]] || continue
    if [[ "$dir" == "$DEFAULT_REPO" ]]; then
        rm -rf "$dir"
        say "Removed $dir"
    else
        say "Kept $dir (your own clone; delete it yourself if you want)"
    fi
done

say "Done. Open a new terminal to see your normal shell."
if [[ -z "$PURGE" ]]; then
    say "Packages (neofetch/fastfetch, starship, toilet, lolcat) were kept. Remove them too with --purge."
fi

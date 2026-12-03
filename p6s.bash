# p6s terminal preset for bash, sourced from ~/.bashrc (or ~/.bash_profile on macOS) by install.sh
# Works on Arch, Ubuntu/Debian (incl. WSL), Fedora and macOS.

# Only for interactive shells
[[ $- == *i* ]] || return

P6S_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ubuntu/Debian put lolcat in /usr/games
[[ -d /usr/games && ":$PATH:" != *":/usr/games:"* ]] && PATH="$PATH:/usr/games"

# Optional extras, only if present on this machine
[[ -d /opt/flutter/bin ]] && PATH="$PATH:/opt/flutter/bin"

if [[ "$(uname -s)" == Darwin ]]; then
    alias ls='ls -G'
else
    alias ls='ls --color=auto'
fi
alias grep='grep --color=auto'

# System info + custom ASCII art (neofetch on Linux, fastfetch where neofetch is missing)
if command -v neofetch >/dev/null; then
    neofetch
elif command -v fastfetch >/dev/null; then
    fastfetch -c "$P6S_REPO/.config/fastfetch/config.jsonc" \
        --logo "$P6S_REPO/.config/neofetch/P6sAscii.txt" --logo-type file
fi

# Rainbow banner: text lives in ~/.config/p6s/banner (empty file = no banner).
# Change it by re-running install.sh or: echo "NEW TEXT" > ~/.config/p6s/banner
if [[ "$(uname -s)" == Darwin ]]; then p6s_banner="P6S"; else p6s_banner="ZERO TO ONE"; fi
[[ -f "$HOME/.config/p6s/banner" ]] && p6s_banner="$(<"$HOME/.config/p6s/banner")"
if [[ -n "$p6s_banner" ]] && command -v toilet >/dev/null; then
    if command -v lolcat >/dev/null; then
        toilet -- "$p6s_banner" | lolcat
    else
        toilet -- "$p6s_banner"
    fi
fi
unset p6s_banner

# Prompt
command -v starship >/dev/null && eval "$(starship init bash)"

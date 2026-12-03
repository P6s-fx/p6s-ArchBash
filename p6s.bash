# p6s terminal preset — sourced from ~/.bashrc by install.sh
# Works on Arch, Ubuntu/Debian (incl. WSL) and Fedora.

# Only for interactive shells
[[ $- == *i* ]] || return

# Ubuntu/Debian put lolcat in /usr/games
[[ -d /usr/games && ":$PATH:" != *":/usr/games:"* ]] && PATH="$PATH:/usr/games"

# Optional extras, only if present on this machine
[[ -d /opt/flutter/bin ]] && PATH="$PATH:/opt/flutter/bin"

alias ls='ls --color=auto'
alias grep='grep --color=auto'

# System info + custom ASCII art
command -v neofetch >/dev/null && neofetch

# Rainbow banner: text lives in ~/.config/p6s/banner (empty file = no banner).
# Change it by re-running install.sh or: echo "NEW TEXT" > ~/.config/p6s/banner
p6s_banner="ZERO TO ONE"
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

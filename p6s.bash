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

# Rainbow banner
if command -v toilet >/dev/null; then
    if command -v lolcat >/dev/null; then
        toilet "ZERO TO ONE" | lolcat
    else
        toilet "ZERO TO ONE"
    fi
fi

# Prompt
command -v starship >/dev/null && eval "$(starship init bash)"

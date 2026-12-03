# p6s terminal preset for zsh (macOS default shell), sourced from ~/.zshrc by install.sh

# Only for interactive shells
[[ -o interactive ]] || return

P6S_REPO="${${(%):-%x}:A:h}"

if [[ "$(uname -s)" == Darwin ]]; then
    alias ls='ls -G'
else
    alias ls='ls --color=auto'
fi
alias grep='grep --color=auto'

# System info + custom ASCII art
if command -v fastfetch >/dev/null; then
    fastfetch -c "$P6S_REPO/.config/fastfetch/config.jsonc" \
        --logo "$P6S_REPO/.config/neofetch/P6sAscii.txt" --logo-type file
elif command -v neofetch >/dev/null; then
    neofetch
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
command -v starship >/dev/null && eval "$(starship init zsh)"

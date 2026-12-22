# Private or per-Mac settings go in ~/.zshrc.local

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"
# Prompt
PROMPT='%~ %m %(!.❯❯.❯) '
# Tab title
ZSH_THEME_TERM_TAB_TITLE_IDLE='%m: %~'

export EDITOR=nano
export VISUAL="$EDITOR"

# Local tools
export PATH="$HOME/.local/bin:$PATH"

# notify "message" [topic]: send a push through ntfy
notify() {
  local url token
  url=$(security find-generic-password -s ntfy-url -w 2>/dev/null) \
    || { echo "notify: no ntfy-url in the Keychain" >&2; return 1; }
  token=$(security find-generic-password -s ntfy-alerts -w 2>/dev/null) \
    || { echo "notify: no ntfy-alerts in the Keychain" >&2; return 1; }
  printf 'Authorization: Bearer %s\n' "$token" \
    | curl -fsS -o /dev/null -H @- -d "${1:-Done}" "$url/${2:-mac}"
}

# notify-done <command>: run it, then send the result
notify-done() {
  "$@"
  local rc=$?
  if [ "$rc" -eq 0 ]; then notify "Done: $*"; else notify "Failed ($rc): $*"; fi
  return "$rc"
}

# fzf and autosuggestions
(( $+commands[fzf] )) && source <(fzf --zsh)
[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] \
  && source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

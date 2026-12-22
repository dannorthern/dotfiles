# Interactive shells. Same on every Mac; anything for one Mac only (or private) goes in
# ~/.zshrc.local, which is never in git.

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"
# Full path and the Mac's name, so you can tell which Mac a terminal is on (replaces the theme's prompt).
# ❯ normally, ❯❯ as root.
PROMPT='%~ %m %(!.❯❯.❯) '
# The same in the terminal's tab title, so it changes when you SSH into the other Mac.
ZSH_THEME_TERM_TAB_TITLE_IDLE='%m: %~'

export EDITOR=nano
export VISUAL="$EDITOR"

# Tools installed in the home folder (camp, uv, Claude Code).
export PATH="$HOME/.local/bin:$PATH"

# notify "message" [topic]: push a message to your phone through your own ntfy server
# (topic "mac" unless given). The server address and token come from the Keychain items
# ntfy-url and ntfy-alerts, never from git; the token goes to curl on stdin, not the
# command line.
notify() {
  local url token
  url=$(security find-generic-password -s ntfy-url -w 2>/dev/null) \
    || { echo "notify: no ntfy-url in the Keychain" >&2; return 1; }
  token=$(security find-generic-password -s ntfy-alerts -w 2>/dev/null) \
    || { echo "notify: no ntfy-alerts in the Keychain" >&2; return 1; }
  printf 'Authorization: Bearer %s\n' "$token" \
    | curl -fsS -o /dev/null -H @- -d "${1:-Done}" "$url/${2:-mac}"
}

# notify-done <command...>: run the command, then notify whether it worked.
notify-done() {
  "$@"
  local rc=$?
  if [ "$rc" -eq 0 ]; then notify "Done: $*"; else notify "Failed ($rc): $*"; fi
  return "$rc"
}

# Only on Macs that have them (Brewfile.access). fzf: Ctrl-R searches past commands, Ctrl-T
# finds files. Suggestions: the right arrow accepts the grey text.
(( $+commands[fzf] )) && source <(fzf --zsh)
[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] \
  && source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

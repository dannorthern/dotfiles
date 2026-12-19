# Interactive shells. Same on every Mac; anything for one Mac only (or private) goes in
# ~/.zshrc.local, which is never in git.

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"

export EDITOR=nano
export VISUAL="$EDITOR"

# Tools installed in the home folder (camp, uv, Claude Code).
export PATH="$HOME/.local/bin:$PATH"

[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

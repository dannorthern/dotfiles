# Login shells: Homebrew on the PATH, then OrbStack's command-line tools.
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
source ~/.orbstack/shell/init.zsh 2>/dev/null || :

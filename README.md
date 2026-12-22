# dotfiles

The files my Macs are set up from: apps, shell, git and iTerm settings. Only files: the Ansible
playbooks that put them in place are in a separate, private repo.

| File | What |
|---|---|
| `Brewfile` | Apps and tools on every Mac |
| `Brewfile.access` | Extras for the Mac you sit at |
| `Brewfile.headless` | Extras for the always-on dev box |
| `home/` | `.zshrc`, `.zprofile`, `.zshenv`, `.gitconfig`, and a starter `.ssh/config` |
| `iterm/Default.json` | iTerm's profile ("Dotfiles", the default) |
| `templates/git-local` | Git name, email and signing key, filled in per Mac |
| `templates/git-local.access`, `.headless` | Git settings for that Mac only |
| `scripts/verify-downloads.sh` | Checks the security apps' downloads against their makers |

Change these files here, not on the Mac: the next setup run puts them back. Anything for one Mac
only, or private, goes in `~/.zshrc.local`. It's never in git, and `.zshrc` loads it at the end.

Just the apps, without the playbooks (use `Brewfile.headless` on the dev box):

```bash
cat Brewfile Brewfile.access | brew bundle --file=-
```

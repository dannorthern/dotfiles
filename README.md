# dotfiles

Mac apps and settings.

| File | What |
|---|---|
| `Brewfile` | Both Macs |
| `Brewfile.access` | Access Mac |
| `Brewfile.headless` | Headless Mac |
| `home/` | Shell, git and SSH config |
| `iterm/` | iTerm profile |
| `templates/` | Per-Mac git settings |
| `scripts/` | Download checks |

## Install apps

```bash
cat Brewfile Brewfile.access | brew bundle --file=-
```

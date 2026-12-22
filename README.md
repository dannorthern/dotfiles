# dotfiles

macOS apps and settings for two Macs, managed with Ansible: a laptop (access) and an always-on desktop (headless).

| File | What |
|---|---|
| `ansible/` | Mac setup playbook |
| `Brewfile` | Both Macs |
| `Brewfile.access` | Access Mac |
| `Brewfile.headless` | Headless Mac |
| `home/` | Shell, git and SSH config |
| `iterm/` | iTerm profile |
| `macos.yaml` | macOS settings, both Macs |
| `macos.access.yaml` | Access Mac |
| `macos.headless.yaml` | Headless Mac |
| `templates/` | Per-Mac git settings |
| `scripts/` | Download checks |

## Install

1. Sign in to the App Store (for apps that are only available there).

2. Install Homebrew:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   eval "$(/opt/homebrew/bin/brew shellenv)"
   ```

3. Install Ansible:

   ```bash
   brew install ansible
   ```

4. Clone this repo:

   ```bash
   git clone https://github.com/dannorthern/dotfiles.git ~/Developer/dotfiles
   ```

5. Run the playbook:

   ```bash
   cd ~/Developer/dotfiles/ansible
   ansible-playbook mac-setup.yaml
   ```

   For a headless Mac, add `-e mac_role=headless`.

The playbook also sets up `ai-config`, a private repo with personal AI tools and settings. Without
access, it's skipped.

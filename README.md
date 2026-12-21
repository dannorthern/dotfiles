# dotfiles

How my Macs are set up: apps, shell and git settings, plus ai-config and camp. One Ansible
playbook (`setup.yaml`) does it, for every Mac in `inventory.yaml`.

| File | What |
|---|---|
| `Brewfile` | Apps and tools on every Mac |
| `Brewfile.access` | Extras for the Mac you sit at |
| `Brewfile.headless` | Extras for the always-on dev box |
| `inventory.yaml` | The Macs, in the groups `access` and `headless`, with each group's git settings |
| `home/` | `.zshrc`, `.zprofile`, `.zshenv`, `.gitconfig`, and a starter `.ssh/config` |
| `iterm/Default.json` | iTerm's profile ("Dotfiles", the default); its tab bar settings are in `setup.yaml` |
| `templates/git-local` | Git name, email and signing key, filled in per Mac |
| `setup.yaml` | The playbook |
| `inventory.yaml` | The Macs |
| `scripts/verify-downloads.sh` | Checks the security apps' downloads against their makers |

## What it does

In this order, so a failed app never stops the settings:

- Copies `home/` into the home folder. The old file is kept next to it with a date in its
  name (delete those once you've checked). Change these files here, not on the Mac: the next
  run puts these back.
- Writes `~/.config/git/local` (name, email, signing key, and the Mac's own git settings
  from `inventory.yaml`). The first run asks for name, email and key and saves them in
  `~/.config/dotfiles/private.yaml` on the Mac you run it from.
- Places `~/.ssh/config` only if there's none yet, so a filled-in one is never replaced.
- Puts iTerm's profile in place as a dynamic profile, makes it the default, and sets the tab
  bar. Change the profile in `iterm/Default.json`, not in iTerm: iTerm doesn't save edits to
  it back to the file.
- Installs Oh My Zsh, clones ai-config and camp into `~/Developer`, links ai-config into the
  Mac if it isn't yet (needs node), and links the `camp` command.
- Says so if `~/.config/ai-secrets.env` is missing. Make it by hand from ai-config's
  `secrets.env.tpl` (its README has the steps).
- Installs what's missing from `Brewfile` and the Mac's group's `Brewfile.access` or `Brewfile.headless`. An app
  installed by hand is taken over by Homebrew where it can be; an app whose installer needs
  the admin password runs that installer again. Homebrew doesn't update itself during setup,
  and setup doesn't update anything; that's `brew upgrade`. Any app that fails is listed at
  the end, after everything else is done.

Anything for one Mac only, or private, goes in `~/.zshrc.local`. It's never in git, and
`.zshrc` loads it at the end.

## Run it

Before you start, on a Mac that already has apps installed by hand:

- Turn on System Settings → Privacy & Security → App Management for the terminal app you run
  this from, then reopen it. Without it, macOS blocks Homebrew from taking over those apps
  ("Operation not permitted"), even with the admin password. Turn it back off afterwards.
- The headless Mac is set up over SSH, which can't get that permission. On it, delete any app
  from the Brewfiles that was installed by hand (Finder, in Screen Sharing) so Homebrew installs
  it fresh. The apps' settings and data stay.
- Homebrew can't take over App Store apps either: delete an App Store copy (Tailscale, say) first.
- Quit the apps it takes over. Homebrew closes 1Password while replacing it, so SSH needs
  1Password opened and unlocked again afterwards.

1. On each Mac, check the security apps' downloads (it also updates Homebrew):
   `scripts/verify-downloads.sh` here, and
   `ssh headless sh -s 1password tailscale-app < scripts/verify-downloads.sh` for the headless Mac
   (only its own apps). Stop if anything fails.
2. Dry run: `ansible-playbook setup.yaml --check`. It changes nothing, except saving your git
   answers if it asks for them.
3. The real run: `ansible-playbook setup.yaml`. One Mac only: add `--limit access` (or
   `--limit headless`).

It asks for the Mac's admin password, which some apps' installers need. It's kept in a file
only you can read for the length of the install, then deleted. Macs with different passwords:
run them one at a time with `--limit`.

- Never run setup with `ANSIBLE_DEBUG=1`: it prints hashes of the admin password.
- If a run was cut off hard (a crash, a power cut), delete what it may have left on that Mac:
  `rm -f ~/.config/dotfiles/admin-password; rm -rf ~/.ansible/tmp/ansible-tmp-*`
  (for the headless Mac, run it there: `ssh headless '...'`). The next run also deletes the password file.

## A new Mac

1. Install Homebrew (brew.sh), then `brew install ansible gh gnupg`, then `gh auth login`.
2. `gh repo clone dannorthern/dotfiles ~/Developer/dotfiles`.
3. In `inventory.yaml`, put this Mac's computer name under its group, in place of the old
   one: `access` (keep `ansible_connection: local`) or `headless`. Two Macs with a
   local connection would both set up this one.
4. From `~/Developer/dotfiles`: the steps in "Run it", with `--limit access` (or `--limit headless`).
5. By hand: `~/.ssh/config`, `~/.zshrc.local`, the values in `~/.config/ai-secrets.env`, and
   Grok Bot (no Homebrew or App Store version). The App Store apps in `Brewfile.access` need
   the App Store signed in and install with `mas install <id>` in Terminal.

## Good to know

- Raspberry Pi Imager and Hidden Bar: Homebrew won't take over a hand-installed copy that's
  older than its own. Replace them with `brew install --cask --force raspberry-pi-imager hiddenbar`.
- Cursor and Grok Build (Homebrew's name for Cursor's app) share one settings folder. Never
  `brew uninstall --zap` either: it deletes that folder.
- Adobe's apps come through Creative Cloud, which Homebrew installs.

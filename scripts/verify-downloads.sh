#!/bin/sh
# Checks the apps where trust matters most against their makers, not just against Homebrew.
# It updates Homebrew, then downloads them into Homebrew's cache without installing anything.
# The Mac setup playbook doesn't let Homebrew update itself, so it installs these same files. Run it on
# each Mac before setup, naming only that Mac's apps (default: all four):
#   scripts/verify-downloads.sh
#   ssh headless sh -s 1password tailscale-app < scripts/verify-downloads.sh
#
#   1Password, 1Password CLI  Apple-issued Developer ID of AgileBits, team 2BUA8C4S2C
#                             (1Password's verify docs); the app also passes macOS's own check
#   Tailscale                 downloaded from pkgs.tailscale.com, matches the checksum Tailscale
#                             publishes there, notarized installer of Tailscale Inc. (W5364U7YZB)
#   Mullvad VPN               downloaded from cdn.mullvad.net, GPG signature by Mullvad's code
#                             signing key (Mullvad's verify docs), notarized installer of
#                             Mullvad VPN AB (CKG9MXH72F)
set -eu
BREW=/opt/homebrew/bin/brew
AGILEBITS='anchor apple generic and certificate leaf[subject.OU] = "2BUA8C4S2C"'
MULLVAD_KEY=A1198702FC3E0A09A9AE5B75D5A1D4F266DE8DDF  # gitleaks:allow (public key fingerprint)
fail=0
apps=${*:-1password 1password-cli tailscale-app mullvad-vpn}
want() { case " $apps " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ok()  { echo "  ok    $1"; }
bad() { echo "  FAIL  $1"; fail=1; }
cached() {
  "$BREW" fetch --cask --quiet "$1" >/dev/null 2>&1 || { echo "  FAIL  couldn't download $1" >&2; exit 1; }
  "$BREW" --cache --cask "$1"
}
url_of() { "$BREW" info --cask --json=v2 "$1" | /usr/bin/python3 -I -c 'import json,sys; print(json.load(sys.stdin)["casks"][0]["url"])'; }
# A notarized installer signed with an Apple-issued Developer ID of exactly this maker.
installer_by() {
  sig=$(pkgutil --check-signature "$1" 2>/dev/null || true)
  if printf '%s\n' "$sig" | grep -q "Status: signed by a developer certificate issued by Apple for distribution" &&
     printf '%s\n' "$sig" | grep -q "Notarization: trusted by the Apple notary service" &&
     printf '%s\n' "$sig" | grep -qF "1. Developer ID Installer: $2"; then
    ok "notarized installer of $2"
  else
    bad "installer isn't a notarized one of $2"
  fi
}

echo "Updating Homebrew first, so these are the versions setup installs"
"$BREW" update --quiet >/dev/null

if want 1password; then
echo "1Password"
f=$(cached 1password); unzip -q "$f" -d "$work/1p"
app=$(find "$work/1p" -maxdepth 2 -name '*.app' | head -1)
codesign --verify --deep --strict -R="$AGILEBITS" "$app" 2>/dev/null && ok "Apple-issued signature of AgileBits (2BUA8C4S2C)" || bad "not signed by AgileBits through Apple"
spctl --assess --type execute "$app" 2>/dev/null && ok "macOS would open it" || bad "macOS would refuse it"
fi

if want 1password-cli; then
echo "1Password CLI"
f=$(cached 1password-cli); unzip -q "$f" -d "$work/op"
codesign --verify --strict -R="$AGILEBITS" "$work/op/op" 2>/dev/null && ok "Apple-issued signature of AgileBits (2BUA8C4S2C)" || bad "not signed by AgileBits through Apple"
fi

if want tailscale-app; then
echo "Tailscale"
url=$(url_of tailscale-app)
case "$url" in https://pkgs.tailscale.com/stable/*) ok "downloads from pkgs.tailscale.com" ;; *) bad "downloads from $url, not pkgs.tailscale.com" ;; esac
f=$(cached tailscale-app)
published=$(curl -fsSL "https://pkgs.tailscale.com/stable/$(basename "$url").sha256" | tr -d '[:space:]')
actual=$(shasum -a 256 "$f" | cut -d' ' -f1)
[ -n "$published" ] && [ "$published" = "$actual" ] && ok "matches Tailscale's published checksum" || bad "checksum $actual, Tailscale publishes $published"
installer_by "$f" "Tailscale Inc. (W5364U7YZB)"
fi

if want mullvad-vpn; then
echo "Mullvad VPN"
url=$(url_of mullvad-vpn)
case "$url" in https://cdn.mullvad.net/*) ok "downloads from cdn.mullvad.net" ;; *) bad "downloads from $url, not cdn.mullvad.net" ;; esac
f=$(cached mullvad-vpn)
if command -v gpg >/dev/null; then
  export GNUPGHOME="$work/gpg"; mkdir -m 700 "$GNUPGHOME"
  curl -fsSL https://mullvad.net/media/mullvad-code-signing.asc | gpg --quiet --import 2>/dev/null
  curl -fsSL -o "$work/mullvad.asc" "https://cdn.mullvad.net/${url#https://cdn.mullvad.net/}.asc"
  # VALIDSIG's last field is the main key the signing subkey belongs to.
  if gpg --status-fd 1 --verify "$work/mullvad.asc" "$f" 2>/dev/null | awk '$2 == "VALIDSIG" {print $NF}' | grep -qx "$MULLVAD_KEY"; then
    ok "signed with Mullvad's code signing key ($MULLVAD_KEY)"
  else
    bad "not signed with Mullvad's code signing key"
  fi
else
  bad "gpg isn't installed (brew install gnupg), so Mullvad's signature wasn't checked"
fi
installer_by "$f" "Mullvad VPN AB (CKG9MXH72F)"
fi

echo
[ "$fail" = 0 ] && echo "All checks passed." || { echo "Something failed: don't install until you know why."; exit 1; }

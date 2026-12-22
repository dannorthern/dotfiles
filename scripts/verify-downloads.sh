#!/bin/sh
# Checks 1Password, Tailscale, Mullvad and Secretive downloads against their makers' signatures.
#   scripts/verify-downloads.sh [app...]
set -eu
BREW=/opt/homebrew/bin/brew
AGILEBITS='anchor apple generic and certificate leaf[subject.OU] = "2BUA8C4S2C"'
SECRETIVE='anchor apple generic and certificate leaf[subject.OU] = "Z72PRUAWF6"'
MULLVAD_KEY=A1198702FC3E0A09A9AE5B75D5A1D4F266DE8DDF  # gitleaks:allow (public key fingerprint)
fail=0
apps=${*:-1password 1password-cli tailscale-app mullvad-vpn secretive}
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

if want secretive; then
echo "Secretive"
url=$(url_of secretive)
case "$url" in https://github.com/maxgoedjen/secretive/releases/download/*) ok "downloads from its GitHub releases" ;; *) bad "downloads from $url, not its GitHub releases" ;; esac
f=$(cached secretive); unzip -q "$f" -d "$work/secretive"
app="$work/secretive/Secretive.app"
codesign --verify --deep --strict -R="$SECRETIVE" "$app" 2>/dev/null && ok "Apple-issued signature of Max Goedjen (Z72PRUAWF6)" || bad "not signed by Max Goedjen through Apple"
spctl --assess --type execute "$app" 2>/dev/null && ok "macOS would open it" || bad "macOS would refuse it"
gh=/opt/homebrew/bin/gh
if "$gh" auth status >/dev/null 2>&1; then
  "$gh" attestation verify "$f" --repo maxgoedjen/secretive --signer-workflow maxgoedjen/secretive/.github/workflows/release.yml >/dev/null 2>&1 && ok "built by its GitHub release workflow" || bad "no proof it was built by its GitHub release workflow"
else
  bad "gh isn't signed in (gh auth login), so its build proof wasn't checked"
fi
fi

echo
[ "$fail" = 0 ] && echo "All checks passed." || { echo "Something failed: don't install until you know why."; exit 1; }

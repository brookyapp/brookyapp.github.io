#!/bin/bash
# Installs Brooky 0.1.0 into /Applications:
#
#   curl -fsSL https://brookyapp.github.io/install.sh | bash
#
# Brooky updates itself after that. BROOKY_APPDIR=~/Applications installs it
# there instead.
#
# A file that curl downloads is not marked as coming from the internet, so
# macOS does not stop Brooky the first time, as it does after a download in a
# browser. This script is what you trust instead: it checks that the archive
# is the one published with it, and that the app is signed.

set -euo pipefail

VERSION="0.1.0"
ZIP_URL="https://github.com/brookyapp/homebrew-tap/releases/download/v0.1.0/Brooky-0.1.0.zip"
ZIP_SHA256="d099a2e599fd5302e62afd8f802429abc1faa41ba6bc822e0d016f7f6c16e534"
MIN_MACOS="14.0"
BUNDLE_ID="io.github.joeyave.brooky"
APPDIR="${BROOKY_APPDIR:-/Applications}"
APP="$APPDIR/Brooky.app"

fail() { echo "Brooky: $*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || fail "Brooky runs on macOS only."
macos=$(sw_vers -productVersion)
lowest=$(printf '%s\n%s\n' "$MIN_MACOS" "$macos" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)
[ "$lowest" = "$MIN_MACOS" ] || fail "Brooky needs macOS $MIN_MACOS or later; this Mac has $macos."
mkdir -p "$APPDIR"
[ -w "$APPDIR" ] || fail "$APPDIR is not writable by you. Try BROOKY_APPDIR=~/Applications."

work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT

echo "Downloading Brooky $VERSION…"
curl -fL --progress-bar -o "$work/Brooky.zip" "$ZIP_URL"
[ "$(shasum -a 256 "$work/Brooky.zip" | cut -d' ' -f1)" = "$ZIP_SHA256" ] \
    || fail "the download is not the published archive. Nothing was installed."

ditto -x -k "$work/Brooky.zip" "$work"
[ -d "$work/Brooky.app" ] || fail "the archive has no Brooky.app in it. Nothing was installed."
codesign --verify --strict -R="identifier \"$BUNDLE_ID\"" "$work/Brooky.app" 2>/dev/null \
    || fail "Brooky.app is not signed as it should be. Nothing was installed."

if pgrep -xq Brooky; then
    echo "Quitting Brooky…"
    osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
    for _ in $(seq 1 50); do pgrep -xq Brooky || break; sleep 0.2; done
    pgrep -xq Brooky && fail "Brooky is still running. Quit it, then run this again."
fi

rm -rf "${APP:?}"
ditto "$work/Brooky.app" "$APP"
echo "Installed Brooky $VERSION in $APPDIR. Opening it…"
open "$APP"

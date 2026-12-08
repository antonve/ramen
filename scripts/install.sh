#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

S="${RAMEN_SIGNING_DIR:-$HOME/.config/ramen/signing}"

if ! security find-identity -p codesigning | grep -q '"Ramen Dev"'; then
    if [ ! -f "$S/ramen-dev.p12" ] || [ ! -f "$S/ramen-dev.passphrase" ]; then
        echo "Signing identity \"Ramen Dev\" not found in keychain and missing files in $S." >&2
        echo "Copy ramen-dev.p12 and ramen-dev.passphrase from 1Password into $S, or run scripts/make-cert.sh if no identity exists yet." >&2
        exit 1
    fi
    security import "$S/ramen-dev.p12" \
        -k "$HOME/Library/Keychains/login.keychain-db" \
        -f pkcs12 \
        -P "$(cat "$S/ramen-dev.passphrase")" \
        -T /usr/bin/codesign
fi

swift build -c release
BIN_PATH="$(swift build -c release --show-bin-path)"

APP=".build/Ramen.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_PATH/Ramen" "$APP/Contents/MacOS/Ramen"
cp Resources/Info.plist "$APP/Contents/Info.plist"

codesign --force --sign "Ramen Dev" "$APP"
codesign --verify "$APP"

pkill -x Ramen || true
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/Ramen.app"
cp -R "$APP" "$HOME/Applications/Ramen.app"
open "$HOME/Applications/Ramen.app"

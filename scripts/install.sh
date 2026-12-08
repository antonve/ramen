#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

S="${RAMEN_SIGNING_DIR:-$HOME/.config/ramen/signing}"

identities="$(security find-identity -p codesigning)"
if [[ "$identities" != *'"Ramen Dev"'* ]]; then
    if [ ! -f "$S/ramen-dev.p12" ] || [ ! -f "$S/ramen-dev.passphrase" ]; then
        echo "Signing identity \"Ramen Dev\" not found in keychain and missing files in $S." >&2
        echo "Copy ramen-dev.p12 and ramen-dev.passphrase from 1Password into $S, or run scripts/make-cert.sh if no identity exists yet." >&2
        exit 1
    fi
    # shortcut: the passphrase is briefly visible in argv to same-user processes; security import has no stdin option. Runs once per Mac.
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
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_PATH/Ramen" "$APP/Contents/MacOS/Ramen"
cp Resources/Ramen.icns "$APP/Contents/Resources/Ramen.icns"
cp Resources/Info.plist "$APP/Contents/Info.plist"

codesign --force --sign "Ramen Dev" "$APP"
codesign --verify "$APP"

pkill -x Ramen || true
for _ in $(seq 20); do pgrep -x Ramen >/dev/null || break; sleep 0.1; done
if pgrep -x Ramen >/dev/null; then
    echo "Ramen did not exit; not replacing the running app." >&2
    exit 1
fi
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/Ramen.app"
cp -R "$APP" "$HOME/Applications/Ramen.app"
open "$HOME/Applications/Ramen.app"

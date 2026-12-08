#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if [ "$(xcode-select -p 2>/dev/null || true)" = "/Library/Developer/CommandLineTools" ]; then
    C=/Library/Developer/CommandLineTools/Library/Developer
    swift test \
        -Xswiftc -F -Xswiftc "$C/Frameworks" \
        -Xlinker -rpath -Xlinker "$C/Frameworks" \
        -Xlinker -rpath -Xlinker "$C/usr/lib" \
        "$@"
else
    swift test "$@"
fi

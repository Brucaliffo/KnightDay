#!/bin/bash
# Uploads the demo builds (made by tools/esporta_demo.sh) to itch.io with butler, one channel per system.
#
#   tools/carica_itch.sh <itch-user>/<game-page> [version] [windows|mac|linux ...]
#   e.g. tools/carica_itch.sh erbrucaliffo/knightday 0.2            (every build that exists)
#        tools/carica_itch.sh erbrucaliffo/knightday 0.2 windows    (just Windows)
#
# Once only: `butler login` (opens the browser to authorise this computer on your itch account).
# The game page must already exist on itch. The channel names (windows, mac, linux) tell itch which
# system each download is for. butler sends only what changed since the last upload.
set -euo pipefail
cd "$(dirname "$0")/.."

BUTLER="$(command -v butler || echo "$HOME/.local/bin/butler-dir/butler")"
TARGET="${1:?usage: tools/carica_itch.sh <itch-user>/<game-page> [version] [windows|mac|linux ...]}"
VERSION="${2:-$(date +%Y.%m.%d)}"
shift $(( $# >= 2 ? 2 : 1 ))
SYSTEMS=("$@")
[[ ${#SYSTEMS[@]} -gt 0 ]] || SYSTEMS=(windows mac linux)

for s in "${SYSTEMS[@]}"; do
    dir="build/${s}_demo"
    if [[ ! -d "$dir" ]] || [[ -z "$(ls -A "$dir")" ]]; then
        echo "-- $s: no build in $dir (tools/esporta_demo.sh $s), skipped"
        continue
    fi
    echo "== $s"
    "$BUTLER" push "$dir" "$TARGET:$s" --userversion "$VERSION"
done
"$BUTLER" status "$TARGET"

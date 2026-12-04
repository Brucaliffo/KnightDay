#!/bin/bash
# Exports the itch.io demo (scripts/demo.gd; presets "Windows Demo", "Mac Demo", "Linux Demo" in export_presets.cfg).
#
#   tools/esporta_demo.sh                 -> all three: build/windows_demo, build/mac_demo, build/linux_demo
#   tools/esporta_demo.sh windows|mac|linux   -> just that one
#   tools/esporta_demo.sh --pck           -> only build/windows_demo/KnightDay_Demo.pck (no export templates
#                                            needed): try it with
#                                            cd /tmp && godot --main-pack <path>/KnightDay_Demo.pck -- --host --demo
#
# Each build folder is what tools/carica_itch.sh uploads (one itch channel per system).
# Windows and Linux: the program plus KnightDay_Demo.pck beside it. Mac: "KnightDay Demo.app", the pack inside,
# signed ad hoc only (not notarized: the first time, System Settings -> Privacy & Security -> Open Anyway).
#
# The game reads its pictures and sounds as files (scripts/res_file.gd), from worker threads too:
# Godot's imported textures cannot be read back there without stalling. So every picture and sound
# is first marked "Keep File" (its .import says importer="keep"): the export then carries the files
# as they are, and the exported game reads them exactly as the editor does.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 - <<'EOF'
import os
n = 0
for root, _, files in os.walk("assets"):
    for f in files:
        if f.lower().rsplit(".", 1)[-1] in ("png", "jpg", "jpeg", "webp", "ogg", "mp3", "wav"):
            with open(os.path.join(root, f + ".import"), "w") as out:
                out.write('[remap]\n\nimporter="keep"\n')
            n += 1
print(f"{n} files kept as they are")
EOF

if [[ "${1:-}" == "--pck" ]]; then
    mkdir -p build/windows_demo
    godot --headless --path . --export-pack "Windows Demo" build/windows_demo/KnightDay_Demo.pck
    ls -lh build/windows_demo
    exit 0
fi

export_one() {   # $1 = windows | mac | linux
    case "$1" in
        windows) preset="Windows Demo"; out="build/windows_demo/KnightDay_Demo.exe" ;;
        mac)     preset="Mac Demo";     out="build/mac_demo/KnightDay Demo.app" ;;
        linux)   preset="Linux Demo";   out="build/linux_demo/KnightDay_Demo.x86_64" ;;
        *) echo "unknown system: $1 (windows, mac or linux)"; exit 1 ;;
    esac
    dir="$(dirname "$out")"
    rm -rf "${dir:?}"
    mkdir -p "$dir"
    godot --headless --path . --export-release "$preset" "$out" 2>&1 | grep -E "ERROR|error:|DONE" | grep -v custom_samplers || true
    [[ -e "$out" ]] || { echo "export failed: $preset"; exit 1; }
    echo "== $preset"; du -sh "$dir"/*
}

if [[ $# -gt 0 ]]; then
    export_one "$1"
else
    for s in windows mac linux; do export_one "$s"; done
fi

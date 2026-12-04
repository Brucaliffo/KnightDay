#!/bin/sh
# Records a trailer shot at native 1920x1080 with Godot's Movie Maker.
# Usage: tools/riprendi.sh <name> [game options...]
#   tools/riprendi.sh troll --fight troll
#   tools/riprendi.sh mappa --sigilli 2
# The video goes to riprese/<name>.mp4 (H.264 + AAC, plays in QuickTime and
# editors). --host --riprese are always added, and --lingua en (the trailer is in
# English; LINGUA=it tools/riprendi.sh ... for an Italian shot).
# Movie Maker records at the window size, and --resolution is ignored, so a
# temporary override.cfg sets the window to 1920x1080 and is removed at exit.
set -e
GAME="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${1:?usage: tools/riprendi.sh <name> [options]}"
shift
mkdir -p "$GAME/riprese"
trap 'rm -f "$GAME/override.cfg"' EXIT INT TERM
printf '[display]\n\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n' > "$GAME/override.cfg"
godot --path "$GAME" --write-movie "$GAME/riprese/$NAME.avi" --fixed-fps 60 -- --host --riprese --lingua "${LINGUA:-en}" "$@" || true
# Godot can only write AVI (MJPEG), which QuickTime does not open: convert it
# to a high-quality MP4 and drop the AVI once that worked.
echo "conversione in mp4..."
ffmpeg -y -loglevel error -stats -i "$GAME/riprese/$NAME.avi" -c:v libx264 -crf 14 -preset medium \
  -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart "$GAME/riprese/$NAME.mp4"
rm -f "$GAME/riprese/$NAME.avi"
echo "fatto: $GAME/riprese/$NAME.mp4"

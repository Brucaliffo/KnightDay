#!/bin/sh
# Films the tour of the game (scripts/giro.gd: castle, armourer, dice at the tavern, map, backpack,
# a fight) at 1920x1080 with Godot's Movie Maker, the way tools/riprendi.sh films trailer shots.
# Usage: tools/giro.sh <name> [paint] [take]
#   tools/giro.sh giro_dipinto 1    the game as it is (painted)
#   tools/giro.sh giro_prima 0      the look before the painting pass: the characters and the map
#                                   drawn as stored (UI_PAINT=0), and the squares and merchants from
#                                   their originals in art_src/_originali (put back afterwards)
#   tools/giro.sh gameplay 1 2      the long take (GIRO=2): the house screen, the courtyard, two lairs,
#                                   an outpost and the weather, one new game without cuts
# The video goes to riprese/<name>.mp4.
set -e
GAME="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${1:?usage: tools/giro.sh <name> [paint]}"
PAINT="${2:-1}"
TAKE="${3:-1}"
mkdir -p "$GAME/riprese"
SWAP=""
cleanup() {
  rm -f "$GAME/override.cfg"
  if [ -n "$SWAP" ]; then   # the painted squares and merchants back in place
    cp -R "$SWAP/assets/." "$GAME/assets/"
    rm -rf "$SWAP"
  fi
}
trap cleanup EXIT INT TERM
if [ "$PAINT" = "0" ] && [ -d "$GAME/art_src/_originali/assets" ]; then
  SWAP="$(mktemp -d)"
  (cd "$GAME/art_src/_originali" && find assets -type f) | while read -r f; do
    mkdir -p "$SWAP/$(dirname "$f")"
    cp "$GAME/$f" "$SWAP/$f"
    cp "$GAME/art_src/_originali/$f" "$GAME/$f"
  done
fi
printf '[display]\n\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n' > "$GAME/override.cfg"
# The fight is played by the bot and can be lost: the take is filmed again (up to 3 times) until
# the knight wins, so every take ends the same way, with the loot.
for TRY in 1 2 3; do
  GIRO="$TAKE" PROLOGO=0 UI_PAINT="$PAINT" godot --path "$GAME" --write-movie "$GAME/riprese/$NAME.avi" --fixed-fps 60 \
    -- --seed 7 --lingua "${LINGUA:-en}" 2>&1 | tee "$GAME/riprese/$NAME.log" | grep "\[giro\] [a-z]" || true
  grep -q "the knight fell" "$GAME/riprese/$NAME.log" || break
  echo "il cavaliere è caduto: ripresa $((TRY + 1))"
done
echo "conversione in mp4..."
ffmpeg -y -loglevel error -stats -i "$GAME/riprese/$NAME.avi" -c:v libx264 -crf 16 -preset medium \
  -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart "$GAME/riprese/$NAME.mp4"
rm -f "$GAME/riprese/$NAME.avi"
echo "fatto: $GAME/riprese/$NAME.mp4"

#!/bin/bash
# Esporta il prologo in un video MP4 (immagine e audio).
#   tools/esporta_prologo.sh            italiano, 1080p
#   tools/esporta_prologo.sh en         inglese
#   tools/esporta_prologo.sh en 2160    in 4K (3840x2160)
# Godot registra con il Movie Maker: si apre una finestra e la scena viene disegnata fotogramma per
# fotogramma a 60 fps esatti, quindi nel video non ci sono scatti anche se a schermo va lenta.
# Il file finale va in docs/video/ (fuori dai commit).
set -e
cd "$(dirname "$0")/.."
LINGUA=${1:-it}
H=${2:-1080}
W=$((H * 16 / 9))
SCENA=${SCENA:-locanda}   # SCENA=prologo2 for the in-game prologue
[ "$LINGUA" = en ] && SCENA=${SCENA}_en
mkdir -p docs/video
GREZZO="docs/video/prologo_${LINGUA}_grezzo.avi"
FINALE="docs/video/KnightDay_prologo_${LINGUA}_${H}p.mp4"
# The window size is the movie's: --resolution is not honoured, an override.cfg is (deleted at the end).
# It may be larger than the screen (3840x2160 works on this Mac).
printf '[display]\n\nwindow/size/window_width_override=%d\nwindow/size/window_height_override=%d\n' "$W" "$H" > override.cfg
trap 'rm -f override.cfg' EXIT
TEATRO=$SCENA godot --path . --fixed-fps 60 --write-movie "$GREZZO"
ffmpeg -v error -stats -y -i "$GREZZO" -vf "scale=${W}:${H}:flags=lanczos" -c:v libx264 -preset slow -crf 16 \
	-pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart "$FINALE"
rm -f "$GREZZO"
echo "Fatto: $FINALE"

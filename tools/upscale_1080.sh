#!/bin/bash
# Porta una clip Kling a 1920x1080 con Real-ESRGAN in locale (nessun credito).
# Uso:  tools/upscale_1080.sh clip.mp4 [uscita.mp4] [modello]
#   modello: realesr-animevideov3 (predefinito, ~1 s a fotogramma, stabile nei video)
#            realesrgan-x4plus    (più dettaglio pittorico, ~14 s a fotogramma: per le inquadrature principali)
# Uscita predefinita: <cartella della clip>/../clip_1080/<nome>_1080.mp4
# Richiede Real-ESRGAN ncnn in ~/tools/realesrgan (v0.2.5.0, github.com/xinntao/Real-ESRGAN) e ffmpeg.
set -euo pipefail

in="${1:?Uso: tools/upscale_1080.sh clip.mp4 [uscita.mp4] [modello]}"
name="$(basename "${in%.*}")"
out="${2:-$(dirname "$in")/../clip_1080/${name}_1080.mp4}"
model="${3:-realesr-animevideov3}"
R="${REALESRGAN_DIR:-$HOME/tools/realesrgan}"

case "$model" in
  realesr-animevideov3) scale=2 ;;
  realesrgan-x4plus) scale=4 ;;
  *) echo "Modello sconosciuto: $model" >&2; exit 1 ;;
esac

fps="$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$in")"
work="$(mktemp -d)"
trap 'rm -rf "${work:?}"' EXIT
mkdir -p "$work/in" "$work/out" "$(dirname "$out")"

ffmpeg -v error -i "$in" "$work/in/%05d.png"
echo "$name: $(ls "$work/in" | wc -l | tr -d ' ') fotogrammi, modello $model"
"$R/realesrgan-ncnn-vulkan" -i "$work/in" -o "$work/out" -n "$model" -s "$scale" -m "$R/models" >/dev/null 2>&1
ffmpeg -v error -y -framerate "$fps" -i "$work/out/%05d.png" \
  -vf "scale=1920:1080:flags=lanczos,format=yuv420p" \
  -c:v libx264 -preset slow -crf 14 -movflags +faststart "$out"
echo "Scritto $out"

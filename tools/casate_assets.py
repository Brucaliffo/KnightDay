#!/usr/bin/env python3
"""Builds the house-selection art from the masters in art_src/casate/ into assets/casate/<house>/:

  clip.ogv     the Kling clip (1080p, Theora + Vorbis: the only video Godot plays) with Kling's own
               noises (wind, water, steel) and, for Valdieri, whose Kling sound had music in it,
               SFX laid on in time instead (SFX)
  ciclo.ogv    the knight breathing in his last pose, from it back to it (Kling, LOOPS): the game
               loops it after the clip; no sound
  musica.json  (one for all) per house the land music the game plays under the open panel, from
               its fullest stretch on and as loud as the clip's noises want it (the map's music,
               assets/audio/musica/mappa_<land>.ogg): on its own, so it goes on over the loop
  posa.jpg     its last frame (the knight standing, as the panel shows him still), 1920x1080
  stemma.png   the crest cut out of its chroma background (green, or magenta for Valdieri)

The clip and the pose are painted over like the rest of the game (tools/dipingi_sfondi.py: brush
dabs, deeper shadows, calmer lights, canvas), a little stronger than the arenas (PAINT). Every
frame gets the same canvas (one seed per house), so the canvas stays put and only the paint moves,
and the pose matches the clip's last frame.

    python3 -P tools/casate_assets.py            # everything (the clips take ~3 min each)
    python3 -P tools/casate_assets.py --no-video # pictures only (fast)
    python3 -P tools/casate_assets.py --no-paint # as Kling made them
    python3 -P tools/casate_assets.py --audio-only   # only the sound again (the painted video is kept)
    python3 -P tools/casate_assets.py --loop-only    # only the idle loops
"""
import argparse
import os
import subprocess
import sys
import tempfile
import json

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dipingi_sfondi as ds  # noqa: E402

SRC = "art_src/casate"
DST = "assets/casate"
# house -> (clip, last frame, crest, chroma key colour). Roccabruna's last frame is the clip's without the
# lightning bolt (its idle loop starts from it, and a bolt standing still on the horizon looked wrong):
# the clip's own bolt fades away as the loop dissolves in.
HOUSES = {
    "malaspina": ("malaspina/clip_b.mp4", "malaspina/fine_b.png", "stemmi/malaspina.png", (0, 255, 0)),
    "de_ferrai": ("de_ferrai/clip.mp4", "de_ferrai/fine_a.png", "stemmi/de_ferrai.png", (0, 255, 0)),
    "valdieri": ("valdieri/clip.mp4", "valdieri/fine_b4.png", "stemmi/valdieri.png", (255, 0, 255)),
    "roccabruna": ("roccabruna/clip.mp4", "roccabruna/fine_b_senza_fulmine_2.png", "stemmi/roccabruna.png", (0, 255, 0)),
}
# house -> its land (the map music) and how much of Kling's own sound stays under it (0: none).
LAND = {"malaspina": ("palude", 0.55), "de_ferrai": ("rovine", 0.55), "valdieri": ("foresta", 0.0),
        "roccabruna": ("monti", 0.55)}
MUSIC = "assets/audio/musica/mappa_%s.ogg"
# Sounds laid over the music where Kling's own are lost (Valdieri: its sound had music too):
# house -> [(file, start in s, gain[, speed])].
SFX = {"valdieri": [("art_src/casate/suoni/foglie_1.mp3", 1.6, 2.6),      # the stag turns into a whirl of leaves
                    ("art_src/casate/suoni/foglie_2.mp3", 2.6, 2.1),      # the whirl, until the banner is there
                    ("art_src/casate/suoni/sguaina_1.mp3", 2.9, 1.6, 1.5),  # the sword drawn: the blade slides out
                                                                          # from 3.0 s, rings as it leaves (3.85 s)
                    ("art_src/casate/suoni/spada_a_terra_1.mp3", 4.37, 1.6)]}  # its tip set on the ground (4.5 s)
MUSIC_JSON = "assets/casate/musica.json"
# house -> its idle loop from Kling (first and last frame the last pose), played after the clip.
LOOPS = {"malaspina": "malaspina/ciclo.mp4", "de_ferrai": "de_ferrai/ciclo.mp4",
         "valdieri": "valdieri/ciclo.mp4", "roccabruna": "roccabruna/ciclo.mp4"}
LOOP_BLEND = 12                   # frames (half a second) the loop's end dissolves into its start
RATE = 48000
FADE_IN = 0.2                     # s: the music starts at once
TARGET_RMS = -18.0                # dBFS of the mix (the Kling sound was about -19)
CREST_H = 512
W, H = 1920, 1080
# Brush dab radius (px at 2560), share of the painted version, canvas texture: the arenas use 6, 0.65, 0.025.
PAINT = (8, 0.9, 0.045)


def paint(img, house):
    if PAINT is None:
        return img
    ds.KUWAHARA_R, ds.KUWAHARA_MIX, ds.CANVAS = PAINT
    return ds.paint(img, np.random.default_rng(sum(map(ord, house))), True)


def _decode(path, speed=1.0):
    tempo = ["-af", f"atempo={speed}"] if speed != 1.0 else []   # faster, same pitch
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-vn", *tempo, "-ac", "2", "-ar", str(RATE),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def soundtrack(src, house):
    """The clip's sound as a WAV file: Kling's own noises and the SFX, balanced as they were over the
    loudest stretch of the land music. The music itself is not in it: the game plays it on its own
    (MUSIC_JSON), so it goes on while the knight's loop repeats. Returns (path, music info)."""
    land, keep = LAND[house]
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", src],
                               capture_output=True, text=True, check=True).stdout)
    n = int(dur * RATE)
    music = _decode(MUSIC % land)
    # Where the music is fullest: the window of the clip's length with the most energy (first 2 min).
    c = np.concatenate([[0.0], np.cumsum((music[:RATE * 120] ** 2).mean(1), dtype=np.float64)])
    starts = np.arange(0, len(c) - 1 - n, RATE // 10)
    at = int(starts[np.argmax(c[starts + n] - c[starts])])
    mus = music[at:at + n].copy()
    t = np.arange(len(mus)) / RATE
    mus *= np.clip(t / FADE_IN, 0, 1)[:, None]
    fx_mix = np.zeros_like(mus)
    if keep > 0:
        amb = _decode(src)[:len(mus)]
        fx_mix[:len(amb)] += amb * keep
    music_rms = np.sqrt(((mus + fx_mix) ** 2).mean())
    for path, start, gain, *speed in SFX.get(house, []):
        fx = _decode(path, speed[0] if speed else 1.0)
        i = int(start * RATE)
        fx = fx[:max(0, len(fx_mix) - i)]
        # Each sound as loud as the music's level times its gain, at its peak.
        fx_mix[i:i + len(fx)] += fx / max(np.abs(fx).max(), 1e-6) * music_rms * 4.0 * gain
    # The gain that put music and noises together at TARGET_RMS (without clipping): the noises keep
    # it, and the game plays the music that much louder or quieter than its file.
    full = mus + fx_mix
    k = 10 ** (TARGET_RMS / 20) / max(np.sqrt((full ** 2).mean()), 1e-6)
    k /= max(1.0, np.abs(full * k).max() / 0.97)
    out = tempfile.NamedTemporaryFile(suffix=".wav", delete=False).name
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", out],
                   input=(fx_mix * k).astype(np.float32).tobytes(), check=True)
    print(f"  {house}: music of the {land} from {at / RATE:.1f}s ({20 * np.log10(k):+.1f} dB), Kling sound x{keep}")
    return out, {"track": "res://" + MUSIC % land, "from": round(at / RATE, 2), "db": round(float(20 * np.log10(k)), 1)}


def write_music(info):
    """assets/casate/musica.json: per house, the land music the game plays under the panel."""
    data = json.load(open(MUSIC_JSON)) if os.path.exists(MUSIC_JSON) else {}
    data.update(info)
    with open(MUSIC_JSON, "w") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")


def loop(src, dst, house):
    """The knight's idle loop (from his last pose back to it), painted like the clip, no sound. Kling's
    last frame is never quite its first: the last LOOP_BLEND frames dissolve into the first ones,
    which are then left out at the start, so the loop wraps with no jump."""
    fps = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=r_frame_rate",
                          "-of", "csv=p=0", src], capture_output=True, text=True, check=True).stdout.strip()
    n = int(subprocess.run(["ffprobe", "-v", "error", "-count_frames", "-select_streams", "v:0", "-show_entries",
                            "stream=nb_read_frames", "-of", "csv=p=0", src], capture_output=True, text=True,
                           check=True).stdout)
    k = LOOP_BLEND
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-i", src, "-vf", f"scale={W}:{H}:flags=lanczos",
                            "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                            "-r", fps, "-i", "-", "-an", "-c:v", "libtheora", "-q:v", "8", dst], stdin=subprocess.PIPE)
    head = []
    out = 0
    for i in range(n):
        buf = dec.stdout.read(W * H * 3)
        if len(buf) < W * H * 3:
            break
        f = np.asarray(paint(Image.fromarray(np.frombuffer(buf, np.uint8).reshape(H, W, 3)), house))
        if i < k:
            head.append(f)
            continue
        j = i - (n - k)
        if j >= 0:   # the tail: more and more of the head's frame, all of it on the last one
            w = (j + 1) / k
            f = (f.astype(np.float32) * (1 - w) + head[j].astype(np.float32) * w + 0.5).astype(np.uint8)
        enc.stdin.write(f.tobytes())
        out += 1
    enc.stdin.close()
    if enc.wait() != 0 or dec.wait() != 0:
        raise SystemExit(f"ffmpeg failed on {src}")
    print(f"{dst} ({out} frames)")


def audio_only(src, dst, house):
    """Puts a new sound on the clip already made (its painted frames copied as they are)."""
    wav, music = soundtrack(src, house)
    write_music({house: music})
    tmp = dst + ".tmp.ogv"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", dst, "-i", wav, "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-c:a", "libvorbis", "-q:a", "5", tmp], check=True)
    os.replace(tmp, dst)
    os.remove(wav)
    print(dst)


def video(src, dst, house):
    wav, music = soundtrack(src, house)
    write_music({house: music})
    if PAINT is None:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-i", wav, "-map", "0:v", "-map", "1:a",
                        "-vf", f"scale={W}:{H}", "-c:v", "libtheora", "-q:v", "8", "-c:a", "libvorbis", "-q:a", "5",
                        "-shortest", dst], check=True)
        os.remove(wav)
        return
    fps = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=r_frame_rate",
                          "-of", "csv=p=0", src], capture_output=True, text=True, check=True).stdout.strip()
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-i", src, "-vf", f"scale={W}:{H}:flags=lanczos",
                            "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    # The painted frames from the pipe, the sound from the soundtrack.
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                            "-r", fps, "-i", "-", "-i", wav, "-map", "0:v", "-map", "1:a", "-shortest",
                            "-c:v", "libtheora", "-q:v", "8", "-c:a", "libvorbis", "-q:a", "5", dst],
                           stdin=subprocess.PIPE)
    n = 0
    while True:
        buf = dec.stdout.read(W * H * 3)
        if len(buf) < W * H * 3:
            break
        frame = Image.fromarray(np.frombuffer(buf, np.uint8).reshape(H, W, 3))
        enc.stdin.write(np.asarray(paint(frame, house)).tobytes())
        n += 1
    enc.stdin.close()
    if enc.wait() != 0 or dec.wait() != 0:
        raise SystemExit(f"ffmpeg failed on {src}")
    os.remove(wav)
    print(f"{dst} ({n} frames)")


def pose(src, dst, house):
    img = Image.open(src).convert("RGB").resize((W, H), Image.LANCZOS)
    paint(img, house).save(dst, quality=90)


def crest(src, dst, key):
    a = np.asarray(Image.open(src).convert("RGB")).astype(np.float32) / 255.0
    k = np.array(key, np.float32) / 255.0
    # How much of the key colour a pixel holds: green key -> green over the other two channels.
    if key == (0, 255, 0):
        spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
    else:   # magenta: red and blue over green
        spill = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    alpha = np.clip(1.0 - (spill - 0.12) / 0.25, 0, 1)
    # Despill: the fringe loses the key's tint.
    if key == (0, 255, 0):
        a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))
    else:
        a[..., 0] = np.minimum(a[..., 0], a[..., 1] + np.maximum(a[..., 0] - a[..., 2], 0) + 0.02)
        a[..., 2] = np.minimum(a[..., 2], a[..., 1] + np.maximum(a[..., 2] - a[..., 0], 0) + 0.02)
    # The iron rim picks up the key's colour too: nearly grey pixels leaning toward the key go grey.
    chroma = a.max(-1) - a.min(-1)
    if key == (0, 255, 0):
        lean = a[..., 1] >= np.maximum(a[..., 0], a[..., 2]) - 0.01
    else:
        lean = np.minimum(a[..., 0], a[..., 2]) >= a[..., 1] - 0.01
    grey = (np.clip((0.2 - chroma) / 0.08, 0, 1) * lean)[..., None]
    a = a * (1 - grey) + a.mean(-1, keepdims=True) * grey
    del k
    rgba = np.dstack([a, alpha])
    img = Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA")
    img = img.crop(img.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
    w = round(img.width * CREST_H / img.height)
    img.resize((w, CREST_H), Image.LANCZOS).save(dst, optimize=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-video", action="store_true")
    ap.add_argument("--no-paint", action="store_true")
    ap.add_argument("--audio-only", action="store_true")
    ap.add_argument("--loop-only", action="store_true", help="only the idle loops")
    ap.add_argument("houses", nargs="*", help="only these (default: all four)")
    args = ap.parse_args()
    global PAINT
    if args.no_paint:
        PAINT = None
    for house, (clip, last, stemma, key) in HOUSES.items():
        if args.houses and house not in args.houses:
            continue
        out = f"{DST}/{house}"
        if args.audio_only:
            audio_only(f"{SRC}/{clip}", f"{out}/clip.ogv", house)
            continue
        if house in LOOPS and not args.no_video and os.path.exists(f"{SRC}/{LOOPS[house]}"):
            loop(f"{SRC}/{LOOPS[house]}", f"{out}/ciclo.ogv", house)
        if args.loop_only:
            continue
        os.makedirs(out, exist_ok=True)
        pose(f"{SRC}/{last}", f"{out}/posa.jpg", house)
        crest(f"{SRC}/{stemma}", f"{out}/stemma.png", key)
        if not args.no_video:
            video(f"{SRC}/{clip}", f"{out}/clip.ogv", house)
        print(out)


if __name__ == "__main__":
    main()

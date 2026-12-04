#!/usr/bin/env python3
"""Paints over the prologue (scripts/teatro_prologo2.gd) like the rest of the game: its still
pictures, the drinkers cut out over the tavern, and the film of the Observatory.

The same pass as the arenas and the houses (tools/dipingi_sfondi.py: brush dabs, deeper shadows,
calmer lights, canvas), as strong as the houses' clips (casate_assets.PAINT), each picture with a
canvas of its own. The untouched pictures are kept once in art_src/_originali/<their path> and the
pass always starts from there, so it can be run again with other strengths.

    python3 -P tools/dipingi_prologo.py                  # everything
    python3 -P tools/dipingi_prologo.py --stills         # the pictures only
    python3 -P tools/dipingi_prologo.py --film           # the tower film only
    python3 -P tools/dipingi_prologo.py --out DIR        # the pictures to DIR (to compare)
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dipingi_sfondi as ds  # noqa: E402

ORIG = "art_src/_originali/"
STILLS = [
    "assets/prologo/sfondi/esterno_notte.png", "assets/prologo/sfondi/locanda_notte.png",
    "assets/prologo2/bancone.png", "assets/prologo2/viandante.png", "assets/prologo2/oste.png",
    "assets/prologo/racconto/casati.png", "assets/prologo2/duello.png", "assets/prologo/racconto/maledizione.png",
    "assets/prologo2/tana.png", "assets/prologo2/osservatorio.png", "assets/prologo2/presagi.png",
    "assets/prologo2/bancone_vuoto.png", "assets/prologo2/oste_soglia.png", "assets/prologo2/viandante_va.png",
]
CUTOUTS = ["assets/prologo/locanda/bevoni.png"]   # with their transparency
FILM = "assets/filmati/prologo_torre.ogv"
PAINT = (8, 0.9, 0.045)   # brush dab radius (px at 2560), share of the painted version, canvas


def original(path):
    """The untouched picture: saved aside the first time, read from there after."""
    keep = ORIG + path
    if not os.path.exists(keep):
        os.makedirs(os.path.dirname(keep), exist_ok=True)
        shutil.copy2(path, keep)
    return keep


def paint(img, name, outdoor=True):
    ds.KUWAHARA_R, ds.KUWAHARA_MIX, ds.CANVAS = PAINT
    return ds.paint(img, np.random.default_rng(sum(map(ord, name))), outdoor)


def stills(out_dir):
    for path in STILLS + CUTOUTS:
        img = Image.open(original(path))
        name = os.path.basename(path)[:-4]
        if img.mode == "RGBA":   # a cutout: paint the colours, keep its edge
            rgb = Image.new("RGB", img.size, (0, 0, 0))
            rgb.paste(img, mask=img.getchannel("A"))
            done = paint(rgb, name, False).convert("RGBA")
            done.putalpha(img.getchannel("A"))
        else:
            # Indoors (the tavern) the darks are walls, as in the lairs; outside and in the tale, sky.
            done = paint(img, name, not ("bancone" in name or "locanda" in name or name in ("oste", "viandante")))
        dst = os.path.join(out_dir, os.path.basename(path)) if out_dir else path
        done.save(dst, optimize=True)
        print(dst)


def film():
    src = original(FILM)
    fps = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=r_frame_rate",
                          "-of", "csv=p=0", src], capture_output=True, text=True, check=True).stdout.strip()
    w, h = 1280, 720
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    frames = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
    tmp = tempfile.NamedTemporaryFile(suffix=".ogv", delete=False).name
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}",
                            "-r", fps, "-i", "-", "-i", src, "-map", "0:v", "-map", "1:a?", "-c:v", "libtheora",
                            "-q:v", "8", "-c:a", "copy", tmp], stdin=subprocess.PIPE)
    for i, f in enumerate(frames):
        # One canvas for the whole film: a texture that changed every frame would boil.
        enc.stdin.write(np.asarray(paint(Image.fromarray(f), "prologo_torre")).tobytes())
        if i % 24 == 0:
            print(f"  torre {i}/{len(frames)}", flush=True)
    enc.stdin.close()
    if enc.wait() != 0:
        sys.exit("ffmpeg failed")
    shutil.move(tmp, FILM)
    print(FILM)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stills", action="store_true")
    ap.add_argument("--film", action="store_true")
    ap.add_argument("--out", default="")
    a = ap.parse_args()
    both = not a.stills and not a.film
    if a.out:
        os.makedirs(a.out, exist_ok=True)
    if a.stills or both:
        stills(a.out)
    if (a.film or both) and not a.out:
        film()


if __name__ == "__main__":
    main()

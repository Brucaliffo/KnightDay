#!/usr/bin/env python3
"""Paints over the rest of the game's pictures the way tools/dipingi_sfondi.py paints the arenas, so
the whole game looks painted by one hand: the village squares (the painting, its cut-out pieces
and its animated clip), the merchants, and the pictures of the interface (goods, backpack icons,
portraits, dice, panels and frames).

The first time a picture is painted its untouched original is copied to art_src/_originali/<same
path>; from then on it is always painted from that copy, so running this again gives the same result
and nothing is painted twice. To go back: copy the originals over the assets.

    python3 -P tools/dipingi.py                 # everything
    python3 -P tools/dipingi.py villaggi        # the squares (paintings, pieces, clips)
    python3 -P tools/dipingi.py mercanti        # the shops and the dice tables
    python3 -P tools/dipingi.py ui
    python3 -P tools/dipingi.py effetti         # the slime's mud puddles
    python3 -P tools/dipingi.py menu            # the title screen (its 4K clip takes a while)
    python3 -P tools/dipingi.py --no-clips villaggi   # skip the clips (slow: every frame is painted)

The arenas stay with dipingi_sfondi.py (their originals are in art_src/sfondi); the characters and
the map are painted while the game draws them (knight_tint.gdshader, map_view.gdshader).
"""
import argparse
import glob
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dipingi_sfondi as ds  # noqa: E402

ORIG = "art_src/_originali"
SCREEN_W = 1280   # the squares and the merchants are drawn over the whole 1280x720 screen


def original(path):
    """The untouched copy of an asset, made the first time it is painted."""
    o = os.path.join(ORIG, path)
    if not os.path.exists(o):
        os.makedirs(os.path.dirname(o), exist_ok=True)
        shutil.copy2(path, o)
    return o


def paint_piece(img, rng, outdoor, full_width):
    """A cut-out piece of a square (the well, the wall): painted at the square's scale, transparent
    pixels filled with their nearest colour first so the dabs do not drag the edge in, alpha kept.
    No vignette (it belongs to the whole screen), except the edges of a full-width piece."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    idx = ndimage.distance_transform_edt(al < 0.5, return_distances=False, return_indices=True)
    rgb = rgb[idx[0], idx[1]]
    H, W = al.shape
    # dipingi_sfondi.paint sizes its dabs by the picture's width: lay the piece on a canvas as wide
    # as the screen so the dabs match the painting it was cut from.
    canvas = np.zeros((H, max(W, SCREEN_W), 3), np.float32)
    canvas[:, :W] = rgb
    if W < SCREEN_W:
        canvas[:, W:] = rgb[:, -1:]
    keep = ds.VIGNETTE
    ds.VIGNETTE = keep if full_width else 0.0
    try:
        out = np.asarray(ds.paint(Image.fromarray((canvas * 255 + 0.5).astype(np.uint8)), rng, outdoor))
    finally:
        ds.VIGNETTE = keep
    out = out[:, :W].astype(np.float32) / 255.0
    return Image.fromarray((np.dstack([out, al]) * 255 + 0.5).astype(np.uint8), "RGBA")


def paint_file(path, seed, outdoor):
    src = Image.open(original(path))
    rng = np.random.default_rng(seed)
    if "A" in src.getbands() or (src.mode == "P" and "transparency" in src.info):
        out = paint_piece(src, rng, outdoor, src.width >= SCREEN_W)
    else:
        out = ds.paint(src, rng, outdoor)
    out.save(path, optimize=True)
    print(path)


def paint_clip(path, seed, outdoor):
    """A square's animated clip (anima.ogv): every frame painted like the still painting, with the
    same canvas, so where the clip shows through its mask it matches the painting around it."""
    src = original(path)
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                            "stream=width,height,r_frame_rate", "-of", "csv=p=0", src],
                           capture_output=True, text=True, check=True).stdout.strip().split(",")
    W, H = int(probe[0]), int(probe[1])
    fps = probe[2]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    frames = np.frombuffer(raw, np.uint8).reshape(-1, H, W, 3)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                            "-r", fps, "-i", "-", "-c:v", "libtheora", "-q:v", "8", "-an", path],
                           stdin=subprocess.PIPE)
    for f in frames:
        # The same seed for every frame: the canvas stays put, only the paint moves.
        out = ds.paint(Image.fromarray(f), np.random.default_rng(seed), outdoor)
        enc.stdin.write(np.asarray(out).tobytes())
    enc.stdin.close()
    enc.wait()
    print(f"{path} ({len(frames)} frames)")


def villaggi(clips):
    for d in sorted(glob.glob("assets/village/*/")):
        place = os.path.basename(d.rstrip("/"))
        seed = sum(map(ord, place))   # one canvas for the painting, its pieces and its clip
        for p in sorted(glob.glob(d + "*.png")):
            if os.path.basename(p).startswith("anima_"):
                continue   # masks, not pictures
            paint_file(p, seed, True)
        if clips and os.path.exists(d + "anima.ogv"):
            paint_clip(d + "anima.ogv", seed, True)


def paint_icon(img, r, grain_seed):
    """A small picture of the interface (an item, a portrait, a frame): drawn much smaller than the
    screen, so the dab is given in its own pixels (r) for the size it is seen at; the same tone as
    the arenas (highlights compressed, calmer colours, deeper darks), no shading of the scene and no
    vignette (it is not a scene), a little grain. Alpha kept."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    idx = ndimage.distance_transform_edt(al < 0.5, return_distances=False, return_indices=True)
    rgb = rgb[idx[0], idx[1]]
    out = rgb * (1 - ds.KUWAHARA_MIX) + ds.kuwahara(rgb, max(2, int(round(r)))) * ds.KUWAHARA_MIX
    L = ds.lum(out)
    over = np.clip(L - ds.KNEE, 0, None)
    L2 = np.where(L > ds.KNEE, ds.KNEE + over * ds.KNEE_SLOPE, L)
    out *= (L2 / np.maximum(L, 1e-4))[..., None]
    out = ds.saturate(out, ds.SAT, ds.SAT_YELLOW)
    out = np.clip(out, 0, 1) ** ds.GAMMA
    out *= (1.0 + ds.GRAIN * np.random.default_rng(grain_seed).standard_normal(al.shape).astype(np.float32))[..., None]
    return Image.fromarray((np.dstack([np.clip(out, 0, 1), al]) * 255 + 0.5).astype(np.uint8), "RGBA")


# Interface pictures and their dab, in their own pixels: about 2.5 screen pixels at 1080 lines for
# the size each is drawn at (a shop item is ~130 px tall on screen from 256 stored, a portrait ~70
# from 160...). The logo only lightly (dab 2 of 900 px, drawn ~480 wide: under a screen pixel), so
# its letters stay sharp; the control charts are left crisp.
UI = [
    ("assets/ui/negozio/*.png", 4),     # the goods on the counter and in the backpack
    ("assets/ui/icona_*.png", 6),       # gold, potion, chest, bag, Seals
    ("assets/ui/ritratti/*.png", 3),    # the fighters' heads on the life plates
    ("assets/ui/dadi/[0-9].png", 2),    # the dice faces: small, they must stay readable
    ("assets/ui/pannello.png", 6), ("assets/ui/pulsante.png", 6), ("assets/ui/cornice_minimappa.png", 5),
    ("assets/ui/fumetto.png", 5), ("assets/ui/barra_vita.png", 4), ("assets/ui/assi_sbarrate.png", 3),
    ("assets/ui/menu/cornice.png", 3), ("assets/ui/menu/logo.png", 2),
    ("assets/ui/casella.png", 3), ("assets/ui/targa.png", 4), ("assets/ui/cartiglio.png", 5),   # slots, bag plaque, countdown
]


def ui():
    for pattern, r in UI:
        for p in sorted(glob.glob(pattern)):
            src = Image.open(original(p))
            paint_icon(src, r, sum(map(ord, p))).save(p, optimize=True)
            print(p)


def menu(clips):
    """The title screen: its 4K painting and living clip (one canvas for both, like a square) and
    its buttons. The logo stays crisp."""
    seed = sum(map(ord, "menu"))
    paint_file("assets/ui/menu/sfondo.png", seed, True)
    if clips:
        paint_clip("assets/ui/menu/anima.ogv", seed, True)
    for p in sorted(glob.glob("assets/ui/menu/pulsante_*.png")):
        paint_icon(Image.open(original(p)), 3, sum(map(ord, p))).save(p, optimize=True)
        print(p)


def mercanti():
    for p in sorted(glob.glob("assets/merchants/*.png")):
        paint_file(p, sum(map(ord, os.path.basename(p))), False)   # indoors: deeper shadows
    # The dice tables fill the screen like a merchant's shop: painted as a scene, not as an icon
    # (they came out as photographs, the hands and gauntlets far too real next to everything else).
    for p in sorted(glob.glob("assets/ui/dadi/tavolo*.png")):
        paint_file(p, sum(map(ord, os.path.basename(p))), False)


def effetti():
    """The slime's mud puddles on the arena floor (tools/art_manifest.json "chiazze_melma"): painted at
    the arena's scale, as the floor they lie on."""
    for p in sorted(glob.glob("assets/characters/monsters/melmoide/chiazze/*.png")):
        paint_file(p, sum(map(ord, p)), False)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("groups", nargs="*", default=["villaggi", "mercanti", "ui", "menu"])
    ap.add_argument("--no-clips", action="store_true")
    a = ap.parse_args()
    for g in a.groups:
        if g == "villaggi":
            villaggi(not a.no_clips)
        elif g == "mercanti":
            mercanti()
        elif g == "ui":
            ui()
        elif g == "menu":
            menu(not a.no_clips)
        elif g == "effetti":
            effetti()
        else:
            sys.exit(f"unknown group: {g}")


if __name__ == "__main__":
    main()

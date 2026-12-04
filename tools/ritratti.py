#!/usr/bin/env python3
"""Cut the round portraits shown in the medallion of the health plates (scripts/hud.gd) out of the
fighters' own sprites: the head from the first frame of their guard, in a soft circle.

Usage (from the project folder):
  python3 -P tools/ritratti.py                 write assets/ui/ritratti/<id>.png
  python3 -P tools/ritratti.py --sheet out.png  also a contact sheet, to check the crops

HEADS: the head's centre and the side of the square, in pixels of guardia/000.png. All sprites face
right; the game mirrors the portraits of the right-hand plates.
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/ui/ritratti"
SIZE = 160
KNIGHT = "assets/characters/knight_spada/guardia/000.png"
HEADS = {
    "cavaliere": (84, 56, 88),
    "mantide": (400, 46, 92),
    "annegato": (276, 96, 112),
    "melmoide": (222, 112, 170),
    "scheletro": (192, 80, 74),
    "spettro": (126, 52, 92),
    "cavaliere_caduto": (130, 84, 90),
    "spinoso": (176, 86, 106),
    "lupo_mannaro": (128, 68, 94),
    "cornuto": (212, 124, 140),
    "orco": (140, 50, 92),
    "troll": (282, 104, 112),
    "guardiano": (200, 66, 112),
    "testimone": (118, 112, 100),
    "drago": (590, 148, 240),
}


def source(fid: str) -> str:
    return KNIGHT if fid == "cavaliere" else f"assets/characters/monsters/{fid}/guardia/000.png"


def portrait(fid: str) -> Image.Image:
    cx, cy, side = HEADS[fid]
    im = Image.open(source(fid)).convert("RGBA")
    pad = Image.new("RGBA", (im.width + 2 * side, im.height + 2 * side))   # a crop may run past the edge
    pad.paste(im, (side, side))
    half = side // 2
    cut = pad.crop((cx + side - half, cy + side - half, cx + side + half, cy + side + half))
    cut = cut.resize((SIZE, SIZE), Image.LANCZOS)
    # A soft round mask: the medallion's disc shows around the head.
    mask = Image.new("L", (SIZE * 4, SIZE * 4))
    ImageDraw.Draw(mask).ellipse((6, 6, SIZE * 4 - 6, SIZE * 4 - 6), fill=255)
    mask = mask.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2))
    a = np.minimum(np.asarray(cut)[..., 3], np.asarray(mask))
    cut.putalpha(Image.fromarray(a.astype(np.uint8)))
    return cut


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet", default="")
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGB", (len(HEADS) * (SIZE + 10), SIZE + 10), (90, 23, 18))
    for i, fid in enumerate(HEADS):
        p = portrait(fid)
        p.save(f"{OUT}/{fid}.png")
        sheet.paste(p, (i * (SIZE + 10) + 5, 5), p)
    if a.sheet:
        sheet.save(a.sheet)
    print(f"{len(HEADS)} ritratti in {OUT}/")


if __name__ == "__main__":
    main()

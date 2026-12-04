#!/usr/bin/env python3
"""The slime's thrown mud (scripts/arena_mud.gd): lumps of its own body's mud, cut out of its start
frame (art_src/mostri/melmoide/inizio_16x9.png) in uneven round shapes, shaded as lumps (lit from
above, darker below and at the rim). Writes assets/characters/monsters/melmoide/grumi/0.png ...

    python3 -P tools/melmoide_grumi.py [--preview sheet.png]
"""
import argparse
import math
import os
import random
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chroma_key import HIGH, LOW  # noqa: E402

SRC = "art_src/mostri/melmoide/inizio_16x9.png"
OUT = "assets/characters/monsters/melmoide/grumi"
# Centres (in the 1280x720 frame) of mud on its arms and legs; some with its weed on.
SPOTS = [(305, 470), (330, 515), (800, 500), (455, 560), (620, 580), (760, 470), (290, 560), (590, 610)]
HALF = 30        # cut 60x60 frame pixels round each
SIZE = 64        # stored this big


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview")
    a = ap.parse_args()
    rgb = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
    excess = rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2])
    body = 1.0 - np.clip((excess - LOW) / (HIGH - LOW), 0.0, 1.0)
    rng = random.Random(5)
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".png") or f.endswith(".import"):
            os.remove(os.path.join(OUT, f))
    made = []
    for i, (cx, cy) in enumerate(SPOTS):
        patch = rgb[cy - HALF:cy + HALF, cx - HALF:cx + HALF]
        keep = body[cy - HALF:cy + HALF, cx - HALF:cx + HALF]
        n = HALF * 2
        ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
        dx, dy = (xs - n / 2 + 0.5) / (n / 2), (ys - n / 2 + 0.5) / (n / 2)
        ang = np.arctan2(dy, dx)
        dist = np.hypot(dx, dy)
        edge = 0.82 * np.ones_like(ang)
        for _ in range(3):   # its edge goes in and out
            k, ph, amp = rng.randint(2, 6), rng.random() * math.tau, rng.uniform(0.04, 0.09)
            edge += amp * np.sin(ang * k + ph)
        shape = np.clip((edge - dist) / 0.08, 0.0, 1.0)
        alpha = shape * keep
        # A lump: lit from above left, darker down and at its rim.
        light = 1.12 - 0.35 * np.clip((dx * 0.5 + dy * 0.85 + 0.2), 0.0, 1.5)
        rim = np.clip((edge - dist) / 0.25, 0.0, 1.0)
        shade = light * (0.55 + 0.45 * rim)
        col = np.clip(patch * shade[..., None], 0, 255)
        col[..., 1] = np.minimum(col[..., 1], col[..., 0])   # no green spill
        rgba = np.dstack([col, alpha * 255.0]).round().astype(np.uint8)
        im = Image.fromarray(rgba).resize((SIZE, SIZE), Image.LANCZOS)
        if np.asarray(im)[..., 3].mean() < 60:
            continue   # mostly green there
        im.save(os.path.join(OUT, "%d.png" % len(made)))
        made.append(im)
    print(len(made), "lumps")
    if a.preview:
        sheet = Image.new("RGBA", (SIZE * len(made), SIZE), (110, 100, 90, 255))
        for i, im in enumerate(made):
            sheet.alpha_composite(im, (SIZE * i, 0))
        sheet.resize((sheet.width * 2, sheet.height * 2)).save(a.preview)


if __name__ == "__main__":
    main()

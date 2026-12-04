"""Blood sprays keyed off a green screen keep olive and yellow specks (the green mixed into thin
red drops). They turn dark red again; frames are rewritten in place.
    python3 -P tools/despill_blood.py assets/characters/monsters/<m>/esecuzione_1mano
        [--zone x0,y0,x1,y1,from_frame ...]
A zone (stored pixels) is where only blood can be from that frame on (a fountain above a cut
neck): there the browner olive goes too, which elsewhere could be leather or a wooden shield.
Not for monsters that are green themselves (moss, slime)."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("dirs", nargs="+")
ap.add_argument("--zone", action="append", default=[])
a_ = ap.parse_args()
zones = [[int(v) for v in z.split(",")] for z in a_.zone]

for d in a_.dirs:
    n = 0
    for p in sorted(Path(d).glob("[0-9][0-9][0-9].png")):
        frame = int(p.stem)
        a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32)
        r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
        mx = np.maximum(np.maximum(r, g), b)
        sat = (mx - np.minimum(np.minimum(r, g), b)) / np.maximum(mx, 1)
        # olive and yellow, saturated: a tan or sandy cloth (sat ~0.3) is left alone
        mk = (al > 30) & (g > 0.85 * r) & (g - b > 25) & (g > 30) & (sat > 0.45)
        brown = (al > 10) & (g > 0.45 * r) & (g - b > 18) & (sat > 0.4)
        for x0, y0, x1, y1, f0 in zones:
            if frame >= f0:
                z = np.zeros_like(mk)
                z[max(y0, 0):max(y1, 0), max(x0, 0):max(x1, 0)] = True
                mk |= z & brown
        if not mk.any():
            continue
        v = np.maximum(r, g)
        a[..., 0] = np.where(mk, v * 0.85, r)
        a[..., 1] = np.where(mk, v * 0.12, g)
        a[..., 2] = np.where(mk, np.minimum(b, v * 0.1), b)
        Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(p)
        n += int(mk.sum())
    print(d, "specks turned red:", n)

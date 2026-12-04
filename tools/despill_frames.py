#!/usr/bin/env python3
"""Take the green key spill out of a monster's exported frames (blurred, half-transparent parts).

    python3 -P tools/despill_frames.py assets/characters/monsters/<id> [<clip> ...]

Where green beats red (brass and bone turn olive in the blur), green comes down to KEEP x red.
Rewrites the PNGs in place; prints how many pixels each clip lost their green.
"""
import os
import sys

import numpy as np
from PIL import Image

OVER = 0.92     # green above this share of red counts as spill (bone and skin sit lower)
KEEP = 0.85     # spill green is brought down to this share of red
SAT = 0.25      # only coloured pixels (green over blue by this share): pale plume and bone stay


def despill(path: str) -> int:
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    spill = (a[..., 3] > 0) & (g > r * OVER) & (g - b > g * SAT)
    if spill.any():
        a[..., 1] = np.where(spill, np.minimum(g, np.maximum(r * KEEP, b)), g)
        Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(path)
    return int(spill.sum())


def main(root: str, clips: list) -> None:
    for clip in clips or sorted(d for d in os.listdir(root) if os.path.isdir(os.path.join(root, d))):
        folder = os.path.join(root, clip)
        n = sum(despill(os.path.join(folder, f)) for f in sorted(os.listdir(folder)) if f.endswith(".png"))
        print(f"{clip}: {n} px")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2:])

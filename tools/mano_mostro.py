#!/usr/bin/env python3
"""Where the Witness's free bony hand is in each frame of a clip, written into its anim.json as "hand":
[[x, y], ...] in stored-frame pixels, or null where it cannot be told (its rage throws lightning from
there: SpriteKnightView.hand_point, _draw_wrath). Run it again after re-exporting the clip.

The hand is the front tip of the figure at arm height: the furthest-right figure pixel in the band
TOP..BOTTOM of the figure's height under its top (the staff's orb is above it, the robe below).
Frames face right, as stored. A frame whose front tip is not ahead of the body (AHEAD) has no hand.

    tools/mano_mostro.py assets/characters/monsters/testimone/guardia ...
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

TOP, BOTTOM = 0.24, 0.50   # the band of the figure's height, from its top, where the hand is
AHEAD = 0.12               # ...at least this share of the height ahead of the body's middle column


def hand_of(path):
    al = np.asarray(Image.open(path).convert("RGBA"))[..., 3] > 128
    ys, xs = np.nonzero(al)
    top, bottom = int(ys.min()), int(ys.max())
    h = bottom - top
    lo, hi = top + int(h * TOP), top + int(h * BOTTOM)
    band = al[lo:hi]
    cols = np.nonzero(band.any(0))[0]
    if cols.size == 0:
        return None
    x = int(cols.max())
    rows = np.nonzero(band[:, max(x - 6, 0):x + 1].any(1))[0]
    y = lo + int(np.median(rows))
    body = float(np.median(xs[ys > top + h * 0.6]))   # the robe's middle
    if x - body < h * AHEAD:
        return None
    return [x - 4, y]


def main():
    for arg in sys.argv[1:]:
        clip = Path(arg)
        meta_path = clip / "anim.json"
        meta = json.loads(meta_path.read_text())
        meta["hand"] = [hand_of(clip / ("%03d.png" % i)) for i in range(int(meta["frames"]))]
        meta_path.write_text(json.dumps(meta, indent=1))
        n = sum(1 for p in meta["hand"] if p)
        print("%s: hand in %d of %d frames" % (clip.name, n, len(meta["hand"])))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Where a monster's eyes are in each frame of a clip, written into its anim.json as "eyes":
[[x, y], ...] in stored-frame pixels (the stone guardian's gaze leaves them: scripts/arena_gaze.gd,
SpriteKnightView.eyes_point). Run it again after re-exporting the clip.

The eyes are taken on the head's outline, not on their glow (the runes on the fists glow the same
orange): the head is the run of figure columns under its topmost pixel, BELOW px under the top; the
eyes are IN px in from its front (right) edge, at that height. Frames face right, as stored.

    tools/occhi_mostro.py assets/characters/monsters/guardiano/distanza
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BELOW = 50   # the eyes this far under the top of the head (stored px, a 480 px tall figure)
IN = 14      # ...and this far in from the front of the face


def eyes_of(path):
    al = np.asarray(Image.open(path).convert("RGBA"))[..., 3] > 128
    ys, _ = np.nonzero(al)
    top = int(ys.min())
    band = al[top + BELOW - 10:top + BELOW + 10]
    cols = np.nonzero(band.any(0))[0]
    tip = float(np.median(np.nonzero(al[top])[0]))
    runs, start, prev = [], cols[0], cols[0]
    for c in cols[1:]:
        if c > prev + 3:
            runs.append((start, prev))
            start = c
        prev = c
    runs.append((start, prev))
    head = min(runs, key=lambda r: 0 if r[0] - 10 <= tip <= r[1] + 10 else abs((r[0] + r[1]) / 2 - tip))
    return [int(head[1]) - IN, top + BELOW]


def main():
    clip = Path(sys.argv[1])
    meta_path = clip / "anim.json"
    meta = json.loads(meta_path.read_text())
    meta["eyes"] = [eyes_of(clip / ("%03d.png" % i)) for i in range(int(meta["frames"]))]
    meta_path.write_text(json.dumps(meta, indent=1))
    print("%s: eyes in %d frames" % (clip.name, len(meta["eyes"])))


if __name__ == "__main__":
    main()

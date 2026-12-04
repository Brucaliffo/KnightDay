#!/usr/bin/env python3
"""The slime's throw ("distanza", from art_src/mostri/melmoide/distanza.mp4): the mud it sprays
reaches the right edge of the video and spatters the floor. After video_to_sprites.py, fade out
what comes near the canvas' right edge (cut off straight there) and wipe the spatter lying on the
floor away from its feet: the clod it throws is drawn by the game (scripts/arena_mud.gd).

    python3 -P tools/melmoide_distanza_bordi.py
"""
import json
import os

import numpy as np
from PIL import Image

DIR = "assets/characters/monsters/melmoide/distanza"
FADE = 130      # canvas pixels before the right edge where the spray fades out
FLOOR = 50      # spatter lower than this above the feet line...
FEET = (-110, 150)   # ...and outside this span round the anchor (its feet) is wiped


def main():
    meta = json.load(open(os.path.join(DIR, "anim.json")))
    ax, ay = meta["anchor"]
    for i in range(int(meta["frames"])):
        p = os.path.join(DIR, "%03d.png" % i)
        im = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32)
        h, w = im.shape[:2]
        xs = np.arange(w, dtype=np.float32)
        fade = np.clip((w - xs) / FADE, 0.0, 1.0)
        im[..., 3] *= fade[None, :]
        ys = np.arange(h)[:, None]
        floor = (ys > ay - FLOOR) & ((xs[None, :] < ax + FEET[0]) | (xs[None, :] > ax + FEET[1]))
        im[..., 3][floor] = 0.0
        Image.fromarray(im.round().astype(np.uint8)).save(p)
    print("ok", meta["frames"], "frames")


if __name__ == "__main__":
    main()

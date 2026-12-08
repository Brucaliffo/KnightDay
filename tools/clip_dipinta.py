#!/usr/bin/env python3
"""Turns a Kling clip made from a crop of an arena painting into a short scene that plays over that
spot of one of its layers (arena_view.gd, PAINTING "scena"), e.g. the crocodile diving in Palude 3.

Every frame is painted like the arenas (dipingi_sfondi.paint, same seed so the canvas stays put), and
only what the clip changes is kept: frame = painting + (painted frame - painted first frame), shown
only where that change is clear. So the still parts are the painting itself, no seam, no drift of
Kling's colours; the last frames fade back to the painting.

    python3 -P tools/clip_dipinta.py art_src/clips/coccodrillo.mp4 palude/prova_3 mid 560 380 720 405 coccodrillo

writes assets/backgrounds/<painting>/<name>/f_NNN.png (cropped to where anything changes) and
<name>.json {"layer", "x", "y", "fps", "frames"} (x, y: the crop's top-left in canvas pixels).
"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dipingi_sfondi as ds  # noqa: E402

FADE_OUT = 24        # frames over which the scene goes back to the painting
STEP = 2             # keep every STEP-th frame (12 fps from Kling's 24)
LOW, HIGH = 0.035, 0.08   # change (blurred) under LOW is noise, over HIGH fully the clip's


def main():
    clip, painting, layer = sys.argv[1], sys.argv[2], sys.argv[3]
    x0, y0, w, h = (int(v) for v in sys.argv[4:8])
    name = sys.argv[8]
    folder = f"assets/backgrounds/{painting}/"
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", clip, "-vf", f"scale={w}:{h}:flags=lanczos",
                          "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    frames = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
    base = np.asarray(Image.open(folder + "full.png").convert("RGB")).astype(np.float32)[y0:y0 + h, x0:x0 + w] / 255
    keep = ds.VIGNETTE
    ds.VIGNETTE = 0.0

    def painted(f):
        # dabs sized for the 2560-wide painting: lay the crop on a canvas that wide
        c = np.zeros((h, 2560, 3), np.uint8)
        c[:, :w] = f
        c[:, w:] = f[:, -1:]
        out = np.asarray(ds.paint(Image.fromarray(c), np.random.default_rng(7)))[:, :w]
        return out.astype(np.float32) / 255

    p0 = painted(frames[0])
    picked = list(range(0, len(frames), STEP))
    outs = []
    for n, i in enumerate(picked):
        d = painted(frames[i]) - p0
        mag = nd.gaussian_filter(np.abs(d).max(axis=2), 2.5)
        a = np.clip((mag - LOW) / (HIGH - LOW), 0, 1)
        a = nd.gaussian_filter(a, 2.0)
        left = len(picked) - 1 - n
        a *= min(1.0, left / (FADE_OUT / STEP))
        rgb = np.clip(base + d, 0, 1) * (a > 0.004)[..., None]   # clear where unseen: smaller files
        a = a * (a > 0.004)
        outs.append(np.dstack([rgb, a]))
    ds.VIGNETTE = keep
    # crop everything to where anything ever shows
    any_a = np.max([o[..., 3] for o in outs], axis=0) > 0.01
    ys, xs = np.where(any_a)
    bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    out_dir = folder + name + "/"
    os.makedirs(out_dir, exist_ok=True)
    for old in os.listdir(out_dir):
        if old.startswith("f_"):
            os.remove(out_dir + old)
    names = []
    for n, o in enumerate(outs):
        fn = "f_%03d.png" % n
        Image.fromarray((o[by0:by1, bx0:bx1] * 255 + 0.5).astype(np.uint8), "RGBA").save(out_dir + fn, optimize=True)
        names.append(fn)
    with open(folder + name + ".json", "w") as fh:
        json.dump({"layer": layer, "x": int(x0 + bx0), "y": int(y0 + by0), "fps": 24.0 / STEP, "frames": names}, fh, indent=1)
    print(out_dir, len(names), "frames", bx1 - bx0, "x", by1 - by0)


main()

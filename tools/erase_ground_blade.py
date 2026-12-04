"""Erases a blade lying on the ground from a clip's stored frames: what is thin (a few pixels
tall in its column), not red (blood stays), long and near the ground line. The finishers of the
one-handed knight got a sword the generator drew from the start frame.

    python3 -P tools/erase_ground_blade.py <clip folder> [--band PX] [--thick PX] [--min-len PX] [--preview out.png]
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd


def blade_mask(rgba, ground, band, thick, min_len, x_from, grow=90):
    a = rgba[..., 3] > 40
    c = rgba[..., :3].astype(np.float32) / 255
    mx, mn = c.max(2), c.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    red = (c[..., 0] - np.maximum(c[..., 1], c[..., 2]) > 0.18) & (sat > 0.45)
    # vertical run of opaque pixels through each pixel
    h, w = a.shape
    solid = a & ~red   # a blade lying in blood: the pool does not make it thick
    up = np.zeros((h, w), np.int32)
    for y in range(1, h):
        up[y] = np.where(solid[y], up[y - 1] + 1, 0)
    down = np.zeros((h, w), np.int32)
    for y in range(h - 2, -1, -1):
        down[y] = np.where(solid[y], down[y + 1] + 1, 0)
    run = up + down - 1
    near = np.zeros_like(a)
    near[max(0, ground - band):ground + 25] = True   # a blade may lie a little below the feet line
    near[:, :x_from] = False
    thin = solid & (run <= thick) & near
    lab, n = nd.label(thin, structure=np.ones((3, 3)))
    out = np.zeros_like(a)
    for i, sl in enumerate(nd.find_objects(lab), 1):
        # long and flat; thin bits of a body near the ground make short or tall pieces
        if sl[1].stop - sl[1].start >= min_len and sl[0].stop - sl[0].start <= 3 * thick:
            out |= lab == i
    # the core found is the flat middle of the blade: the tip fades and the hilt is taller, so
    # each piece grows sideways along its own row band to what is still low and not red
    grown = np.zeros_like(a)
    lab2, _ = nd.label(out, structure=np.ones((3, 3)))
    for sl in nd.find_objects(lab2):
        y0, y1 = max(0, sl[0].start - 8), min(h, sl[0].stop + 8)
        x0, x1 = max(0, sl[1].start - grow), min(w, sl[1].stop + grow)
        box = np.zeros_like(a)
        box[y0:y1, x0:x1] = True
        grown |= box & a & ~red & (run <= 2 * thick)
    lab3, _ = nd.label(grown | out, structure=np.ones((3, 3)))
    keep = np.unique(lab3[out])
    out = np.isin(lab3, keep[keep > 0])
    body = nd.binary_dilation(solid & (run > 2 * thick), iterations=4)   # knees, boots, corpse
    return nd.binary_dilation(out, iterations=2) & ~red & ~body


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--band", type=int, default=40, help="px above the ground line searched")
    ap.add_argument("--thick", type=int, default=9, help="a blade is at most this many px tall")
    ap.add_argument("--min-len", type=int, default=45)
    ap.add_argument("--x-from", type=int, default=0, help="only right of this x (the monster stays)")
    ap.add_argument("--preview")
    a = ap.parse_args()
    d = Path(a.dir)
    meta = json.loads((d / "anim.json").read_text())
    n = int(meta["frames"])
    ground = int(round(meta["anchor"][1]))
    frames = [np.asarray(Image.open(d / f"{i:03d}.png").convert("RGBA")).copy() for i in range(n)]
    masks = [blade_mask(im, ground, a.band, a.thick, a.min_len, a.x_from) for im in frames]
    # Where the finder misses the blade in a frame (it touches the body, a plume), the blade of
    # the frame before or after still lies there unchanged: carry those pixels over.
    def same(i, j):
        return (np.abs(frames[i][..., :3].astype(np.int16) - frames[j][..., :3].astype(np.int16)).max(2) < 28) \
            & (frames[i][..., 3] > 40)
    for order in (range(1, n), range(n - 2, -1, -1)):
        for i in order:
            j = i - 1 if order.step == 1 else i + 1
            masks[i] = masks[i] | (masks[j] & same(i, j))
    shots = []
    for i in range(n):
        im, m = frames[i], masks[i]
        if a.preview:
            if i in (0, n // 3, 2 * n // 3, n - 1):
                v = im.copy()
                v[m] = (255, 0, 255, 255)
                shots.append(v)
            continue
        if m.any():
            im[..., 3] = np.where(m, 0, im[..., 3])
            Image.fromarray(im, "RGBA").save(d / f"{i:03d}.png")
    if a.preview:
        h = max(s.shape[0] for s in shots)
        sheet = Image.new("RGBA", (sum(s.shape[1] for s in shots), h), (90, 90, 110, 255))
        x = 0
        for s in shots:
            sheet.alpha_composite(Image.fromarray(s, "RGBA"), (x, 0))
            x += s.shape[1]
        sheet.thumbnail((2400, 400))
        sheet.save(a.preview)


if __name__ == "__main__":
    main()

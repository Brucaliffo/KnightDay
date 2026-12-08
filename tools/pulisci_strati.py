#!/usr/bin/env python3
"""Cleans the parallax layers that tools/strati_sfondo.py cut out of an arena painting.

Two faults showed once the layers moved (the camera's drift, the wind of vento_fondo.gdshader):

  1. ghost outlines in far.png: the dark contour round the trees of the middle layer was left in the
     far layer, and the fill behind them mirrored it in, so a layer sliding uncovered a dark line
     beside every trunk. Here the far layer is filled again from a few pixels further out, so no
     contour is left to show or to mirror;
  2. leaves frozen in mid-air: single leaves painted floating in the sky stand still while the
     moving leaves fall round them, and the fill behind them shows as a pale smudge. They are
     taken out of every layer (the falling leaves of arena_air.gd take their place).

It reads full.png, mid.png and floor.png and rewrites far.png, mid.png and floor.png in place
(git keeps the previous ones). No depth model needed: the layers already say what is near.

    python3 -P tools/pulisci_strati.py foresta/3
    python3 -P tools/pulisci_strati.py foresta/3 --preview /tmp/strati.png
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from strati_sfondo import fill, mirror_fill  # noqa: E402  (numpy and scipy only: no torch)

EDGE = 3             # px beyond the soft edge of the nearer layers that belong to their contour
MARGIN = 8           # px round the nearer layers not trusted in the far one (2560 px canvas)
LEAF_MAX = 2600      # px: a floating leaf is smaller than this (bigger islands are branches)
ISLAND_MAX = 3000    # px: a speck of the middle or near layer alone in the sky is a leaf too
KNOWN_MIN = 8000     # px: a piece of the painting smaller than this, shut in what is filled, is filled too
SMOOTH = 0.05       # how even the painting round a floating leaf is (std of the light)
SKY = 0.5            # leaves are looked for above this share of the height only (lower down the
                     # specks are bits of bushes and undergrowth)


def _scaled(px: float, w: int) -> int:
    return max(1, round(px * w / 2560))


def warm_of(rgb: np.ndarray) -> np.ndarray:
    """Leaf colours: red, orange, yellow."""
    mx, mn = rgb.max(2), rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (sat > 0.4) & (mx > 0.25) & (r >= g) & (g >= b * 0.8)


def floating(cands: np.ndarray, rgb: np.ndarray, w: int, most: int) -> np.ndarray:
    """The blobs of `cands` that float: small, with the painting round them smooth and light (sky,
    clouds, far hills) and not leafy. Round a twig of a tree it is busy with other leaves and
    branches, and those stay."""
    warm = warm_of(rgb)
    lum = rgb.mean(2)
    k = _scaled(9, w)
    busy = np.sqrt(np.maximum(nd.uniform_filter(lum * lum, k) - nd.uniform_filter(lum, k) ** 2, 0))
    lab, n = nd.label(cands)
    out = np.zeros_like(cands)
    if n == 0:
        return out
    sizes = nd.sum(cands, lab, np.arange(1, n + 1))
    ring_px = _scaled(10, w)
    limit = most * (w / 2560) ** 2
    for i, box in enumerate(nd.find_objects(lab)):
        if sizes[i] > limit or sizes[i] < 12:
            continue
        y0, y1 = max(box[0].start - ring_px, 0), box[0].stop + ring_px
        x0, x1 = max(box[1].start - ring_px, 0), box[1].stop + ring_px
        me = lab[y0:y1, x0:x1] == i + 1
        ring = nd.binary_dilation(me, iterations=ring_px) & ~me
        if not ring.sum() or warm[y0:y1, x0:x1][ring].mean() >= 0.12:
            continue
        if busy[y0:y1, x0:x1][ring].mean() < SMOOTH and lum[y0:y1, x0:x1][ring].mean() > 0.3:
            out[y0:y1, x0:x1] |= me
    return out


def small_islands(mask: np.ndarray, w: int, most: int = ISLAND_MAX) -> np.ndarray:
    lab, n = nd.label(mask)
    if n == 0:
        return np.zeros_like(mask)
    sizes = nd.sum(mask, lab, np.arange(1, n + 1))
    small = np.flatnonzero(sizes < most * (w / 2560) ** 2) + 1
    return np.isin(lab, small)


def clean(place: str, horizon: float) -> dict:
    d = f"assets/backgrounds/{place}/"
    rgb = np.asarray(Image.open(d + "full.png").convert("RGB")).astype(np.float32) / 255
    mid = np.asarray(Image.open(d + "mid.png").convert("RGBA")).astype(np.float32) / 255
    floor = np.asarray(Image.open(d + "floor.png").convert("RGBA")).astype(np.float32) / 255
    h, w, _ = rgb.shape
    floor_y = int(h * horizon)
    rows = np.arange(h)[:, None]
    above = np.broadcast_to(rows < floor_y, (h, w))
    sky = np.broadcast_to(rows < int(h * SKY), (h, w))
    near = floor[..., 3] > 0.5
    mid_m = (mid[..., 3] > 0.5) & ~near
    # The floating leaves: blobs of leaf colour where the far layer shows, and specks cut out alone in
    # the nearer layers, both only with smooth sky round them (in a crown a leaf is not floating).
    grow = _scaled(3, w)   # their stems and dark rims
    in_far = floating(warm_of(rgb) & sky & ~(near | mid_m), rgb, w, LEAF_MAX)
    mid_specks = nd.binary_dilation(floating(mid_m & sky, rgb, w, ISLAND_MAX), iterations=grow)
    near_specks = nd.binary_dilation(floating(near & sky, rgb, w, ISLAND_MAX), iterations=grow)
    leaves = nd.binary_dilation(in_far, iterations=grow) | mid_specks | near_specks
    # The far layer behind everything nearer, filled again from MARGIN px further out: the contour of
    # the nearer things is no longer copied in. What shows of it as the painting stands is kept as
    # it is (only the leaves go).
    # Covered: also the soft edge of the nearer things and a hair beyond it, where their dark
    # contour was painted (it stood alone beside the trunk once the trunk slid away).
    seen = (1.0 - mid[..., 3]) * (1.0 - floor[..., 3])
    cover = nd.binary_dilation(seen < 0.9, iterations=_scaled(EDGE, w)) | (rows >= floor_y)
    source = ~(nd.binary_dilation(near | mid_m, iterations=_scaled(MARGIN, w)) | (rows >= floor_y) | leaves)
    # A scrap of the far painting shut in the fill looks like a smudge as the layers slide: not a
    # source either, where the nearer layers cover most of it (a window between branches stays).
    lab, n = nd.label(source)
    if n:
        ids = np.arange(1, n + 1)
        sizes = nd.sum(source, lab, ids)
        shown = nd.mean(seen, lab, ids)
        scraps = np.isin(lab, ids[(sizes < KNOWN_MIN * (w / 2560) ** 2) & (shown < 0.25)])
        source &= ~scraps
        cover |= scraps
    hidden = cover | leaves
    far = mirror_fill(rgb, source, fill(rgb, source), _scaled(90, w))
    far = np.where(hidden[..., None], nd.gaussian_filter(far, (1.2, 0.6, 0)), rgb)
    # The middle layer behind the near things: filled again the same way, from its own painting a
    # few pixels away from them (a slid near tree showed the mirrored outline of itself).
    mid_src = mid_m & ~nd.binary_dilation(near, iterations=_scaled(MARGIN, w))
    behind = (mid[..., 3] > 0.0) & near
    if mid_src.any():
        refill = mirror_fill(rgb, mid_src, fill(rgb, mid_src), _scaled(90, w))
        refill = nd.gaussian_filter(refill, (1.2, 0.6, 0))
        mid[..., :3] = np.where(behind[..., None], refill, mid[..., :3])

    def gone(m: np.ndarray) -> np.ndarray:
        return 1.0 - np.clip(nd.gaussian_filter(m.astype(np.float32), 1.0), 0, 1)
    mid[..., 3] *= gone(mid_specks)
    floor[..., 3] *= gone(near_specks)
    out = {}
    for name, arr in [("far", far), ("mid", mid), ("floor", floor)]:
        img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8))
        img.save(d + name + ".png", optimize=True)
        out[name] = img
    print(f"{place}: {nd.label(leaves)[1]} leaves out, far filled again behind {hidden.mean():.0%}")
    out["leaves"] = leaves
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("places", nargs="+", help="e.g. foresta/3 foresta")
    ap.add_argument("--horizon", type=float, default=0.62)
    ap.add_argument("--preview", help="a sheet with the new far layer and the leaves taken out")
    a = ap.parse_args()
    rows = []
    for p in a.places:
        r = clean(p, a.horizon)
        tw = 900
        th = round(r["far"].height * tw / r["far"].width)
        rows.append([r["far"].convert("RGB").resize((tw, th)),
                     Image.fromarray((r["leaves"] * 255).astype(np.uint8)).convert("RGB").resize((tw, th))])
    if a.preview:
        tw, th = rows[0][0].size
        sheet = Image.new("RGB", (tw * 2, th * len(rows)))
        for i, row in enumerate(rows):
            for j, im in enumerate(row):
                sheet.paste(im, (j * tw, i * th))
        sheet.save(a.preview)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Splits an arena painting (assets/backgrounds/<place>/full.png) into parallax layers.

    far.png    everything, with what stands in front of it filled in (opaque)
    mid.png    the middle distance (trees behind the clearing), filled in behind the near things
    floor.png  the walkable floor and what stands at its back edge (big trunks, bushes)

arena_view.gd draws them back to front, each moving at its own speed as the camera drifts.
full.png stays: the light of the fight (scene_light.gd) is still read from it.

Depth comes from Depth Anything V2 (small), run locally. It needs torch and transformers, which the
game does not: make a throwaway venv for it, e.g.

    python3 -m venv /tmp/venv && /tmp/venv/bin/pip install torch transformers pillow scipy
    /tmp/venv/bin/python tools/strati_sfondo.py foresta foresta/2 foresta/3 --preview strati.png

--horizon is the share of the height where the walkable floor begins (all of it goes in floor.png).
--cuts are the two depth thresholds (0 far .. 1 near, measured over the part above the floor).
"""
import argparse
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

MODEL = "depth-anything/Depth-Anything-V2-Small-hf"
_pipe = None


def depth_of(img: Image.Image) -> np.ndarray:
    """Relative closeness 0..1 (1 = nearest), at the image's size."""
    global _pipe
    if _pipe is None:
        from transformers import pipeline
        _pipe = pipeline("depth-estimation", model=MODEL)
    out = _pipe(img)["predicted_depth"]
    d = out.squeeze().detach().cpu().numpy().astype(np.float32)
    d = np.asarray(Image.fromarray(d).resize(img.size, Image.BILINEAR))
    lo, hi = np.percentile(d, 1), np.percentile(d, 99)
    return np.clip((d - lo) / (hi - lo + 1e-6), 0, 1)


def fill(rgb: np.ndarray, known: np.ndarray) -> np.ndarray:
    """Fills the unknown pixels from the known ones around them (push-pull pyramid): soft colour,
    good enough for what only shows in a strip a few dozen pixels wide as a layer slides."""
    w = known.astype(np.float32)
    levels = [(rgb * w[..., None], w)]
    while min(levels[-1][1].shape) > 2:
        c, k = levels[-1]
        h2, w2 = (c.shape[0] + 1) // 2 * 2, (c.shape[1] + 1) // 2 * 2
        c = np.pad(c, ((0, h2 - c.shape[0]), (0, w2 - c.shape[1]), (0, 0)))
        k = np.pad(k, ((0, h2 - k.shape[0]), (0, w2 - k.shape[1])))
        c = c.reshape(h2 // 2, 2, w2 // 2, 2, 3).sum((1, 3))
        k = k.reshape(h2 // 2, 2, w2 // 2, 2).sum((1, 3))
        levels.append((c, k))
    c, k = levels[-1]
    col = c / np.maximum(k, 1e-6)[..., None]
    for c, k in reversed(levels[:-1]):
        up = np.repeat(np.repeat(col, 2, 0), 2, 1)[: c.shape[0], : c.shape[1]]
        up = nd.uniform_filter(up, (3, 3, 1))
        a = np.clip(k, 0, 1)[..., None]
        col = c / np.maximum(k, 1e-6)[..., None] * a + up * (1 - a)
    return np.where(known[..., None], rgb, col)


def mirror_fill(rgb: np.ndarray, known: np.ndarray, smooth: np.ndarray, reach: int) -> np.ndarray:
    """Fills each hidden run of a row by mirroring the painting beside it, from the nearer side:
    what a sliding layer uncovers then carries on the brushwork it sits next to. Deeper than
    `reach` (never uncovered) it fades into the smooth fill."""
    out = smooth.copy()
    h, w = known.shape
    for y in range(h):
        row = known[y]
        if row.all():
            continue
        edges = np.flatnonzero(np.diff(np.concatenate(([1], row.astype(np.int8), [1]))))
        for a, b in zip(edges[::2], edges[1::2]):   # hidden run [a, b)
            xs = np.arange(a, b)
            dl, dr = xs - a + 1, b - xs
            src = np.where(dl <= dr, a - dl, b - 1 + dr)
            dist = np.minimum(dl, dr)
            ok = (src >= 0) & (src < w)
            ok[ok] &= row[src[ok]]
            t = np.clip(1.0 - dist / reach, 0, 1)[ok, None]
            out[y, xs[ok]] = rgb[y, src[ok]] * t + smooth[y, xs[ok]] * (1 - t)
    return np.where(known[..., None], rgb, out)


def soft(mask: np.ndarray, px: float) -> np.ndarray:
    return np.clip(nd.gaussian_filter(mask.astype(np.float32), px), 0, 1)


def split(place: str, horizon: float, cuts: tuple, reach: int) -> dict:
    src = f"assets/backgrounds/{place}/full.png"
    img = Image.open(src).convert("RGB")
    rgb = np.asarray(img).astype(np.float32) / 255
    h, w, _ = rgb.shape
    d = depth_of(img)
    d = nd.median_filter(d, 5)
    floor_y = int(h * horizon)
    above = d[:floor_y]
    # Thresholds over the part above the floor, so every painting gets its three bands.
    lo, hi = np.percentile(above, 100 * cuts[0]), np.percentile(above, 100 * cuts[1])
    rows = np.arange(h)[:, None]
    near = (d >= hi) | (rows >= floor_y)
    mid = (d > lo) & ~near   # strictly: a flat sky at the very bottom of the range stays far
    # Clean the masks: no specks, no pinholes.
    near = nd.binary_opening(nd.binary_closing(near, iterations=2), iterations=2) | (rows >= floor_y)
    mid = nd.binary_opening(nd.binary_closing(mid & ~near, iterations=2), iterations=1)
    far_known = ~(near | mid)
    # Behind the near things: the middle distance close to them continues behind them, the rest is far.
    mid_behind = near & (nd.distance_transform_edt(~mid) < reach)
    mid_alpha = soft(mid | mid_behind, 1.2) * soft(mid | near, 1.2)
    near_alpha = soft(near, 1.0)
    # The floor's back edge fades in over a few rows: the bushes behind it slide over a soft seam.
    feather = max(4, h // 90)
    ramp = np.clip((rows - (floor_y - feather)) / (2.0 * feather), 0, 1)
    near_alpha = np.maximum(near_alpha * (rows < floor_y), ramp * np.ones((1, w)))
    near_alpha = np.maximum(near_alpha, soft(near & (rows < floor_y), 1.0))
    far = mirror_fill(rgb, far_known, fill(rgb, far_known), 90)
    far = np.where(far_known[..., None], rgb, nd.gaussian_filter(far, (1.2, 0.6, 0)))   # no hard mirror seams
    mid_rgb = mirror_fill(rgb, mid, fill(rgb, mid), 90)
    out = {}
    folder = os.path.dirname(src)
    for name, col, alpha in [("far", far, None), ("mid", mid_rgb, mid_alpha), ("floor", rgb, near_alpha)]:
        arr = np.clip(col * 255, 0, 255).astype(np.uint8)
        if alpha is not None:
            arr = np.dstack([arr, np.clip(alpha * 255, 0, 255).astype(np.uint8)])
        path = os.path.join(folder, name + ".png")
        Image.fromarray(arr).save(path, optimize=True)
        out[name] = path
    out["depth"] = (d * 255).astype(np.uint8)
    out["bands"] = np.where(near, 255, np.where(mid, 140, 30)).astype(np.uint8)
    print(f"{place}: far {far_known.mean():.0%}  mid {mid.mean():.0%}  near {near.mean():.0%}")
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("places", nargs="+", help="e.g. foresta foresta/2 tana_palude/1")
    ap.add_argument("--horizon", type=float, default=0.62)
    ap.add_argument("--cuts", type=float, nargs=2, default=(0.45, 0.78))
    ap.add_argument("--reach", type=int, default=60, help="px of middle distance kept behind near things")
    ap.add_argument("--preview", help="a sheet with depth and bands of each painting")
    a = ap.parse_args()
    rows = []
    for p in a.places:
        r = split(p, a.horizon, tuple(a.cuts), a.reach)
        tw = 640
        th = round(r["depth"].shape[0] * tw / r["depth"].shape[1])
        rows.append([Image.open(f"assets/backgrounds/{p}/full.png").convert("RGB").resize((tw, th)),
                     Image.fromarray(r["depth"]).convert("RGB").resize((tw, th)),
                     Image.fromarray(r["bands"]).convert("RGB").resize((tw, th))])
    if a.preview:
        tw, th = rows[0][0].size
        sheet = Image.new("RGB", (tw * 3, th * len(rows)))
        for i, row in enumerate(rows):
            for j, im in enumerate(row):
                sheet.paste(im.resize((tw, th)), (j * tw, i * th))
        sheet.save(a.preview)


if __name__ == "__main__":
    main()

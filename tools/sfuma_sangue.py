#!/usr/bin/env python3
"""Softens blood cut flat by the top of the clip it came from: in each frame of a sprite animation,
the blood that reaches the picture's top edge fades upward into ragged spray that seems to rise,
instead of ending in a straight line.

    python3 -P tools/sfuma_sangue.py assets/characters/knight_ascia/esecuzione_cavaliere_1mano --preview p.png
    python3 -P tools/sfuma_sangue.py <cartella> --dry     # just says which frames it would touch

Only red pixels near the top are touched, and only in frames whose blood touches the top edge.
--fade is how many pixels from the top the fading reaches.
"""
import argparse
import glob
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd


def blood(a: np.ndarray) -> np.ndarray:
    r, g, b, al = (a[..., i].astype(int) for i in range(4))
    return (al > 20) & (r > g + 30) & (r > b + 20)


def touches_top(mask: np.ndarray, rows: int = 8) -> bool:
    return mask[:rows].sum() >= 10


def soften(a: np.ndarray, frame: int, fade: int, field: np.ndarray) -> np.ndarray:
    h, w = a.shape[:2]
    out = a.astype(np.float32)
    m = blood(a)
    ys = np.arange(min(fade + 40, h))
    # a noise field that slides up a little each frame: the spray rises
    off = (frame * 7) % field.shape[0]
    n = np.roll(field, -off, axis=0)[: len(ys), :w]
    # 0 at the top .. 1 below the fade, with a ragged edge
    edge = (ys[:, None] - 10.0 + n * fade * 0.3) / fade
    k = np.clip(edge, 0.0, 1.0)
    k = k * k * (3 - 2 * k)
    k *= np.clip((ys[:, None] - 6.0) / 40.0, 0.0, 1.0)   # the top rows always clear: no edge left
    sub = m[: len(ys)]
    out[: len(ys), :, 3] = np.where(sub, out[: len(ys), :, 3] * k, out[: len(ys), :, 3])
    return np.clip(out, 0, 255).astype(np.uint8)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--fade", type=int, default=170)
    ap.add_argument("--preview", help="before/after of one frame per folder")
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    rng = np.random.default_rng(7)
    sheet = []
    for d in a.dirs:
        files = sorted(glob.glob(os.path.join(d, "*.png")))
        if not files:
            continue
        w, h = Image.open(files[0]).size
        field = nd.gaussian_filter(rng.random((h * 2, w)), (6, 3))
        field = (field - field.mean()) / (field.std() + 1e-6)   # about -2..2
        field = nd.gaussian_filter(field, 1) + rng.normal(0, 0.35, field.shape)   # spatter
        touched = []
        for i, f in enumerate(files):
            arr = np.asarray(Image.open(f).convert("RGBA"))
            if not touches_top(blood(arr)):
                continue
            touched.append(os.path.basename(f))
            if a.dry:
                continue
            new = soften(arr, i, a.fade, field)
            if a.preview and len(touched) == 12:
                sheet.append((Image.fromarray(arr), Image.fromarray(new)))
            Image.fromarray(new).save(f, optimize=True)
        print(f"{d}: {len(touched)} fotogrammi" + (f" ({touched[0]}..{touched[-1]})" if touched else ""))
    if a.preview and sheet:
        tw = max(b.width for b, _ in sheet)
        th = max(b.height for b, _ in sheet)
        out = Image.new("RGB", (tw * 2, th * len(sheet)), (60, 55, 50))
        for j, (b, n) in enumerate(sheet):
            out.paste(b, (0, j * th), b)
            out.paste(n, (tw, j * th), n)
        out.save(a.preview)


if __name__ == "__main__":
    main()

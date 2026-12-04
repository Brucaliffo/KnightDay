#!/usr/bin/env python3
"""Cut a 4x2 (or any grid) sprite sheet on flat green into separate transparent sprites.

Usage:  python3 -P tools/cut_sheet.py <sheet> <out_prefix> [--cols 4 --rows 2 --inset 6]

Writes <out_prefix>_0.png ... in reading order, each keyed, despilled and cropped.
Thresholds are wider than chroma_key.py: props are full of moss and leaves that are
greenish but nowhere near the pure #00FF00 background.
"""
import argparse

import numpy as np
from PIL import Image

LOW, HIGH = 70.0, 150.0


def key(cell: np.ndarray) -> np.ndarray:
    r, g, b = cell[..., 0], cell[..., 1], cell[..., 2]
    excess = g - np.maximum(r, b)
    t = np.clip((excess - LOW) / (HIGH - LOW), 0.0, 1.0)
    alpha = 1.0 - t * t * (3.0 - 2.0 * t)
    # Despill only where the pixel is see-through-ish or clearly over-green.
    spill = np.maximum(r, b) + 0.6 * np.clip(excess, 0, None) * alpha
    g_fixed = np.minimum(g, np.where(alpha < 0.98, np.maximum(r, b) * 1.05, spill))
    return np.dstack([r, g_fixed, b, alpha * 255.0]).clip(0, 255).astype(np.uint8)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("prefix")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--rows", type=int, default=2)
    ap.add_argument("--inset", type=int, default=6)
    ap.add_argument("--pad", type=int, default=4)
    a = ap.parse_args()
    img = np.asarray(Image.open(a.src).convert("RGB")).astype(np.float32)
    h, w, _ = img.shape
    n = 0
    for row in range(a.rows):
        for col in range(a.cols):
            x0, x1 = round(col * w / a.cols) + a.inset, round((col + 1) * w / a.cols) - a.inset
            y0, y1 = round(row * h / a.rows) + a.inset, round((row + 1) * h / a.rows) - a.inset
            out = key(img[y0:y1, x0:x1])
            ys, xs = np.nonzero(out[..., 3] > 12)
            if ys.size == 0:
                continue
            cy0, cy1 = max(ys.min() - a.pad, 0), min(ys.max() + a.pad + 1, out.shape[0])
            cx0, cx1 = max(xs.min() - a.pad, 0), min(xs.max() + a.pad + 1, out.shape[1])
            path = f"{a.prefix}_{n}.png"
            Image.fromarray(out[cy0:cy1, cx0:cx1], "RGBA").save(path)
            print(f"{path}: {cx1 - cx0}x{cy1 - cy0}")
            n += 1


if __name__ == "__main__":
    main()

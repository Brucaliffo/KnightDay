#!/usr/bin/env python3
"""Remove a flat green (#00FF00) background from a generated image.

Usage:  python3 -I tools/chroma_key.py <in> <out.png> [--pad 8]

- alpha from how much green exceeds red/blue (soft edge, no hard jaggies)
- despill: removes the green tint that bounces onto steel and white cloth
- crops to the visible figure plus padding
"""
import argparse

import numpy as np
from PIL import Image

LOW, HIGH = 25.0, 110.0   # green excess: below LOW = fully opaque, above HIGH = fully transparent


def key(path_in: str, path_out: str, pad: int) -> None:
    img = np.asarray(Image.open(path_in).convert("RGB")).astype(np.float32)
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    excess = g - np.maximum(r, b)
    t = np.clip((excess - LOW) / (HIGH - LOW), 0.0, 1.0)
    alpha = 1.0 - t * t * (3.0 - 2.0 * t)          # smoothstep

    # Despill: never let green exceed the brighter of red/blue.
    g_fixed = np.minimum(g, np.maximum(r, b))
    out = np.dstack([r, g_fixed, b, alpha * 255.0]).clip(0, 255).astype(np.uint8)

    ys, xs = np.nonzero(alpha > 0.05)
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, out.shape[0])
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, out.shape[1])
    Image.fromarray(out[y0:y1, x0:x1], "RGBA").save(path_out)
    print(f"{path_out}: {x1 - x0}x{y1 - y0} (cropped from {img.shape[1]}x{img.shape[0]} at {x0},{y0})")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--pad", type=int, default=8)
    a = ap.parse_args()
    key(a.src, a.dst, a.pad)

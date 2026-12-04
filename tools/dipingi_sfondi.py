#!/usr/bin/env python3
"""Paints over the generated arena backgrounds so they look less like AI renders.

The AI paintings are crisp and evenly lit everywhere: every rock has its own glowing rim, the
sun shafts burn, the moss is neon and the darks are never dark. This pass, from the untouched
originals in art_src/sfondi/<place>_<n>.png to assets/backgrounds/<place>/<n>/full.png
(<place>.png to <place>/full.png):

  1. brush strokes: a Kuwahara filter turns pixel detail into flat dabs of paint, so shapes
     read as painted and the micro-contrast "AI crunch" goes;
  2. light and shade: the darks are pushed down where the scene is dark at a large scale (the
     cave walls and ceiling), the light keeps its place: more chiaroscuro, fewer things lit;
  3. tamed highlights: the top of the range is compressed and its colour calmed (no burning
     shafts), and the neon yellow-greens lose saturation;
  4. canvas: a faint woven texture and grain, so flat gradients stop looking airbrushed.

    python3 -P tools/dipingi_sfondi.py                       # every arena
    python3 -P tools/dipingi_sfondi.py tana_foresta_1 ...    # these only
    python3 -P tools/dipingi_sfondi.py --out DIR tana_foresta_1   # write to DIR/<name>.png (to compare)
"""
import argparse
import glob
import os

import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "art_src/sfondi"
# Strengths (the image is 2560 px wide; radii scale with the width).
KUWAHARA_R = 6          # brush dab radius, px at 2560
KUWAHARA_MIX = 0.65     # share of the painted version
SHADE = 0.45            # how much darker the dark parts of the scene get
SHADE_SIGMA = 60        # how large a "part of the scene" is, px at 2560
KNEE = 0.74             # highlights above this luminance are compressed
KNEE_SLOPE = 0.5
SAT = 0.94              # overall saturation
SAT_YELLOW = 0.75       # saturation of the yellow-greens (moss, sunlit leaves)
VIGNETTE = 0.22         # darkening at the edges and the ceiling
CANVAS = 0.025          # woven canvas texture
GRAIN = 0.012
# Outdoors (no "tana_"): the dark parts are not cave walls and the top is sky, so both are
# darkened less.
OUTDOOR_SHADE = 0.6
OUTDOOR_TOP = 0.4
GAMMA = 1.1            # >1: deeper shadows and mid-tones


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def kuwahara(a, r):
    """Soft, Gaussian-weighted Kuwahara: each pixel blends the means of eight sectors around it,
    the calmer a sector the more it counts. Flat dabs of paint with soft edges (the classic
    four-box version leaves square blocks)."""
    L = lum(a)
    sig = r * 0.45
    m_l = ndimage.gaussian_filter(L, sig)
    var = np.maximum(ndimage.gaussian_filter(L * L, sig) - m_l * m_l, 0)
    means = np.stack([ndimage.gaussian_filter(a[..., c], sig) for c in range(3)], -1)
    num = np.zeros_like(a)
    den = np.zeros(L.shape, np.float32)
    for k in range(8):
        ang = k * np.pi / 4
        dy, dx = int(round(np.sin(ang) * r * 0.7)), int(round(np.cos(ang) * r * 0.7))
        v = np.roll(var, (dy, dx), (0, 1))
        w = 1.0 / (1e-4 + v) ** 5
        num += np.roll(means, (dy, dx), (0, 1)) * w[..., None]
        den += w
    return num / den[..., None]


def saturate(a, s, s_yellow):
    L = lum(a)[..., None]
    mx = a.max(-1)
    mn = a.min(-1)
    # Yellow-green: red and green both well above blue, green not far below red.
    yellow = np.clip((np.minimum(a[..., 0], a[..., 1]) - a[..., 2]) * 4.0, 0, 1) \
        * np.clip((a[..., 1] / np.maximum(a[..., 0], 1e-3) - 0.6) * 4.0, 0, 1)
    k = (s + (s_yellow - s) * yellow)[..., None]
    del mx, mn
    return L + (a - L) * k


def paint(img, rng, outdoor=False):
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    H, W = a.shape[:2]
    scale = W / 2560.0
    # 1. brush strokes
    r = max(2, int(round(KUWAHARA_R * scale)))
    a = a * (1 - KUWAHARA_MIX) + kuwahara(a, r) * KUWAHARA_MIX
    # 2. light and shade: where the scene is dark at a large scale, darker still.
    L = lum(a)
    big = ndimage.gaussian_filter(L, SHADE_SIGMA * scale)
    ref = np.percentile(big, 85)
    dark = np.clip(1.0 - big / max(ref, 1e-3), 0, 1)
    a *= (1.0 - SHADE * (OUTDOOR_SHADE if outdoor else 1.0) * dark ** 1.3)[..., None]
    # 3. highlights: compress above the knee, calm their colour
    L = lum(a)
    over = np.clip(L - KNEE, 0, None)
    L2 = np.where(L > KNEE, KNEE + over * KNEE_SLOPE, L)
    a *= (L2 / np.maximum(L, 1e-4))[..., None]
    hot = np.clip((L - KNEE) / (1 - KNEE), 0, 1)[..., None]
    a = a * (1 - 0.15 * hot) + lum(a)[..., None] * 0.15 * hot
    a = saturate(a, SAT, SAT_YELLOW)
    # The dabs lift the darks a little: give the shadows their weight back (white stays white).
    a = np.clip(a, 0, 1) ** GAMMA
    # Vignette: edges and the ceiling (the floor stays as it is: the fighters stand there).
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    nx = (xx / W - 0.5) * 2
    ny = yy / H
    edge = np.clip(np.abs(nx) - 0.55, 0, None) / 0.45
    top = np.clip(0.35 - ny, 0, None) / 0.35 * (OUTDOOR_TOP if outdoor else 1.0)
    a *= (1.0 - VIGNETTE * np.clip(edge ** 1.5 * 0.7 + top ** 1.5, 0, 1))[..., None]
    # 4. canvas: woven threads plus a little grain
    weave = ndimage.gaussian_filter(rng.standard_normal((H, W)).astype(np.float32), (0.6 * scale, 3.0 * scale)) \
        + ndimage.gaussian_filter(rng.standard_normal((H, W)).astype(np.float32), (3.0 * scale, 0.6 * scale))
    weave /= max(weave.std(), 1e-6)
    grain = rng.standard_normal((H, W)).astype(np.float32)
    a *= (1.0 + CANVAS * 0.5 * weave + GRAIN * grain)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))


def dest(name):
    if not name[-1].isdigit():   # a place with a single painting: foresta.png -> foresta/full.png
        return f"assets/backgrounds/{name}/full.png"
    place, n = name.rsplit("_", 1)
    return f"assets/backgrounds/{place}/{n}/full.png"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out", default="")
    args = ap.parse_args()
    names = args.names or sorted(os.path.basename(p)[:-4] for p in glob.glob(f"{SRC}/*.png"))
    for name in names:
        rng = np.random.default_rng(sum(map(ord, name)))   # the same canvas every run
        out = paint(Image.open(f"{SRC}/{name}.png"), rng, not name.startswith("tana_"))
        path = os.path.join(args.out, name + ".png") if args.out else dest(name)
        out.save(path, optimize=True)
        print(path)


if __name__ == "__main__":
    main()

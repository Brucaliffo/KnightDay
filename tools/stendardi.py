"""The banners of a castle picture as a grey mask, for the game to dye in its house's colour.

The castles (assets/map/markers/castello_<zone>.png, tools/art_manifest.json) are painted with plain
white banners; this keeps only them, the bright colourless cloth in large pieces, as a grey picture
the same size as the castle (assets/map/markers/castello_<zone>_stendardo.png), which world_view.gd
draws over it with modulate = the house's colour.

  python3 -P tools/stendardi.py                    every castle
  python3 -P tools/stendardi.py castello_palude    one
"""
import glob
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

MIN_AREA = 250       # px: smaller white specks (a highlight, a stone) are not cloth
LUM, SAT = 0.60, 0.16


def mask(src):
    a = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    hi, lo = rgb.max(-1), rgb.min(-1)
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    sat = (hi - lo) / np.maximum(hi, 1e-4)
    cloth = (lum > LUM) & (sat < SAT) & (al > 0.5)
    cloth = ndimage.binary_closing(cloth, iterations=2)       # the folds' shadows inside the cloth
    lab, n = ndimage.label(cloth)
    areas = ndimage.sum(cloth, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(areas) if s >= MIN_AREA])
    keep = ndimage.binary_fill_holes(keep)
    # Grow into the cloth's own shadowed folds and edges: still colourless, a little darker.
    for _ in range(4):
        keep |= ndimage.binary_dilation(keep) & (sat < 0.24) & (lum > 0.34) & (al > 0.02)   # the see-through rim too
    # The cloth's frayed rim, painted a little warm on pale stone: bright pixels hugging it.
    near = ndimage.binary_dilation(keep, iterations=4)
    keep |= near & (lum > 0.62) & (sat < 0.4) & (al > 0.02)
    soft = ndimage.gaussian_filter(ndimage.binary_dilation(keep).astype(np.float32), 0.7) * al   # a pixel wider: no pale rim
    grey = np.repeat(lum[..., None], 3, -1)
    return Image.fromarray((np.dstack([grey, np.clip(soft, 0, 1)]) * 255 + 0.5).astype(np.uint8), "RGBA"), \
        sum(1 for s in areas if s >= MIN_AREA)


def main():
    names = sys.argv[1:] or sorted(os.path.basename(p)[:-4] for p in glob.glob("assets/map/markers/castello_*.png")
                                   if "_stendardo" not in p and "frontale" not in p)
    for name in names:
        src = f"assets/map/markers/{name}.png"
        out, pieces = mask(src)
        dst = f"assets/map/markers/{name}_stendardo.png"
        out.save(dst, optimize=True)
        print(f"{dst}: {pieces} pieces of cloth")


if __name__ == "__main__":
    main()

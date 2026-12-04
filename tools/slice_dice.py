"""The six dice faces out of the drawn sheet (3 x 2 tiles on a dark ground), in the order of
WorldSim.DICE_FACES: Eternita, Vita, Memoria, Dominio, Custode, Morte.
python3 -I tools/slice_dice.py <site-packages> <sheet.png> <out folder> [size]
Each tile is found by its light stone against the dark ground, cut square with transparent
rounded corners and saved as <out>/<0-5>.png."""
import sys, os
sys.path.insert(0, sys.argv[1])
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

src, out = sys.argv[2], sys.argv[3]
size = int(sys.argv[4]) if len(sys.argv) > 4 else 160
im = Image.open(src).convert('RGB')
a = np.asarray(im).astype(float)
light = a.mean(2) > 80
H, W = light.shape
os.makedirs(out, exist_ok=True)


def runs(v, min_len):
    """Spans where v is true, at least min_len long."""
    spans, start = [], None
    for i, x in enumerate(list(v) + [False]):
        if x and start is None:
            start = i
        elif not x and start is not None:
            spans.append((start, i))
            start = None
    merged = []
    for s in spans:   # a dark line drawn across a tile does not split it
        if merged and s[0] - merged[-1][1] < 30:
            merged[-1] = (merged[-1][0], s[1])
        else:
            merged.append(s)
    return [s for s in merged if s[1] - s[0] >= min_len]


rows = runs(light.mean(1) > 0.25, H // 6)
assert len(rows) == 2, rows
k = 0
for y0, y1 in rows:
    cols = runs(light[y0:y1].mean(0) > 0.25, W // 8)
    assert len(cols) == 3, cols
    for x0, x1 in cols:
        sub = light[y0:y1, x0:x1]
        ys = np.nonzero(sub.mean(1) > 0.2)[0]
        xs = np.nonzero(sub.mean(0) > 0.2)[0]
        box = (x0 + xs[0], y0 + ys[0], x0 + xs[-1] + 1, y0 + ys[-1] + 1)
        tile = im.crop(box).resize((size * 4, size * 4), Image.LANCZOS)
        mask = Image.new('L', tile.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle((2, 2, tile.size[0] - 3, tile.size[1] - 3), radius=int(tile.size[0] * 0.17), fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(2))
        tile.putalpha(mask)
        tile.resize((size, size), Image.LANCZOS).save(f'{out}/{k}.png')
        print(k, box)
        k += 1

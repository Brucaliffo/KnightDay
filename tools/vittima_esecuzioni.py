"""Where the victim begins in each knight-on-knight finisher film (esecuzione_cavaliere_*): one x
per frame, in stored-frame pixels, written to its anim.json as "victim_x". The film is one sprite
with both knights in it; sprite_knight_view.gd colours the side right of that x as the victim
(the Castellano's white knight is white only on his own side).

    python3 -P tools/vittima_esecuzioni.py <project> [write] [sheet.png]

The x follows the empty columns between the two; where they touch it stays where it was. Without
"write" it only prints, and draws the line on a few frames of each film (sheet.png) to check.
"""
import json, glob, sys
import numpy as np
from PIL import Image, ImageDraw
root = sys.argv[1]
write = len(sys.argv) > 2 and sys.argv[2] == "write"
sheet = sys.argv[3] if len(sys.argv) > 3 else ""
rows = []
for d in sorted(glob.glob(root + '/assets/characters/knight_*/esecuzione_cavaliere_*')):
    m = json.load(open(d + '/anim.json'))
    n = m['frames']; ax = int(m['anchor'][0])
    cols = []
    for f in range(n):
        a = np.array(Image.open('%s/%03d.png' % (d, f)).convert('RGBA'))[:, :, 3]
        cols.append((a > 40).sum(axis=0))
    def gaps(c, lo):
        # columns past lo with nothing in them, between two parts with figure in them
        filled = np.where(c[lo:] > 2)[0]
        if len(filled) == 0: return []
        z = [x for x in range(lo, lo + filled[-1]) if c[x] <= 2 and (c[lo:x] > 2).any()]
        return z
    L0 = None
    for f in range(n):
        g = gaps(cols[f], ax + 20)
        if g:
            L0 = g[-1] if len(g) < 3 else min(g, key=lambda x: x)  # first gap after the executor
            L0 = g[0]
            # the victim begins after the first run of empty columns
            while L0 + 1 in g: L0 += 1
            break
    # where the two touch from the first frame the first gap found can be inside the victim: by eye
    L0 = {"knight_spada/esecuzione_cavaliere_1mano": 325}.get(d.split('characters/')[1], L0)
    splits = []
    prev = L0
    for f in range(n):
        g = [x for x in gaps(cols[f], ax + 20) if x <= L0 + 40]   # not the gap after a severed head
        if g:
            s_ = min(g, key=lambda x: abs(x - prev))
        else:
            s_ = prev   # touching: the victim's edge stays where it was
        splits.append(int(s_)); prev = s_
    sm = [int(np.median(splits[max(0, i - 3):i + 4])) for i in range(n)]
    print(d.split('characters/')[1], 'anchor', ax, 'L0', L0, 'range', min(sm), max(sm))
    if write:
        m['victim_x'] = sm
        json.dump(m, open(d + '/anim.json', 'w'), indent=1)
    ims = []
    for f in [0, n // 5, 2 * n // 5, 3 * n // 5, 4 * n // 5, n - 1]:
        im = Image.open('%s/%03d.png' % (d, f)).convert('RGBA')
        bg = Image.new('RGBA', im.size, (60, 60, 60, 255)); bg.alpha_composite(im)
        dr = ImageDraw.Draw(bg); dr.line([(sm[f], 0), (sm[f], im.size[1])], fill=(0, 255, 0, 255), width=3)
        ims.append(bg.convert('RGB'))
    w, h = ims[0].size
    r = Image.new('RGB', (w * 6, h))
    for i, im in enumerate(ims): r.paste(im, (i * w, 0))
    rows.append(r.resize((r.width // 3, r.height // 3)))
W = max(r.width for r in rows); g = Image.new('RGB', (W, sum(r.height for r in rows)))
y = 0
for r in rows: g.paste(r, (0, y)); y += r.height
if sheet:
    g.save(sheet)

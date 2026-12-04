# Cuts the castle's front wall out of the courtyard painting pixel by pixel, merlons included:
# the floor seen between two merlons is left out, so a knight standing behind the battlements
# shows through the gaps. Random walker (as for the wells, tools/arte/village/pozzi/pozzi.py):
# above each stretch's merlon tops is floor, below the bottom of its gaps is wall, the band in
# between is decided pixel by pixel; the towers stay as they are. The result is also limited
# to the wall's polygon in hotspots.json (the open gate stays open).
# Writes assets/village/cortile_castello/muro.png: the crop from (0, TOP), RGBA.
# python3 -I -B tools/arte/village/merli/merli.py <site-packages> . [preview.png]
import sys, json
sys.path.insert(0, sys.argv[1])
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from skimage.color import rgb2lab

root = sys.argv[2]
src = open(f'{root}/tools/arte/village/pozzi/pozzi.py').read()
ns = {}
exec(src.split('root,seeds,out=')[0].split('import scipy.sparse.linalg as la', 1)[1],
     {'np': np, 'sp': __import__('scipy.sparse', fromlist=['x']), 'la': __import__('scipy.sparse.linalg', fromlist=['x'])}, ns)
random_walker = ns['random_walker']

D = f'{root}/assets/village/cortile_castello'
TOP = 480
BRIGHT = 115.0   # luminance 0-255 of the lit merlon tops (the floor stays under ~106)
# Stretches of battlements: x0, x1, floor above y < top, wall below y > bottom (painting pixels).
STRETCHES = [
    (362, 920, 494, 540),     # gatehouse: a staircase of blocks, no open gaps
]
SURE = [(771, 500, 797, 540)]  # x0, y0, x1, y1: a merlon in shadow the walker misses
# The curtain walls, traced by hand (their gaps show floor as dark as the merlons' faces):
# x0, x1, top of the wall there. Merlons start at 570-571, a gap's floor ends at 588.
GAP = 588
SKYLINE = [
    (100, 110, GAP), (110, 145, 571), (145, 165, GAP), (165, 200, 570), (200, 211, GAP),
    (211, 243, 570), (243, 264, GAP), (264, 297, 570), (297, 313, GAP), (313, 342, 570),
    (342, 355, GAP), (355, 362, 571),
    (918, 927, 571), (927, 939, GAP), (939, 967, 570), (967, 985, GAP), (985, 1015, 570),
    (1015, 1037, GAP), (1037, 1072, 570), (1072, 1083, GAP), (1083, 1118, 570), (1118, 1133, GAP),
    (1133, 1172, 570),
]
im = np.array(Image.open(f'{D}/full.png').convert('RGB')).astype(np.float32) / 255
H, W = 720 - TOP, 1280
hs = json.load(open(f'{D}/hotspots.json'))
wall = next(p for p in hs['front'] if 'base' not in p)
poly = Image.new('L', (W, 720), 0)
ImageDraw.Draw(poly).polygon([tuple(q) for q in wall['poly']], fill=255)
poly = np.array(poly)[TOP:] > 127
alpha = poly.astype(np.float32)
for x0, x1, top, bot in STRETCHES:
    y0, y1 = top - 8 - TOP, bot + 8 - TOP
    sub = im[TOP + y0:TOP + y1, x0:x1]
    lab = np.zeros(sub.shape[:2], np.int32)
    ys = np.arange(y0, y1)[:, None] + TOP
    lab[(ys < top).repeat(x1 - x0, 1)] = 2
    lab[(ys > bot).repeat(x1 - x0, 1)] = 1
    # The merlons' lit tops are brighter than any floor: sure wall too.
    lum = ndi.gaussian_filter(sub @ np.array([0.3, 0.55, 0.15], np.float32), 1.2) * 255
    lab[(lum > BRIGHT) & (ys >= top - 6)] = 1
    p = random_walker(rgb2lab(sub) / 100.0, lab, beta=300.0)
    fg = p > 0.5
    fg = ndi.binary_opening(fg, iterations=1)
    lab2, k = ndi.label(fg)   # keep only what is joined to the wall below
    if k:
        keep = np.unique(lab2[-1][lab2[-1] > 0])
        fg = np.isin(lab2, keep)
    for bx0, by0, bx1, by1 in SURE:
        fg[max(0, by0 - TOP - y0):by1 - TOP - y0, max(0, bx0 - x0):max(0, bx1 - x0)] = True
    # A merlon is solid down to the wall: each column is wall from its first wall pixel down.
    fg = np.maximum.accumulate(fg, axis=0)
    soft = np.clip(ndi.gaussian_filter(fg.astype(np.float32), 0.7), 0, 1)
    band = alpha[y0:y1, x0:x1]
    alpha[y0:y1, x0:x1] = np.where(np.arange(y0, y1)[:, None] + TOP < top - 8, 0, soft) * (band > 0)
    alpha[:y0, x0:x1] = 0
for x0, x1, top in SKYLINE:
    alpha[:, x0:x1] = np.where(np.arange(H)[:, None] + TOP >= top, alpha[:, x0:x1], 0)
alpha = np.minimum(alpha, np.clip(ndi.gaussian_filter(alpha, 0.6) * 1.15, 0, 1))   # soft edge, no halo outward
out = np.dstack([im[TOP:], alpha])
Image.fromarray((out * 255).astype(np.uint8), 'RGBA').save(f'{D}/muro.png')
print('saved muro.png', out.shape)
if len(sys.argv) > 3:
    still = im[TOP:]
    v = still * (1 - 0.6 * alpha[..., None]) + np.array([1, 0, 1]) * 0.6 * alpha[..., None]
    Image.fromarray((v * 255).astype(np.uint8)).resize((W * 2, H * 2), Image.NEAREST).save(sys.argv[3])

"""After the export of attacco.mp4: Kling tore bits off the swing, and in game the cornuto seemed to
throw something. Frames 9-12 keep only the body (a leaf flies off in 9, a big chunk of wood in 11);
frame 10, where the hand smears into a red blot, becomes a copy of the cleaned 11 (arm out, claws).
python3 -I -B attacco_pulizia.py <site-packages> <attacco folder>"""
import sys
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image
from scipy import ndimage as nd

d = sys.argv[2]


def body_only(i):
    p = np.asarray(Image.open(f'{d}/{i:03d}.png').convert('RGBA')).copy()
    lab, n = nd.label(p[..., 3] > 0)
    if n > 1:
        sizes = nd.sum(p[..., 3] > 0, lab, range(1, n + 1))
        keep = 1 + int(np.argmax(sizes))
        p[lab != keep] = 0
    Image.fromarray(p).save(f'{d}/{i:03d}.png')


for i in (9, 11, 12):
    body_only(i)
Image.open(f'{d}/011.png').save(f'{d}/010.png')
print('ok')

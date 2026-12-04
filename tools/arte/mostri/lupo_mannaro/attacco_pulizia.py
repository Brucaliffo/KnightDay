"""After the export of attacco.mp4: like the cornuto, Kling smeared the werewolf's swing, and in
game it seemed to hold something. Frame 8 keeps only the body (a red blot flies off the claws);
frame 7, where the arm melts into a red smear, becomes a copy of the cleaned 8 (arm out, claws);
frame 6 loses the magenta cast the motion blur put on the head and shoulders.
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


def no_magenta(i):
    p = np.asarray(Image.open(f'{d}/{i:03d}.png').convert('RGBA')).astype(np.float32)
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    # The fur is brown (r > g > b); the blur pushed blue and red up together.
    pink = (b > g + 4) & (r > g + 10)
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    # Brown of the same brightness, taken from the fur's own ratios.
    p[..., 0] = np.where(pink, lum * 1.18, r)
    p[..., 1] = np.where(pink, lum * 0.95, g)
    p[..., 2] = np.where(pink, lum * 0.78, b)
    Image.fromarray(np.clip(p, 0, 255).astype(np.uint8)).save(f'{d}/{i:03d}.png')


body_only(8)
Image.open(f'{d}/008.png').save(f'{d}/007.png')
no_magenta(6)
print('ok')

# A square's painting brought to life: from a Kling clip of the painting (static camera, only
# fire, smoke and lights moving) it writes
#   assets/village/<square>/anima.ogv        the clip, looping seamlessly (end cross-faded into the start)
#   assets/village/<square>/anima_maschera.png  where the clip is shown over the still painting
#   assets/village/<square>/anima_davanti.png   the part of it over the walls in front of the knight
# The mask is where the clip really moves (time variation of each pixel), grown and feathered,
# minus the "keep" boxes; "add" boxes force it on. The game draws the painting, then the clip
# through the mask, so a drift elsewhere in the clip never shows.
# python3 -I -B tools/arte/village/animazioni/anima.py <site-packages> . <square> <clip.mp4> [--thr 0.009] [--keep x,y,w,h ...] [--add x,y,w,h ...] [--preview out.png]
# --dest DIR --still PNG: write anima.ogv / anima_maschera.png in DIR instead (the title screen:
#   --dest assets/ui/menu --still assets/ui/menu/sfondo.png; <square> is then only a label).
import sys, subprocess, argparse, os
sys.path.insert(0, sys.argv[1])
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ap = argparse.ArgumentParser()
ap.add_argument('site'); ap.add_argument('root'); ap.add_argument('square'); ap.add_argument('clip')
ap.add_argument('--thr', type=float, default=0.009)
ap.add_argument('--grow', type=int, default=10)
ap.add_argument('--feather', type=float, default=6.0)
ap.add_argument('--fade', type=float, default=1.0, help='seconds of cross-fade for the loop')
ap.add_argument('--fps', type=int, default=24)
ap.add_argument('--frames', type=int, help='use only the first N frames (drop a jump in the clip)')
ap.add_argument('--pingpong', action='store_true', help='loop forward then backward (no cross-fade, no seam)')
ap.add_argument('--keep', action='append', default=[], help='x,y,w,h never animated')
ap.add_argument('--add', action='append', default=[], help='x,y,w,h always animated')
ap.add_argument('--min-area', type=int, default=40)
ap.add_argument('--preview')
ap.add_argument('--dest')
ap.add_argument('--still')
ap.add_argument('--size', default='1280x720', help='WxH of the clip in the game (the title: 2560x1440)')
ap.add_argument('--q', type=int, default=8, help='Theora quality 0-10')
a = ap.parse_args()
DEST = a.dest or f'{a.root}/assets/village/{a.square}'
STILL = a.still or f'{DEST}/full.png'

W, H = map(int, a.size.split('x'))
K = W / 1280.0   # --add/--keep boxes, --grow, --feather and --min-area are in 1280x720 terms
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', a.clip, '-vf', f'fps={a.fps},scale={W}:{H}', '-f', 'rawvideo',
                      '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True).stdout
fr = np.frombuffer(raw, np.uint8).reshape(-1, H, W, 3).astype(np.float32) / 255.0
if a.frames:
    fr = fr[:a.frames]
n = len(fr)
lum = fr @ np.array([0.3, 0.55, 0.15], np.float32)
# Motion: how much each pixel changes from frame to frame, on average, lightly blurred.
motion = np.abs(np.diff(lum, axis=0)).mean(0)
motion = ndi.gaussian_filter(motion, 2.0 * K)
m = motion > a.thr
m = ndi.binary_opening(m, iterations=max(1, round(K)))
lab, k = ndi.label(m)
if k:
    sizes = ndi.sum(m, lab, range(1, k + 1))
    m = np.isin(lab, 1 + np.where(sizes >= a.min_area * K * K)[0])
m = ndi.binary_dilation(m, iterations=round(a.grow * K))
for box in a.add:
    x, y, w, h = [round(int(v) * K) for v in box.split(',')]; m[y:y + h, x:x + w] = True
for box in a.keep:
    x, y, w, h = [round(int(v) * K) for v in box.split(',')]; m[y:y + h, x:x + w] = False
mask = ndi.gaussian_filter(m.astype(np.float32), a.feather * K)
mask = np.clip(mask * 1.6, 0, 1)
Image.fromarray((mask * 255).astype(np.uint8), 'L').save(f'{DEST}/anima_maschera.png')
# The same, only over the walls that always stand in front of the knight (front pieces with no
# "base" in hotspots.json): the game draws it over them, so torches on a gate wall stay alive.
import json
from PIL import ImageDraw
import os.path
hs = json.load(open(f'{DEST}/hotspots.json')) if os.path.exists(f'{DEST}/hotspots.json') else {}
walls = Image.new('L', (W, H), 0)
for piece in hs.get('front', []):
    if 'base' not in piece:
        ImageDraw.Draw(walls).polygon([tuple(q) for q in piece['poly']], fill=255)
front = mask * (np.array(walls, np.float32) / 255)
if front.max() > 0.05:
    Image.fromarray((front * 255).astype(np.uint8), 'L').save(f'{DEST}/anima_davanti.png')

# Seamless loop: the last `fade` seconds blend into the first ones; or, with --pingpong, the clip
# plays forward then backward (wind on cloth reads the same both ways, and nothing is blended).
if a.pingpong:
    out = np.concatenate([fr, fr[n - 2:0:-1]])
    L = len(out)
else:
    f = int(a.fade * a.fps)
    L = n - f
    out = fr[:L].copy()
    for i in range(f):
        t = (i + 0.5) / f
        out[i] = fr[L + i] * (1 - t) + fr[i] * t
dst = f'{DEST}/anima.ogv'
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(a.fps),
                      '-i', '-', '-an', '-c:v', 'libtheora', '-q:v', str(a.q), '-g', str(L), dst], stdin=subprocess.PIPE)
p.stdin.write((np.clip(out, 0, 1) * 255).astype(np.uint8).tobytes()); p.stdin.close(); p.wait()
print(a.square, 'frames', n, 'loop', L, 'animated share', round(float((mask > 0.5).mean()), 3), 'size', os.path.getsize(dst))
if a.preview:
    still = np.array(Image.open(STILL).convert('RGB').resize((W, H))).astype(np.float32) / 255
    v = still * 0.45 + np.array([1, 0, 1]) * 0.55 * mask[..., None] + still * 0.55 * (1 - mask[..., None])
    Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).resize((960, 540)).save(a.preview)
# Exported with the defaults (--thr 0.009 --min-area 40); piazza_foresta with --thr 0.0065, so that
# its forge, windows and lantern come in too. Clips: Kling 4.0 flash, 6 s, from each square's full.png.

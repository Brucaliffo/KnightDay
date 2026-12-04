"""Title screen in 4K (2026-11-24): the painting and its living clip at 3840x2160.
The clip (anima_titolo_4k.mp4, Kling 4.0, 4k, 10 s, first and tail frame = sfondo_titolo_4k.png)
already ends where it starts; its last frame (a repeat of the first) is dropped and its last
`FADE` frames blend into the first ones, so the loop has no jump at all.
The mask (where the clip shows over the still) is worked out at 1280x720 by anima.py and only
enlarged here; the clip is streamed frame by frame, as 4K frames would not fit in memory.
python3 -I -B tools/arte/menu/anima_4k.py <site-packages> <mask_1280.png>"""
import sys, subprocess
sys.path.insert(0, sys.argv[1])
import numpy as np
from PIL import Image, ImageFilter

W, H, FPS, FADE = 3840, 2160, 24, 8
CLIP = 'art_src/menu/anima_titolo_4k.mp4'
OUT = 'assets/ui/menu/'

Image.open('art_src/menu/sfondo_titolo_4k.png').convert('RGB').resize((W, H), Image.LANCZOS).save(OUT + 'sfondo.png')
m = Image.open(sys.argv[2]).convert('L').resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3))
m.save(OUT + 'anima_maschera.png')


def frames():
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', CLIP, '-vf', f'fps={FPS},scale={W}:{H}:flags=lanczos',
                          '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], stdout=subprocess.PIPE)
    size = W * H * 3
    while True:
        b = p.stdout.read(size)
        if len(b) < size:
            break
        yield np.frombuffer(b, np.uint8).reshape(H, W, 3)
    p.wait()


n = int(subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v', '-count_frames', '-show_entries',
        'stream=nb_read_frames', '-of', 'csv=p=0', CLIP], capture_output=True, text=True).stdout.strip())
n -= 1                      # the last frame repeats the first
L = n - FADE
tail = [f.copy() for i, f in enumerate(frames()) if L <= i < n]
enc = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS),
                        '-i', '-', '-an', '-c:v', 'libtheora', '-q:v', '8', '-g', str(L), OUT + 'anima.ogv'], stdin=subprocess.PIPE)
for i, f in enumerate(frames()):
    if i >= L:
        break
    if i < FADE:
        t = (i + 0.5) / FADE
        f = (tail[i].astype(np.float32) * (1 - t) + f.astype(np.float32) * t).astype(np.uint8)
    enc.stdin.write(f.tobytes())
enc.stdin.close()
enc.wait()
print('frames', n, 'loop', L)

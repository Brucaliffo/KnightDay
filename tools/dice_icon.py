"""The counter icon of the Keeper's Judgement (assets/ui/negozio/dadi.png): three of the dice
tiles fanned out (Dominio, Custode, Morte), with a soft shadow under each.
python3 -I tools/dice_icon.py <site-packages> <dadi folder> <out.png>"""
import sys
sys.path.insert(0, sys.argv[1])
from PIL import Image, ImageFilter

src, out = sys.argv[2], sys.argv[3]
S = 256
canvas = Image.new('RGBA', (S, S), (0, 0, 0, 0))
# (face, size, angle, centre): back tiles first
for face, size, angle, (cx, cy) in [(3, 118, 16, (76, 120)), (5, 118, -14, (180, 122)), (4, 132, 0, (128, 150))]:
    t = Image.open(f'{src}/{face}.png').convert('RGBA').resize((size, size), Image.LANCZOS)
    t = t.rotate(angle, resample=Image.BICUBIC, expand=True)
    shadow = Image.new('RGBA', t.size, (0, 0, 0, 0))
    shadow.putalpha(t.getchannel('A').point(lambda a: int(a * 0.55)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(6))
    x, y = cx - t.width // 2, cy - t.height // 2
    canvas.alpha_composite(shadow, (x + 5, y + 8))
    canvas.alpha_composite(t, (x, y))
canvas.save(out)

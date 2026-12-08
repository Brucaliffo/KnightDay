#!/usr/bin/env python3
"""Cuts the arena HUD's art (scripts/hud.gd) out of its green sheets in art_src/ui/hud/:

  sigilli.png     2x2 wax seals, one per house: tower, serpent / raven, stag
                  -> assets/ui/hud/sigillo_<house>.png
  pennellate.png  two brush strokes, red over ochre
                  -> assets/ui/hud/pennellata_vita.png, pennellata_stamina.png

    python3 -P tools/hud_pennellate.py
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(GAME, "art_src/ui/hud")
DST = os.path.join(GAME, "assets/ui/hud")
KEY = os.path.join(GAME, "tools/chroma_key.py")
SEALS = [["de_ferrai", "malaspina"], ["roccabruna", "valdieri"]]   # as on the sheet
SEAL_PX = 256        # stored size (drawn at about a third of it)
STROKE_W = 1024      # stored width of a stroke


def cut(img: Image.Image, out: str, pad: int = 6) -> Image.Image:
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "in.png")
        img.save(src)
        subprocess.run([sys.executable, "-P", KEY, src, out, "--pad", str(pad)], check=True)
    return Image.open(out)


def main() -> None:
    os.makedirs(DST, exist_ok=True)
    sheet = Image.open(os.path.join(SRC, "sigilli.png")).convert("RGB")
    w, h = sheet.size
    for r, row in enumerate(SEALS):
        for c, house in enumerate(row):
            out = os.path.join(DST, f"sigillo_{house}.png")
            im = cut(sheet.crop((c * w // 2, r * h // 2, (c + 1) * w // 2, (r + 1) * h // 2)), out)
            im.thumbnail((SEAL_PX, SEAL_PX), Image.LANCZOS)
            im.save(out)
            print(out, im.size)
    sheet = Image.open(os.path.join(SRC, "pennellate.png")).convert("RGB")
    w, h = sheet.size
    mid = int(h * 0.57)   # between the red stroke and the ochre one
    for name, box in [("vita", (0, 0, w, mid)), ("stamina", (0, mid, w, h))]:
        out = os.path.join(DST, f"pennellata_{name}.png")
        im = cut(sheet.crop(box), out, pad=2)
        im = im.resize((STROKE_W, round(im.height * STROKE_W / im.width)), Image.LANCZOS)
        im.save(out)
        print(out, im.size)


if __name__ == "__main__":
    main()

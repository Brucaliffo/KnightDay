#!/usr/bin/env python3
"""The alley of the Castellano, opened in the castle courtyard's back wall (between forge and stable).

The OpenAI image edit repaints only a masked window of a crop of the courtyard; the result is pasted
back into assets/village/cortile_castello/full.png inside a soft-edged mask, so the rest of the
painting (and the front pieces cut from it: muro.png, pozzo.png, the clip's mask) stays as it was.
The courtyard before is kept in art_src/castellano/cortile_prima.png (the script always starts from it).

Usage (from the project folder):  python3 -P tools/arte/castellano/vicolo.py [--extra "..."]
"""
import argparse
import base64
import io
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
import gen_images as G  # noqa: E402

FULL = "assets/village/cortile_castello/full.png"
BEFORE = "art_src/castellano/cortile_prima.png"
OUT = "art_src/castellano/cortile_vicolo.png"
CROP = (440, 0, 840, 267)          # in the 1280x720 courtyard: 3:2, sent as 1536x1024
WINDOW = (565, 30, 715, 214)       # what may change (courtyard pixels): the wall between the two roofs
PROMPT = ("Edit only the transparent area. Keep the exact same painting style, light, stone texture and perspective as the "
          "rest of the image (dark medieval fantasy, hand-painted, seen from above at 3/4). In the middle of the stone wall "
          "between the two buildings, paint a tall open stone archway, as wide as a door and a half, that leads into a narrow dark "
          "alley going back between high walls; inside the alley, a few steps up, a warm torch on the wall and the glimpse of a "
          "wooden weapon rack. An iron lantern hangs at the top of the arch. The cobbles of the square continue into the archway. "
          "Keep the red banner above the arch if there is room. No people, no text.")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--extra", default="")
    a = ap.parse_args()
    os.makedirs("art_src/castellano", exist_ok=True)
    if not os.path.exists(BEFORE):
        shutil.copy(FULL, BEFORE)
    court = Image.open(BEFORE).convert("RGB")
    crop = court.crop(CROP)
    big = crop.resize((1536, 1024), Image.LANCZOS)
    k = 1536 / (CROP[2] - CROP[0])
    win = [(WINDOW[0] - CROP[0]) * k, (WINDOW[1] - CROP[1]) * k, (WINDOW[2] - CROP[0]) * k, (WINDOW[3] - CROP[1]) * k]
    mask = Image.new("RGBA", big.size, (0, 0, 0, 255))
    ImageDraw.Draw(mask).rectangle(win, fill=(0, 0, 0, 0))   # transparent: to repaint
    def png(im: Image.Image) -> bytes:
        b = io.BytesIO()
        im.save(b, "PNG")
        return b.getvalue()
    res = G._post_multipart("/images/edits", {"model": G.DEFAULT_MODEL, "prompt": PROMPT + ("\n" + a.extra if a.extra else ""),
                                              "size": "1536x1024", "quality": "high", "n": "1"},
                            [("image[]", "cortile.png", png(big.convert("RGBA")), "image/png"),
                             ("mask", "mask.png", png(mask), "image/png")], G.api_key())
    edited = Image.open(io.BytesIO(base64.b64decode(res["data"][0]["b64_json"]))).convert("RGB")
    edited.save("art_src/castellano/vicolo_edit_raw.png")
    small = edited.resize(crop.size, Image.LANCZOS)
    # Back into the courtyard, inside the window only, its edge feathered over a few pixels.
    soft = Image.new("L", court.size, 0)
    ImageDraw.Draw(soft).rectangle((WINDOW[0] + 3, WINDOW[1] + 3, WINDOW[2] - 3, WINDOW[3] - 3), fill=255)
    soft = soft.filter(ImageFilter.GaussianBlur(3))
    layer = court.copy()
    layer.paste(small, CROP[:2])
    out = Image.composite(layer, court, soft)
    out.save(OUT)
    out.save(FULL)
    out.crop(CROP).resize((800, 534)).save("art_src/castellano/vicolo_anteprima.png")
    print("ok:", FULL, "(anteprima art_src/castellano/vicolo_anteprima.png)")


if __name__ == "__main__":
    main()

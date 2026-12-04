"""The Red Dragon's far front leg (docs/prompt/mostri/drago/clip.prompt.md).

Its picture (A5_un_terzo) shows only the near front leg; seen from the side the other one should
show behind it. This draws it in every frame of its clips: a darker copy of the near leg (it is in
the shadow of the body), shifted forward and drawn behind the dragon, its top slanting back and
melting into the shadow under the belly.

    python3 -P tools/drago_zampa.py                     every clip in assets/characters/monsters/drago
    python3 -P tools/drago_zampa.py IN.png OUT.png X Y  one picture (Kling's first frame on green),
                                                        X Y = where the near leg stands in it

Each clip done gets "far_leg" in its anim.json and is skipped after that: doing it twice would add a
third leg. A clip made later from a picture that already has both legs needs nothing.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

DIR = "assets/characters/monsters/drago"
CLIPS = ["guardia", "attacco", "attacco_forte", "colpito", "difesa", "morte"]
SHIFT = 100.0        # px forward (the clips face right)
DARK = 0.5           # in the shadow of the body
GREEN = (0, 255, 0)


def far_leg(im: Image.Image, ax: float, ay: float, dx: float = SHIFT) -> Image.Image:
    """The frame with the far leg drawn behind it. ax, ay: where the near leg stands (the anchor)."""
    W, H = im.size
    a = np.array(im.convert("RGBA")).astype(np.float32)
    leg = a.copy()
    ys = np.arange(H)[:, None]
    xs = np.arange(W)[None, :]
    # The leg only: above the foot it is narrow (no chest), the foot reaches forward with its
    # talons; above the shin its front edge slants back under the body.
    foot = np.clip((ys - (ay - 85)) / 30.0, 0, 1)
    right = ax - 5 + foot * 175 - np.clip((ay - 130) - ys, 0, None) * 0.7
    m = np.clip((ys - (ay - 215)) / 40.0, 0, 1) * np.clip((right - xs) / 6.0, 0, 1) \
        * np.clip((xs - (ax - 180)) / 20.0, 0, 1)
    # Its top melts into the shadow under the belly instead of ending on a line.
    shade = np.clip((ys - (ay - 215)) / 80.0, 0, 1)
    leg[:, :, :3] *= (0.35 + 0.65 * shade)[:, :, None] * DARK
    leg[:, :, 0] *= 0.92                       # duller in the shade
    leg[:, :, 3] *= m
    leg[:, :, 3] = np.where(leg[:, :, 3] > 150, leg[:, :, 3], 0)   # only the solid leg, no halo
    L = Image.fromarray(leg.clip(0, 255).astype(np.uint8))
    out = Image.new("RGBA", (W, H))
    out.alpha_composite(L, (int(dx), 0))
    out.alpha_composite(Image.fromarray(a.astype(np.uint8)))
    return out


def clips() -> None:
    for c in CLIPS:
        meta_path = os.path.join(DIR, c, "anim.json")
        raw = open(meta_path).read()
        meta = json.loads(raw)
        if "far_leg" in meta:
            print(f"{c}: already has it")
            continue
        ax, ay = meta["anchor"]
        for i in range(int(meta["frames"])):
            p = os.path.join(DIR, c, "%03d.png" % i)
            far_leg(Image.open(p), ax, ay).save(p)
        meta["far_leg"] = SHIFT
        indent = 1 if '\n "' in raw else (2 if '\n  "' in raw else None)
        open(meta_path, "w").write(json.dumps(meta, indent=indent) + ("\n" if raw.endswith("\n") else ""))
        print(f"{c}: {meta['frames']} frames")


def picture(src: str, dst: str, ax: float, ay: float) -> None:
    """A picture on green: the dragon cut out, its far leg added, back on the same green."""
    a = np.array(Image.open(src).convert("RGB")).astype(int)
    fg = ~((a[:, :, 1] > 180) & (a[:, :, 0] < 120) & (a[:, :, 2] < 120))
    rgba = np.dstack([a, np.where(fg, 255, 0)]).astype(np.uint8)
    out = far_leg(Image.fromarray(rgba), ax, ay)
    bg = Image.new("RGBA", out.size, GREEN + (255,))
    bg.alpha_composite(out)
    bg.convert("RGB").save(dst)


if __name__ == "__main__":
    if len(sys.argv) == 5:
        picture(sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]))
    else:
        clips()

"""Finisher start frames with the one-handed knight kneeling, weapon and shield gone (one film
serves sword, axe and mace). Same layout as tools/arte/knight/robusto/finish_inizio.py: the knight
stands where the game draws his sprite, at the size of his own stored frames.

    python3 -P tools/arte/armi/finish_inizio.py <monster> [<monster> ...]
    -> art_src/mostri/<monster>/finish_1mano_inizio_16x9.png
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import video_to_sprites as v  # noqa: E402

GROUND = 650
# monster: (x of its anchor, its height share, its shift, knight distance[, scale]) as for the Robusto
P = {'melmoide': (470, 265/300, 44, 118+120-36), 'annegato': (430, 260/300, 20, 118+150-36),
     'troll': (520, 340/300, 26, 118+182-36, 1.25), 'guardiano': (430, 330/300, 7, 118+159-36),
     'spettro': (430, 250/300, 44, 118+128-36), 'cavaliere_caduto': (430, 255/300, 11, 118+135-36),
     'lupo_mannaro': (430, 260/300, 21, 118+122-36), 'cornuto': (470, 360/300, 5, 118+158-36, 1.35),
     'testimone': (430, 370/300, 19, 118+84-36, 1.35), 'testimone_lontano': (400, 370/300, 19, 118+84-36+200, 1.35)}
# the Testimone's art is in art_src/mostri/guardiano_finale; from afar: its film from 200 farther (exec_b)
DIRS = {'testimone': 'guardiano_finale', 'testimone_lontano': 'guardiano_finale'}
OUTS = {'testimone_lontano': 'finish_1mano_lontano_inizio_16x9.png'}
SET = ROOT / "assets/characters/knight_spada/ferito"
SRC = ROOT / "art_src/armi/spada_scudo/inginocchio_16x9.png"


def body_only(rgba):
    """The kneeling body: the biggest opaque piece (the dropped sword and shield lie apart)."""
    a = rgba[..., 3] > 40
    lab, n = nd.label(nd.binary_closing(a, iterations=2))
    sizes = nd.sum(a, lab, range(1, n + 1))
    keep = nd.binary_dilation(lab == 1 + int(np.argmax(sizes)), iterations=3) & a
    # The blade lies flat against the knee: near the ground, thin things go (the legs are thick).
    ys = np.nonzero(keep.any(1))[0]
    low = np.zeros_like(keep)
    low[ys.max() - int(0.12 * (ys.max() - ys.min())):] = True
    thick = nd.binary_opening(keep, structure=np.ones((13, 13)))
    lab2, n2 = nd.label(thick | (keep & ~low))
    sizes2 = nd.sum(keep, lab2, range(1, n2 + 1))
    main = lab2 == 1 + int(np.argmax(sizes2))
    keep = keep & (~low | nd.binary_dilation(main & low, iterations=6))
    lab3, n3 = nd.label(keep)   # the blade's tip, cut off from the rest, would stay as a stick
    keep = lab3 == 1 + int(np.argmax(nd.sum(keep, lab3, range(1, n3 + 1))))
    keep = nd.binary_dilation(keep, iterations=2)
    out = rgba.copy()
    out[..., 3] = np.where(keep, out[..., 3], 0)
    return out


def box(rgba):
    a = rgba[..., 3] > 128
    ys, xs = np.nonzero(a)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def blue_cloth(rgba):
    """Pale cloth and plume painted blue, as the game's shader finds them (knight_tint.gdshader
    "cloth" and "pale"): the finisher gives blue the player's colour for the whole film."""
    k = rgba.astype(np.float32) / 255
    c = k[..., :3]
    mx, mn = c.max(2), c.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    ss = lambda e0, e1, x: np.clip((x - e0) / (e1 - e0), 0, 1) ** 2 * (3 - 2 * np.clip((x - e0) / (e1 - e0), 0, 1))
    light_warm = ss(.40, .60, mx) * ss(.02, .07, c[..., 0] - c[..., 2])
    cloth = light_warm * (1 - ss(.42, .58, sat)) * ss(.065, .115, c[..., 1] - c[..., 2])
    w = np.clip(nd.gaussian_filter(cloth, .8) * 1.2, 0, 1) * (k[..., 3] > .5)
    lum = (c * [.3, .59, .11]).sum(2)
    blue = np.clip(lum[..., None] * np.array([0x3b, 0x6e, 0xa8]) / 255 * 1.6, 0, 1)
    k[..., :3] = c + (blue - c) * (w * .95)[..., None]
    return (k * 255).clip(0, 255).astype(np.uint8)


def knight():
    """The film knight (facing right) and where his sprite anchor sits on it, at stored scale."""
    meta = json.loads((SET / "anim.json").read_text())
    stored = body_only(np.asarray(Image.open(SET / f"{meta['frames'] - 1:03d}.png").convert("RGBA")))
    sx0, sy0, sx1, sy1 = box(stored)
    src = np.asarray(Image.open(SRC).convert("RGB"))
    film = body_only(v.drop_specks(v.key(src, v.background_green(src))))
    fx0, fy0, fx1, fy1 = box(film)
    k = (sy1 - sy0) / (fy1 - fy0)                 # video px -> stored px
    ax, ay = meta["anchor"]
    # the stored anchor, in video pixels of the source frame
    anchor = (fx0 + (ax - sx0) / k, fy0 + (ay - sy0) / k)
    return blue_cloth(film), anchor, k


def main():
    film, (ax, ay), k = knight()
    kim = Image.fromarray(film, "RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    ax = kim.width - ax
    for mon in sys.argv[1:]:
        mx, mk, shift, dist = P[mon][:4]
        s = P[mon][4] if len(P[mon]) > 4 else 1.6
        folder = DIRS.get(mon, mon)
        src = np.asarray(Image.open(ROOT / f"art_src/mostri/{folder}/inizio_16x9.png").convert("RGB"))
        m = v.drop_specks(v.key(src, v.background_green(src)))
        max_, may, h = v.feet_anchor(m, 0.1)
        out = Image.new("RGBA", (1280, 720), (0, 255, 0, 255))

        def put(im, anchor, scale, x):
            im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
            out.alpha_composite(im, (round(x - anchor[0] * scale), round(GROUND - anchor[1] * scale)))
        put(Image.fromarray(m, "RGBA"), (max_, may), 300 / h * mk * s, mx - shift * mk * s)
        ks = k * 0.8 * s          # video -> stored * stored -> screen * screen -> film
        put(kim, (ax, ay), ks, mx + dist * s)
        dst = ROOT / f"art_src/mostri/{folder}/" / OUTS.get(mon, "finish_1mano_inizio_16x9.png")
        out.convert("RGB").save(dst)
        print(mon, "knight x", mx + dist * s, "scale", round(ks, 3),
              "--place", round(mx - shift * mk * s, 2), GROUND, round(1 / (mk * s), 4))


if __name__ == "__main__":
    main()

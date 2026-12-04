#!/usr/bin/env python3
"""Cut the painted knight into cutout-animation parts and make 4 colour variants.

Usage:  python3 -P tools/cut_knight.py [--preview out.png]

Inputs (already keyed with tools/chroma_key.py):
  art_src/knight/knight.png   side view, facing right
  art_src/sword/sword.png     horizontal, point right
  art_src/shield/shield.png   front view, white face
Output: assets/characters/knight/  part PNGs + rig.json (pivots, in game pixels at scale 1)

All polygon coordinates below are in knight.png pixels (489x1478). If the source art is
replaced, these coordinates must be re-measured on a grid overlay.
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw

SRC = "art_src"
OUT = "assets/characters/knight"
EXPORT_SCALE = 0.4            # parts are stored at 40% of the source (knight ~590 px tall)
FEET = (245.0, 1470.0)        # ground contact point, origin of the rig

# Player colours (match knight_view.gd PALETTE): blue, red, green, purple
TINTS = [(0.36, 0.52, 0.80), (0.80, 0.30, 0.27), (0.38, 0.62, 0.36), (0.55, 0.42, 0.74)]

HEAD = [(40, 0), (420, 0), (420, 300), (340, 318), (250, 318), (200, 300), (40, 300)]
ARM = [(160, 468), (296, 468), (296, 560), (290, 700), (300, 760), (304, 836), (186, 840),
       (148, 766), (112, 645), (112, 560)]
NEAR_LEG = [(100, 985), (300, 985), (302, 1075), (250, 1100), (248, 1288), (305, 1318),
            (310, 1478), (90, 1478)]
# Tabard area, avoiding the shoulder plate (top left) and the far arm (right, y 620-840).
TABARD = [(318, 340), (430, 350), (430, 620), (398, 620), (398, 845), (430, 845), (430, 1070),
          (110, 1070), (110, 780), (300, 780), (300, 560), (318, 560)]
PLUME = [(40, 0), (310, 0), (310, 130), (250, 280), (40, 280)]
LEG_TOP = 985

PIVOTS = {                     # rotation centres, knight.png pixels
    "neck": (268, 305),
    "plume": (272, 138),       # crest tube on top of the helm
    "shoulder": (236, 482),
    "elbow": (185, 575),       # rivet of the elbow plate
    "hand": (246, 796),        # where the sword grip sits
    "hips": (250, 1000),       # torso leans around this point
    "hip_near": (205, 1000),
    "knee_near": (215, 1045),  # centre of the knee plate
    "hip_far": (290, 1000),
    "knee_far": (280, 1080),
    "shield_hold": (425, 735), # far-arm fist
}
ELBOW_CUT = 550                # upper arm above, forearm (with the elbow plate) below
KNEE_CUT_NEAR = 1040
KNEE_CUT_FAR = 1075
PLUME_CUT_Y = 132              # plume above this, or left of PLUME_CUT_X
PLUME_CUT_X = 200
SWORD_GRIP = (190, 184)        # in sword.png pixels
SWORD_LENGTH = 0.62            # sword length as a fraction of the knight's height
SHIELD_HEIGHT = 0.36           # shield height as a fraction of the knight's height


def poly_mask(size, pts):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return np.asarray(m) > 0


def hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    return s, mx / 255.0


def cloth_mask(rgb, alpha, v_lo=0.45, s_hi=0.42):
    """Light, low-saturation pixels: the white tabard, plume and shield paint."""
    s, v = hsv(rgb)
    m = np.clip((v - v_lo) / 0.2, 0, 1) * np.clip((s_hi - s) / 0.15, 0, 1)
    return m * (alpha > 0)


def tint(rgba, mask, color):
    out = rgba.astype(np.float32).copy()
    lum = (0.3 * out[..., 0] + 0.59 * out[..., 1] + 0.11 * out[..., 2]) / 255.0
    tinted = np.stack([np.clip(lum * c * 1.35, 0, 1) * 255 for c in color], -1)
    k = (mask * 0.9)[..., None]
    out[..., :3] = out[..., :3] * (1 - k) + tinted * k
    return out.clip(0, 255).astype(np.uint8)


def crop_save(rgba, name, scale):
    a = rgba[..., 3]
    ys, xs = np.nonzero(a > 8)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    part = Image.fromarray(rgba[y0:y1, x0:x1], "RGBA")
    w, h = max(1, round(part.width * scale)), max(1, round(part.height * scale))
    part.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    return [float(x0), float(y0)]


def main(preview):
    os.makedirs(OUT, exist_ok=True)
    k = np.asarray(Image.open(f"{SRC}/knight/knight.png").convert("RGBA")).copy()
    H, W = k.shape[:2]
    size = (W, H)
    alpha = k[..., 3]
    rgb = k[..., :3].astype(np.float32)
    ys, xs = np.mgrid[0:H, 0:W]
    opaque = alpha > 8

    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    red = (r > 70) & (r > g * 1.35) & (r > b * 1.35)
    s_all, v_all = hsv(rgb)
    # Warm cream cloth vs neutral steel: the tabard is clearly redder than it is blue.
    cream = (r - b > 18) & (v_all > 0.45) & (s_all < 0.5)
    head = poly_mask(size, HEAD) & opaque & ~red
    arm = poly_mask(size, ARM) & opaque & ~head & ~red & ~(cream & poly_mask(size, TABARD))
    cape = red & opaque & ~head & ~arm & (xs < 330) & (ys < LEG_TOP)
    near_poly = poly_mask(size, NEAR_LEG)
    # Bottom of the tabard (light cloth) hangs over the legs: it belongs to the torso.
    tabard_hem = poly_mask(size, TABARD) & (ys < 1070) & ~near_poly & (s_all < 0.5) & (v_all > 0.35)
    legs = (ys >= LEG_TOP) & opaque & ~cape & ~tabard_hem
    near_leg = legs & near_poly
    far_leg = legs & ~near_leg
    torso = opaque & ~head & ~arm & ~cape & ~legs

    def layer(mask):
        out = k.copy()
        out[..., 3] = np.where(mask, alpha, 0)
        return out

    # Fill what the arm used to cover, so a raised arm doesn't reveal a hole:
    # the torso borrows the tabard to its right, the cape borrows cape to its left.
    torso_l = layer(torso)
    hole = poly_mask(size, ARM) & (ys >= 470) & (ys < 990)
    src_x = np.clip(xs + 128, 0, W - 1)
    fill_torso = hole & (xs >= 150) & (alpha[ys, src_x] > 8)
    torso_l[fill_torso] = k[ys[fill_torso], src_x[fill_torso]]
    torso_l[fill_torso, :3] = (torso_l[fill_torso, :3] * 0.82).astype(np.uint8)  # it is in shadow
    cape_l = layer(cape)
    cx = np.clip(xs - 45, 0, W - 1)
    fill_cape = hole & (xs < 175) & red[ys, cx] & (alpha[ys, cx] > 8)
    cape_l[fill_cape] = k[ys[fill_cape], cx[fill_cape]]

    s = EXPORT_SCALE
    rig = {"scale": s, "feet": FEET, "height": float(H), "parts": {}, "pivots": PIVOTS}
    rig["parts"]["cape"] = crop_save(cape_l, "cape", s)
    # Limbs are split at the joints; the lower piece keeps the joint plate, so it covers the seam.
    rig["parts"]["thigh_far"] = crop_save(layer(far_leg & (ys < KNEE_CUT_FAR)), "thigh_far", s)
    rig["parts"]["shin_far"] = crop_save(layer(far_leg & (ys >= KNEE_CUT_FAR)), "shin_far", s)
    rig["parts"]["thigh_near"] = crop_save(layer(near_leg & (ys < KNEE_CUT_NEAR)), "thigh_near", s)
    rig["parts"]["shin_near"] = crop_save(layer(near_leg & (ys >= KNEE_CUT_NEAR)), "shin_near", s)
    rig["parts"]["upper_arm"] = crop_save(layer(arm & (ys < ELBOW_CUT)), "upper_arm", s)
    rig["parts"]["forearm"] = crop_save(layer(arm & (ys >= ELBOW_CUT)), "forearm", s)

    tab = poly_mask(size, TABARD)
    # The tabard is shaded a lot: accept darker, slightly warmer pixels than for the plume.
    torso_tint = cloth_mask(torso_l[..., :3].astype(np.float32), torso_l[..., 3], 0.28, 0.55) \
        * (tab | fill_torso)
    plume_m = head & ((ys < PLUME_CUT_Y) | (xs < PLUME_CUT_X))
    rig["parts"]["head"] = crop_save(layer(head & ~plume_m), "head", s)
    plume_l = layer(plume_m)
    plume_tint = cloth_mask(plume_l[..., :3].astype(np.float32), plume_l[..., 3])

    sh = np.asarray(Image.open(f"{SRC}/shield/shield.png").convert("RGBA")).copy()
    sh_tint = cloth_mask(sh[..., :3].astype(np.float32), sh[..., 3])
    sw = np.asarray(Image.open(f"{SRC}/sword/sword.png").convert("RGBA")).copy()

    # Sword and shield are stored at the size they have next to the exported knight.
    sword_scale = SWORD_LENGTH * H * s / sw.shape[1]
    shield_scale = SHIELD_HEIGHT * H * s / sh.shape[0]
    Image.fromarray(sw, "RGBA").resize((round(sw.shape[1] * sword_scale), round(sw.shape[0] * sword_scale)),
                                       Image.LANCZOS).save(os.path.join(OUT, "sword.png"))
    rig["sword"] = {"grip": [SWORD_GRIP[0] * sword_scale, SWORD_GRIP[1] * sword_scale]}
    for i, c in enumerate(TINTS):
        rig["parts"]["torso"] = crop_save(tint(torso_l, torso_tint, c), f"torso_{i}", s)
        rig["parts"]["plume"] = crop_save(tint(plume_l, plume_tint, c), f"plume_{i}", s)
        Image.fromarray(tint(sh, sh_tint, c), "RGBA").resize(
            (round(sh.shape[1] * shield_scale), round(sh.shape[0] * shield_scale)), Image.LANCZOS
        ).save(os.path.join(OUT, f"shield_{i}.png"))
    with open(os.path.join(OUT, "rig.json"), "w") as f:
        json.dump(rig, f, indent=1)
    print("parts written to", OUT)

    if preview:
        names = ["cape", "thigh_near", "shin_near", "shin_far", "torso_0", "head", "plume_1",
                 "upper_arm", "forearm", "sword", "shield_2"]
        imgs = [Image.open(os.path.join(OUT, n + ".png")) for n in names]
        cell = 240
        sheet = Image.new("RGBA", (cell * 6, cell * 2), (60, 50, 45, 255))
        for i, im in enumerate(imgs):
            t = im.copy()
            t.thumbnail((cell - 10, cell - 10))
            sheet.alpha_composite(t, ((i % 6) * cell + 5, (i // 6) * cell + 5))
        sheet.save(preview)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview")
    main(ap.parse_args().preview)

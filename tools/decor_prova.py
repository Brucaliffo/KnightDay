#!/usr/bin/env python3
"""Trial (MAP_PROVA=ab, world_view.gd): the map's props repainted so they sit in the map's light.

Each prop was generated on its own: its own light, pure white snow, neon moss and a crisp
"AI crunch" of detail. Here, from assets/map/decor/<zona>_<n>.png to assets/map/decor_prova/:

  1. one sun: the side of the shape facing the upper left (where the map's light comes from) is lit,
     the far side and the bottom go into shade (the shape's own outline gives the normals);
  2. calmer colour: highlights compressed (no glowing snow), yellow-greens desaturated, a little
     greyer and darker overall, as the ground under them;
  3. brush strokes: a Kuwahara filter (the arenas' own, dipingi_sfondi.py) turns the pixel detail
     into dabs of paint, on the prop alone (its see-through surround is filled with its own edge
     colour first, so the outline does not smear grey).

    python3 -P tools/decor_prova.py monti
    python3 -P tools/decor_prova.py --foglio art_src/map/decor_monti_2.png monti 8
        a new sheet (4x2, transparent background) cut and repainted into monti_8 ... monti_15
    python3 -P tools/decor_prova.py --foglio art_src/map/decor_foresta_2.png foresta 8 150
        the same, cutting harder where the foliage has a pale haze round it
    python3 -P tools/decor_prova.py --edifici
        castles, outposts, the town, the Observatory and the lairs (assets/map/markers/) brushed the
        same way into assets/map/markers_prova/: the dabs sized to look as big on screen as the
        props' (a building's picture is drawn smaller than a prop's), their light and colour kept
    python3 -P tools/decor_prova.py --terreno
        the four tileable terrains (assets/map/terreno_<zona>.png) brushed more lightly than the props
        into assets/map/terreno_prova/, still tiling (painted as a 3x3 of copies, the middle kept)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

SUN = np.array([-0.55, -0.83])   # towards the light, image space (x right, y down)
LIGHT = 0.28        # lit side brighter / far side darker by this much
BOTTOM = 0.25       # the lower part of the prop darker by this much
KNEE, SLOPE = 0.62, 0.35
SAT = 0.8
SAT_YELLOW = 0.55
GRADE = 0.9
BRUSH_R = 4         # dab radius, px (the props are 300-450 px tall)
BRUSH_MIX = 0.75


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


# Markers brushed (width on the map in world units, as world_view.gd MARKERS). A prop's picture is
# drawn at about 0.6 world units per pixel, with BRUSH_R dabs: the same dab on screen is
# BRUSH_R * 0.6 / (width / picture width) pixels of the building's picture.
EDIFICI = {"castello": 430, "castello_palude": 442, "castello_rovine": 437, "castello_foresta": 446,
           "castello_monti": 409, "citta": 600, "osservatorio": 540, "avamposto_1": 480, "avamposto_2": 540,
           "tana_palude": 400, "tana_rovine": 400, "tana_foresta": 400, "tana_monti": 400}
EDIFICI_MIX = 0.7


def brush_building(img, width):
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    r = max(2, round(BRUSH_R * 0.6 * img.width / width))
    rgb = rgb * (1 - EDIFICI_MIX) + brush(rgb, al, r) * EDIFICI_MIX
    L = lum(rgb)
    L2 = np.where(L > KNEE + 0.1, KNEE + 0.1 + (L - KNEE - 0.1) * 0.5, L)   # a gentler knee: lit windows stay lit
    rgb = rgb * (L2 / np.maximum(L, 1e-4))[..., None]
    out = np.dstack([np.clip(rgb, 0, 1), al])
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA"), r


# The terrain: 1024 px per 720 world units (terrain.gdshader "tile"), a prop's dab is about 2.4
# world units: the same would be 3.4 px. Lighter than the props: smaller dabs, less of them.
TERRENO_R = 3
TERRENO_MIX = 0.5


# The ruins' sand is twice as bright and saturated as the forest floor and its cracked slabs read
# as a pattern: calmed towards the others (the props, not the ground, should catch the eye).
CALMA = {"rovine": {"light": 0.78, "sat": 0.7, "flat": 0.45}}


def calm(a, light, sat, flat):
    L = a.mean(-1, keepdims=True)
    big = np.stack([nd.gaussian_filter(L[..., 0], 6, mode="wrap")] * 3, -1)
    a = big + (a - big) * (1 - flat)              # the cracks and slab edges much fainter
    L = a.mean(-1, keepdims=True)
    a = L + (a - L) * sat
    return np.clip(a * light, 0, 1)


def brush_terrain(img, zone=""):
    from dipingi_sfondi import kuwahara
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    if zone in CALMA:
        a = calm(a, **CALMA[zone]).astype(np.float32)
    H, W = a.shape[:2]
    big = np.tile(a, (3, 3, 1))
    k = kuwahara(big, TERRENO_R)[H:2 * H, W:2 * W]
    out = a * (1 - TERRENO_MIX) + k * TERRENO_MIX
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


def brush(rgb, al, r=BRUSH_R):
    from dipingi_sfondi import kuwahara
    inside = al > 0.5
    if not inside.any():
        return rgb
    _, (iy, ix) = nd.distance_transform_edt(~inside, return_indices=True)
    filled = rgb[iy, ix]   # every pixel takes the colour of the nearest solid one
    return kuwahara(filled.astype(np.float32), r)


def repaint(img):
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    H, W = al.shape
    # Normals from the blurred outline: a rounded shape, lit from the upper left.
    s = max(H, W) / 14.0
    hgt = nd.gaussian_filter(al, s)
    gy, gx = np.gradient(hgt)
    n = np.stack([-gx, -gy], -1)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-4)
    slope = np.clip(np.hypot(gx, gy) / (np.hypot(gx, gy).max() + 1e-6) * 3, 0, 1)
    facing = (n @ -SUN) * slope          # +1 facing the light
    yy = np.mgrid[0:H, 0:W][0] / H
    shade = 1.0 + LIGHT * facing - BOTTOM * np.clip((yy - 0.55) / 0.45, 0, 1)
    rgb = rgb * (1 - BRUSH_MIX) + brush(rgb, al) * BRUSH_MIX
    rgb = rgb * shade[..., None]
    L = lum(rgb)
    L2 = np.where(L > KNEE, KNEE + (L - KNEE) * SLOPE, L)
    rgb = rgb * (L2 / np.maximum(L, 1e-4))[..., None]
    yellow = np.clip((np.minimum(rgb[..., 0], rgb[..., 1]) - rgb[..., 2]) * 4.0, 0, 1)
    k = (SAT + (SAT_YELLOW - SAT) * yellow)[..., None]
    L = lum(rgb)[..., None]
    rgb = (L + (rgb - L) * k) * GRADE
    out = np.dstack([np.clip(rgb, 0, 1), al])
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")


def cut(sheet, cols=4, rows=2, low=25):
    """The props of a 4x2 sheet with a transparent background: each cell cropped to its prop, the
    faint haze round it and stray specks left out."""
    a = np.asarray(Image.open(sheet).convert("RGBA")).copy()
    H, W = a.shape[:2]
    out = []
    for r in range(rows):
        for c in range(cols):
            cell = a[r * H // rows:(r + 1) * H // rows, c * W // cols:(c + 1) * W // cols].copy()
            al = cell[..., 3].astype(np.float32)
            solid = al > 60
            lab, n = nd.label(nd.binary_dilation(solid, iterations=4))
            if n == 0:
                continue
            sizes = nd.sum(solid, lab, range(1, n + 1))
            keep = lab == (1 + int(np.argmax(sizes)))
            for i, sz in enumerate(sizes, 1):   # other big bits of the same prop (stones round it)
                if sz > sizes.max() * 0.02:
                    keep |= lab == i
            al = np.where(keep, np.clip((al - low) / (225 - low) * 255, 0, 255), 0)
            if low > 25:   # a pale haze round the foliage: greyish light pixels near the outline go
                rgb = cell[..., :3].astype(np.float32) / 255.0
                mx, mn = rgb.max(-1), rgb.min(-1)
                sat = (mx - mn) / np.maximum(mx, 1e-3)
                for _ in range(3):   # peel it from the outside in
                    edge = nd.distance_transform_edt(al > 0) < 12
                    pale = edge & (sat < 0.32) & (mx > 0.42)
                    al = np.where(pale, 0, al)
                al = nd.median_filter(al, 3)
            cell[..., 3] = al.astype(np.uint8)
            ys, xs = np.where(al > 0)
            pad = 4
            cell = cell[max(0, ys.min() - pad):ys.max() + pad + 1, max(0, xs.min() - pad):xs.max() + pad + 1]
            out.append(Image.fromarray(cell, "RGBA"))
    return out


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--terreno":
        os.makedirs("assets/map/terreno_prova", exist_ok=True)
        for z in ["palude", "rovine", "foresta", "monti"]:
            brush_terrain(Image.open(f"assets/map/terreno_{z}.png"), z).save(f"assets/map/terreno_prova/{z}.png", optimize=True)
            print(f"assets/map/terreno_prova/{z}.png")
        return
    if len(sys.argv) > 1 and sys.argv[1] == "--edifici":
        os.makedirs("assets/map/markers_prova", exist_ok=True)
        for name, width in EDIFICI.items():
            out, r = brush_building(Image.open(f"assets/map/markers/{name}.png"), width)
            out.save(f"assets/map/markers_prova/{name}.png", optimize=True)
            print(f"assets/map/markers_prova/{name}.png  pennellata {r} px")
        return
    if len(sys.argv) > 1 and sys.argv[1] == "--foglio":
        sheet, zone, first = sys.argv[2], sys.argv[3], int(sys.argv[4])
        low = int(sys.argv[5]) if len(sys.argv) > 5 else 25   # higher: drops a pale haze round foliage
        os.makedirs("assets/map/decor_prova", exist_ok=True)
        for i, im in enumerate(cut(sheet, low=low)):
            path = f"assets/map/decor_prova/{zone}_{first + i}.png"
            repaint(im).save(path, optimize=True)
            print(path, im.size)
        return
    zones = sys.argv[1:] or ["monti"]
    os.makedirs("assets/map/decor_prova", exist_ok=True)
    for z in zones:
        i = 0
        while os.path.exists(f"assets/map/decor/{z}_{i}.png"):
            repaint(Image.open(f"assets/map/decor/{z}_{i}.png")).save(f"assets/map/decor_prova/{z}_{i}.png", optimize=True)
            print(f"assets/map/decor_prova/{z}_{i}.png")
            i += 1


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Proposes where the floor's grass grows in an arena painting: writes assets/backgrounds/<place>/erba.json
(read by scripts/arena_ground.gd). Fix the result by hand after looking at --preview.

    python3 -P tools/erba_posti.py rovine/2 tana_monti/1 --preview erba.jpg
    python3 -P tools/erba_posti.py all --preview erba.jpg       (skips paintings that already have one)

Where it looks, in screen pixels with the camera in the middle (the painting drawn 750 px tall,
bottom-anchored; the fighters walk from y 480 to 650):
  - along the back edge of the floor, where a wall, a column, a trunk or a bush stands on it
    (floor.png is opaque there above the horizon): the base of what stands there;
  - on the floor: in its cracks (rock) or its greener patches (earth), small, and never many in
    the middle where the fight is;
  - in the two front corners.
Which pieces where is by zone (ZONES below): big plants by the walls, small ones in the cracks,
mushrooms only near the walls in the lairs. --force rewrites a painting's erba.json.
"""
import argparse
import glob
import json
import os
import random

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

BG = "assets/backgrounds"
# zone -> (pieces by the walls, pieces on the floor, pieces in the corners, floor kind, leaves)
ZONES = {
    "foresta": (["ciuffo_alta", "ciuffo_felce", "ciuffo_erba", "ciuffo_fiori"], ["ciuffo_erba", "ciuffo_trifoglio", "ciuffo_fiori"],
                ["ciuffo_felce", "ciuffo_alta"], "earth", True),
    "palude": (["ciuffo_canne", "ciuffo_giunchi", "ciuffo_carice"], ["ciuffo_erba", "ciuffo_carice", "ciuffo_fiori"],
               ["ciuffo_canne", "ciuffo_giunchi"], "earth", True),
    "rovine": (["ciuffo_edera", "ciuffo_erbacce", "ciuffo_cardo", "ciuffo_erba"], ["ciuffo_erbacce", "ciuffo_erba", "ciuffo_tarassaco"],
               ["ciuffo_cardo", "ciuffo_erba"], "rock", True),
    "monti": (["ciuffo_secco", "ciuffo_erba", "ciuffo_cardo"], ["ciuffo_brina", "ciuffo_genziana", "ciuffo_erba"],
              ["ciuffo_secco", "ciuffo_cardo"], "rock", True),
    "osservatorio": (["ciuffo_edera", "ciuffo_felce", "ciuffo_erbacce"], ["ciuffo_erbacce", "ciuffo_erba", "ciuffo_fiori"],
                     ["ciuffo_felce", "ciuffo_erba"], "rock", True),
    "tana": (["fungo_bianchi", "fungo_alti", "ciuffo_muschio"], ["ciuffo_muschio"],
             ["ciuffo_secca", "ciuffo_morta", "fungo_bianchi"], "rock", False),
}
# Lairs of a zone that do not suit the rest: no cave mushrooms on the ice of the mountain lairs.
LAIRS = {
    "tana_monti": (["ciuffo_secca", "ciuffo_morta", "ciuffo_muschio"], ["ciuffo_muschio"],
                   ["ciuffo_secca", "ciuffo_morta"], "rock", False),
}
SIZE = {"wall": (34, 60), "floor": (20, 30), "corner": (38, 56)}   # px tall
SMALL = {"tana": 0.8, "rovine": 0.9, "osservatorio": 0.9}   # stone: smaller plants


def zone_of(place: str) -> str:
    base = place.split("/")[0]
    return "tana" if base.startswith("tana_") else base


def erba_dir(place: str) -> str:
    z = zone_of(place)
    return f"{BG}/{'_tane' if z == 'tana' else z}/erba"


class Stage:
    """The painting as the fight draws it: screen point <-> canvas pixel."""

    def __init__(self, place: str):
        d = f"{BG}/{place}"
        self.full = np.asarray(Image.open(f"{d}/full.png").convert("RGB")).astype(np.float32) / 255
        fl = f"{d}/floor.png"
        self.floor_a = np.asarray(Image.open(fl))[..., 3].astype(np.float32) / 255 if os.path.exists(fl) else None
        self.H, self.W = self.full.shape[:2]
        self.k = 750.0 / self.H

    def px(self, x: float, y: float) -> tuple:
        cx = int((x - 640) / self.k + self.W / 2)
        cy = int((y - 360) / self.k + self.H / 2)
        return min(max(cx, 0), self.W - 1), min(max(cy, 0), self.H - 1)

    def lum(self, x: float, y: float, r: int = 4) -> float:
        cx, cy = self.px(x, y)
        p = self.full[max(0, cy - r):cy + r + 1, max(0, cx - r):cx + r + 1]
        return float((p @ [0.299, 0.587, 0.114]).mean())

    def green(self, x: float, y: float, r: int = 10) -> float:
        cx, cy = self.px(x, y)
        p = self.full[max(0, cy - r):cy + r + 1, max(0, cx - r):cx + r + 1].reshape(-1, 3).mean(0)
        return float(p[1] - (p[0] + p[2]) / 2)

    def standing(self, x: float) -> float:
        """How much something stands on the back of the floor at x (floor.png above the horizon)."""
        if self.floor_a is None:
            return 0.0
        vals = []
        for y in (430.0, 440.0, 446.0):
            cx, cy = self.px(x, y)
            vals.append(self.floor_a[cy, max(0, cx - 3):cx + 4].mean())
        return float(np.mean(vals))

    def base_y(self, x: float, top: float = 452.0, bottom: float = 546.0) -> float:
        """Where what stands at the back meets the floor: the strongest dark-to-light (or light-to-
        dark) step going down, between the horizon and the back of the walkable floor."""
        ys = np.arange(top, bottom, 2.0)
        col = np.array([np.mean([self.lum(x + dx, y, 2) for dx in (-8, 0, 8)]) for y in ys])
        g = np.abs(np.diff(nd.gaussian_filter1d(col, 1.0)))
        return min(max(float(ys[int(np.argmax(g)) + 1] + 4.0), top + 10.0), bottom - 6.0)

    def cracks(self) -> list:
        """Dark thin lines on the walkable floor: (x, y, strength), strongest first."""
        pts = []
        for y in np.arange(500.0, 700.0, 6.0):
            for x in np.arange(30.0, 1250.0, 6.0):
                pts.append((x, y, self.lum(x, y, 12) - self.lum(x, y, 1)))
        pts.sort(key=lambda p: -p[2])
        return pts


def far_enough(p, taken, d):
    return all((p[0] - q[0]) ** 2 + ((p[1] - q[1]) * 2.5) ** 2 > d * d for q in taken)


def propose(place: str) -> dict:
    z = zone_of(place)
    wall, floor, corner, kind, leaves = LAIRS.get(place.split("/")[0], ZONES[z])
    st = Stage(place)
    rnd = random.Random(place)
    small = SMALL.get(z, 1.0)
    out = []
    taken = []

    def add(piece, x, y, size):
        lo, hi = SIZE[size]
        out.append({"pezzo": piece, "x": round(x), "y": round(y), "h": round(rnd.uniform(lo, hi) * small),
                    "flip": rnd.random() < 0.5})
        taken.append((x, y))

    # By the walls: every ~90 px where something stands at the back, at its base.
    x = rnd.uniform(-10, 60)
    while x < 1300:
        if st.standing(x) > 0.6 and rnd.random() < 0.8:   # at the foot of what stands there
            y = st.base_y(x, 450.0, 500.0) if z == "tana" else max(468.0, st.base_y(x))   # lairs: near the walls
            add(rnd.choice(wall), x + rnd.uniform(-15, 15), y, "wall")
        elif (kind == "earth" and rnd.random() < 0.8) or (z == "tana" and rnd.random() < 0.45):
            # nothing stands there: along the far rim of the floor, where it meets the background
            rim = wall if kind == "earth" else [p for p in wall + corner if not p.startswith("fungo_")]
            add(rnd.choice(rim), x + rnd.uniform(-15, 15), st.base_y(x, 450.0, 482.0), "wall")
        x += rnd.uniform(70, 130)
    # On the floor: a few, mostly off the middle of the fight.
    want = {"rock": 6, "earth": 7}[kind]
    if kind == "rock":
        cands = st.cracks()[:4000]
    else:
        cands = [(x, y, st.green(x, y)) for y in np.arange(500.0, 700.0, 10.0) for x in np.arange(30.0, 1250.0, 10.0)]
        cands.sort(key=lambda p: -p[2])
    n = 0
    for (x, y, s) in cands:
        if n >= want:
            break
        middle = 260 < x < 1020 and y < 640
        if middle and rnd.random() < 0.7:
            continue
        if far_enough((x, y), taken, 110):
            add(rnd.choice(floor), x, y, "floor")
            n += 1
    # The front corners.
    for side in (rnd.uniform(-10, 110), rnd.uniform(1170, 1290)):
        add(rnd.choice(corner), side, rnd.uniform(690, 712), "corner")
    out.sort(key=lambda c: c["y"])
    data = {"ciuffi": out}
    if not leaves:
        data = {"foglie": False, **data}
    return data


def write(place: str, data: dict) -> str:
    path = f"{BG}/{place}/erba.json"
    lines = ",\n".join("  " + json.dumps(c, ensure_ascii=False) for c in data["ciuffi"])
    head = ' "foglie": false,\n' if data.get("foglie") is False else ""
    with open(path, "w") as f:
        f.write("{\n" + head + ' "ciuffi": [\n' + lines + "\n ]\n}\n")
    return path


def preview_panel(place: str) -> Image.Image:
    """The painting as the fight shows it (camera in the middle), its tufts pasted on, from y 400 down."""
    img = Image.open(f"{BG}/{place}/full.png").convert("RGB")
    W, H = img.size
    k = 750.0 / H
    stage = img.resize((round(W * k), 750))
    left = round(640 - W * k / 2)
    canvas = Image.new("RGB", (1280, 720))
    canvas.paste(stage, (left, 735 - 750))
    data = json.load(open(f"{BG}/{place}/erba.json"))
    for c in data["ciuffi"]:
        p = f"{erba_dir(place)}/{c['pezzo']}.png"
        if not os.path.exists(p):
            continue
        t = Image.open(p).convert("RGBA")
        h = int(c["h"])
        t = t.resize((max(2, round(t.width * h / t.height)), h))
        if c.get("flip"):
            t = t.transpose(Image.FLIP_LEFT_RIGHT)
        sink = round(h * 0.14)
        canvas.paste(t, (round(c["x"] - t.width / 2), round(c["y"] - h + sink)), t)
    panel = canvas.crop((0, 400, 1280, 720))
    ImageDraw.Draw(panel).text((8, 6), place, fill=(255, 90, 90))
    return panel


def all_places() -> list:
    out = []
    for f in sorted(glob.glob(f"{BG}/*/full.png") + glob.glob(f"{BG}/*/*/full.png")):
        place = os.path.relpath(os.path.dirname(f), BG)
        if zone_of(place) in ZONES:
            out.append(place)
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("places", nargs="+")
    ap.add_argument("--force", action="store_true", help="rewrite an erba.json that is there")
    ap.add_argument("--preview", help="a sheet of the paintings with their tufts")
    ap.add_argument("--only-preview", action="store_true", help="write nothing, just draw the sheet")
    a = ap.parse_args()
    places = all_places() if "all" in a.places else a.places
    for place in places:
        path = f"{BG}/{place}/erba.json"
        if a.only_preview or (os.path.exists(path) and not a.force):
            continue
        print(write(place, propose(place)))
    if a.preview:
        panels = [preview_panel(p) for p in places if os.path.exists(f"{BG}/{p}/erba.json")]
        sheet = Image.new("RGB", (1280, 320 * len(panels)))
        for i, p in enumerate(panels):
            sheet.paste(p, (0, i * 320))
        sheet.save(a.preview, quality=85)


if __name__ == "__main__":
    main()

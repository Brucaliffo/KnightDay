"""Il gesto del cornuto che fa spuntare le radici (il suo colpo a distanza, docs/design/attacchi-a-distanza.md),
ritagliato dalla sua finish a una mano senza spendere crediti: dai fotogrammi 0-92 di `esecuzione_1mano`
si tolgono il cavaliere, le spire e la terra, e resta il cornuto che alza le braccia sulle radici.

    python3 -P tools/cornuto_gesto.py [--src DIR] [--out DIR]

Esce in assets/characters/monsters/cornuto/distanza (stessa tela e stessa ancora della finish, così sta
dove sta la guardia). Il fotogramma 0 è quello della finish, nella posa della guardia: dalla guardia ci si
aggancia di colpo come fa la finish.
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/characters/monsters/cornuto/esecuzione_1mano"
OUT = ROOT / "assets/characters/monsters/cornuto/distanza"
FIRST, LAST = 0, 92            # dopo il 92 si gira e si raddrizza
HIT = 40                       # braccia tutte avanti: le radici spuntano (da regolare col colpo)

CLEAN = 16                     # senza terra e con la gamba nitida (il 12 ha una macchia): da qui i piedi
FEET_Y = 470                   # sotto questa riga, a sinistra di FEET_X, i piedi vengono dal fotogramma pulito
FEET_X = 404                   # le dita del piede destro arrivano a 402, il cavaliere comincia a 436
LEG_X, LEG_Y = 280, 400        # la gamba destra, ferma: anche qui si attaccano le foglie del cespuglio
# Il cavaliere, il pennacchio e le spire, da cancellare: rettangoli [x, y(, x2, y2)] fino al bordo, per tratti.
KNIGHT = [
    (0, [(402, 285)]),                                                  # in ginocchio, la mano si alza
    (23, [(463, 300), (463, 286, 502, 300), (435, 335), (383, 440)]),   # l'elmo sotto le dita
    (36, [(475, 255), (435, 335), (383, 390)]),                         # le spire, le foglie del cespuglio
]
# Dove la mano passa sopra il cavaliere (13-35): la sua sagoma, disegnata su alcuni fotogrammi e
# interpolata in mezzo (8 punti ciascuna, nello stesso ordine); più la punta chiara del pennacchio.
POLY = {
    13: [(415, 335), (470, 330), (600, 330), (600, 520), (425, 520), (425, 440), (425, 400), (415, 360)],
    16: [(428, 335), (470, 330), (600, 330), (600, 520), (430, 520), (435, 440), (440, 400), (428, 360)],
    19: [(432, 335), (470, 330), (600, 330), (600, 520), (425, 520), (432, 430), (442, 400), (440, 360)],
    22: [(458, 312), (492, 308), (600, 320), (600, 520), (445, 520), (450, 430), (458, 400), (455, 340)],
    28: [(462, 286), (502, 284), (600, 300), (600, 520), (445, 520), (450, 430), (458, 400), (458, 330)],
    35: [(462, 286), (502, 284), (600, 300), (600, 520), (445, 520), (450, 430), (458, 400), (458, 330)],
}
PLUME_TIP = (440, 286, 472, 312)
# Dove il pennacchio passa davanti alla mano alta (17-24) la mano resterebbe bucata: lì il braccio
# alto viene dalla dissolvenza tra 16 e 25, dove è libero.
ARM = (420, 195, 600, 312)
ARM_FROM, ARM_TO = 16, 25
CLEAR = (0, 0, 0, 0)


def poly_at(n):
    keys = sorted(POLY)
    if n < keys[0] or n > keys[-1]:
        return None
    for a, b in zip(keys, keys[1:]):
        if a <= n <= b:
            t = (n - a) / (b - a)
            return [(pa[0] + (pb[0] - pa[0]) * t, pa[1] + (pb[1] - pa[1]) * t) for pa, pb in zip(POLY[a], POLY[b])]
    return None


def cut(im, n, clean):
    im = im.copy()
    d = ImageDraw.Draw(im)
    w, h = im.size
    rects = [r for start, r in KNIGHT if n >= start][-1]
    poly = poly_at(n)
    if poly is not None:
        # la terra che sale; la mano bassa scende fin quasi a 440, poi risale sopra 400
        rects = [] if n < 20 else ([(383, 440)] if n < 30 else [(383, 400)])
        d.polygon(poly, fill=CLEAR)
        if n <= 21:
            d.rectangle(PLUME_TIP, fill=CLEAR)
    for r in rects:
        d.rectangle([r[0], r[1], r[2] if len(r) > 2 else w, r[3] if len(r) > 3 else h], fill=CLEAR)
    # Il pennacchio e la veste, col loro bordo sfumato: il cornuto non ha blu.
    a = np.array(im)
    r_, g_, b_ = (a[..., i].astype(np.int32) for i in range(3))
    blue = (a[..., 3] > 0) & (b_ > r_ + 25) & (b_ > g_ + 5)
    blue[:, :300] = False
    a[nd.binary_dilation(blue, np.ones((5, 5), bool))] = CLEAR
    im = Image.fromarray(a, "RGBA")
    if n > CLEAN:   # la terra c'è solo dopo: piedi e gamba dal fotogramma pulito
        d = ImageDraw.Draw(im)
        d.rectangle([FEET_X, 440, w, h], fill=CLEAR)
        d.rectangle([0, FEET_Y, FEET_X, h], fill=CLEAR)
        d.rectangle([LEG_X, LEG_Y, FEET_X, FEET_Y], fill=CLEAR)
        im.alpha_composite(clean.crop((LEG_X, LEG_Y, FEET_X, h)), (LEG_X, LEG_Y))
        im.alpha_composite(clean.crop((0, FEET_Y, LEG_X, h)), (0, FEET_Y))
    return specks(im)


def specks(im, smallest=200):
    """Toglie i pezzetti staccati dal corpo (zolle, foglie): ogni macchia piccola e isolata."""
    a = np.array(im)
    labels, count = nd.label(a[..., 3] >= 20)
    sizes = nd.sum(np.ones_like(labels), labels, range(1, count + 1))
    small = np.isin(labels, np.nonzero(sizes < smallest)[0] + 1)
    a[small] = CLEAR
    return Image.fromarray(a, "RGBA")


def mix(a, b, t):
    """Dissolvenza con l'alfa premoltiplicato: niente alone scuro dove uno dei due è trasparente."""
    pa = np.asarray(a, dtype=np.float32) / 255.0
    pb = np.asarray(b, dtype=np.float32) / 255.0
    alpha = pa[..., 3:] * (1 - t) + pb[..., 3:] * t
    col = (pa[..., :3] * pa[..., 3:] * (1 - t) + pb[..., :3] * pb[..., 3:] * t) / np.maximum(alpha, 1e-6)
    return Image.fromarray((np.concatenate([col, alpha], -1).clip(0, 1) * 255).astype(np.uint8), "RGBA")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", type=Path, default=SRC)
    ap.add_argument("--out", type=Path, default=OUT)
    args = ap.parse_args()
    clean = Image.open(args.src / f"{CLEAN:03d}.png").convert("RGBA")
    load = lambda i: cut(Image.open(args.src / f"{i:03d}.png").convert("RGBA"), i, clean)
    arm_a, arm_b = load(ARM_FROM).crop(ARM), load(ARM_TO).crop(ARM)
    args.out.mkdir(parents=True, exist_ok=True)
    for old in args.out.glob("*.png"):
        old.unlink()
    for i in range(FIRST, LAST + 1):
        f = load(i)
        if ARM_FROM < i < ARM_TO:
            ImageDraw.Draw(f).rectangle(ARM, fill=CLEAR)
            f.alpha_composite(mix(arm_a, arm_b, (i - ARM_FROM) / (ARM_TO - ARM_FROM)), (ARM[0], ARM[1]))
        f.save(args.out / f"{i - FIRST:03d}.png")
    meta = json.loads((args.src / "anim.json").read_text())
    out_meta = {"name": "distanza", "frames": LAST - FIRST + 1, "fps": meta["fps"], "size": meta["size"],
                "anchor": meta["anchor"], "hit": HIT, "loop_from": None,
                "source": f"{meta['source']} (esecuzione_1mano {FIRST}-{LAST}, tools/cornuto_gesto.py)",
                "px": meta["px"], "sharpen": meta.get("sharpen", 0)}
    (args.out / "anim.json").write_text(json.dumps(out_meta, indent=1))
    print(f"{LAST - FIRST + 1} fotogrammi in {args.out}")


if __name__ == "__main__":
    main()

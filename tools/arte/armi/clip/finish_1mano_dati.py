"""blood/gush/prey/remains for monsters/<m>/esecuzione_1mano/anim.json, carried over from the
two-handed film (esecuzione): same layout and --place, so a point of the film moves by the
difference of the two anchors; frames move by the difference of the two hits.
    python3 -P tools/arte/armi/clip/finish_1mano_dati.py [monster ...] --remains
--remains then measures the corpse rects on the new last frame (the old ones do not fit)."""
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[4] / "assets/characters/monsters"
# Films whose blood does not sit where the old film had it: set by hand on the new frames.
HAND = {
    # hanged from its raised fist by the bell chain: no blood; what stays is the body, not the chain
    "annegato": {"blood": [], "gush": [], "prey": [300, 330, 100000, 100001], "remains": [[455, 368, 316, 57]]},
    # the greatsword through his chest and out of his back; held up on it, blood down the blade
    "cavaliere_caduto": {"blood": [[16, 300, 250, 110], [20, 372, 250, 70], [30, 330, 255, 50], [48, 330, 140, 60],
                                   [72, 310, 150, 50], [96, 300, 140, 50]],
                         "gush": [[20, 40, 375, 250], [44, 98, 315, 150]], "prey": [200, 230, 100000, 100001]},
    # the bite in the side of the neck, then the body thrown down with the head on the right
    "lupo_mannaro": {"blood": [[28, 262, 205, 50], [36, 262, 208, 60], [44, 262, 210, 60], [52, 265, 210, 50],
                               [64, 480, 332, 40]],
                     "gush": [[30, 56, 262, 210], [66, 80, 480, 333]], "prey": [185, 205, 100000, 100001],
                     "cry": [77, "ululato"]},   # the howl in the film starts at 3.2 s (scripts/game.gd _finish_cry)
    # "sepolto": the roots crush him in a cocoon and drag him down into the earth; a bloody mound
    # stays. The blood is in the film: nothing added.
    "cornuto": {"blood": [], "gush": [], "prey": [415, 445, 100000, 100001],
                "soundtrack": "fatality"},   # the film's own audio (scripts/game.gd _soundtrack)
}
ALL = ["melmoide", "annegato", "troll", "guardiano", "spettro", "cavaliere_caduto", "lupo_mannaro", "cornuto"]
for m in [a for a in sys.argv[1:] if not a.startswith("-")] or ALL:
    old = json.loads((ROOT / m / "esecuzione/anim.json").read_text())
    p = ROOT / m / "esecuzione_1mano/anim.json"
    new = json.loads(p.read_text())
    dx = new["anchor"][0] - old["anchor"][0]
    dy = new["anchor"][1] - old["anchor"][1]
    df = int(new["hit"]) - int(old["hit"])
    last = int(new["frames"]) - 1
    fr = lambda f: max(0, min(last, f + df))
    blood = old.get("blood", [])
    if isinstance(blood, str):
        blood = json.loads(blood)
    if blood:
        new["blood"] = [[fr(b[0]), round(b[1] + dx, 1), round(b[2] + dy, 1), b[3]] for b in blood]
    if old.get("gush"):
        new["gush"] = [[fr(g[0]), fr(g[1]), round(g[2] + dx, 1), round(g[3] + dy, 1)] for g in old["gush"]]
    if old.get("prey"):
        a, b = old["prey"][2], old["prey"][3]
        keep = a >= 100000   # always the knight
        new["prey"] = [round(old["prey"][0] + dx, 1), round(old["prey"][1] + dx, 1),
                       a if keep else fr(a), b if keep else fr(b)]
    if old.get("remains"):
        new["remains"] = [[round(r[0] + dx, 1), round(r[1] + dy, 1), r[2], r[3]] for r in old["remains"]]
    new.update(HAND.get(m, {}))
    p.write_text(json.dumps(new, indent=1))
    print(m, "dx", round(dx, 1), "dy", round(dy, 1), "frames", df, {k: new.get(k) for k in ("prey", "remains")})


def remains(m, band=0.22, margin=8):
    """What lies on the ground in the last frame, outside the monster's columns: a column whose
    pixels reach above the ground band belongs to the monster (with `margin` px around it)."""
    import numpy as np
    from PIL import Image
    from scipy import ndimage as nd
    p = ROOT / m / "esecuzione_1mano/anim.json"
    meta = json.loads(p.read_text())
    if "remains" in HAND.get(m, {}):   # set by hand
        return meta["remains"]
    a = np.asarray(Image.open(ROOT / m / f"esecuzione_1mano/{int(meta['frames']) - 1:03d}.png"))[..., 3] > 60
    ys = np.nonzero(a.any(1))[0]
    ground = ys.max()
    top = int(ground - band * (ground - ys.min()))
    tall = a[:top].any(0)
    tall = nd.binary_dilation(tall, iterations=margin)
    low = a[top:ground + 1] & ~tall[None, :]
    lab, n = nd.label(nd.binary_dilation(low, iterations=6))
    rects = []
    for sl in nd.find_objects(lab):
        y0, y1 = sl[0].start + top, sl[0].stop + top
        x0, x1 = sl[1].start, sl[1].stop
        if (x1 - x0) * (y1 - y0) < 400:
            continue
        rects.append([x0, y0, x1 - x0, y1 - y0])
    meta["remains"] = rects
    p.write_text(json.dumps(meta, indent=1))
    return rects


if __name__ == "__main__" and "--remains" in sys.argv:
    for m in ALL:
        print(m, remains(m))

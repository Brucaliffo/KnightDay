""""remains" of the knight films (devour.gd): what lies on the ground in the last frame, apart from
the executor standing over it, stays when the executor walks away.
    python3 -P tools/arte/armi/clip/finish_cavalieri_dati.py [assets/characters/knight_*/esecuzione_cavaliere_* ...]"""
import glob
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]


def remains(clip, band=0.25, margin=10):
    meta = json.loads((clip / "anim.json").read_text())
    a = np.asarray(Image.open(clip / f"{int(meta['frames']) - 1:03d}.png"))[..., 3] > 60
    ys = np.nonzero(a.any(1))[0]
    ground = ys.max()
    top = int(ground - band * (ground - ys.min()))
    tall = nd.binary_dilation(a[:top].any(0), iterations=margin)   # the executor's columns
    low = a[top:ground + 1] & ~tall[None, :]
    lab, _ = nd.label(nd.binary_dilation(low, iterations=6))
    rects = []
    for sl in nd.find_objects(lab):
        y0, y1 = sl[0].start + top, sl[0].stop + top
        x0, x1 = sl[1].start, sl[1].stop
        if (x1 - x0) * (y1 - y0) >= 400:
            rects.append([int(x0), int(y0), int(x1 - x0), int(y1 - y0)])
    meta["remains"] = rects
    (clip / "anim.json").write_text(json.dumps(meta, indent=1))
    return rects


for c in sys.argv[1:] or sorted(glob.glob(str(ROOT / "assets/characters/knight_*/esecuzione_cavaliere_*"))):
    print(Path(c).parent.name, Path(c).name, remains(Path(c)))

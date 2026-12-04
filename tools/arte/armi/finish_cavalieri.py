"""Start frames for the knight-against-knight finishers (one Kling film per executor's weapon and
kind of victim). The executor stands on the left facing right, in the guard of his own execution
clip; the victim kneels on the right facing him, empty-handed: his weapon and shield gone (the one-handed
set: one film serves sword, axe and mace; the Robusto: his two-handed sword). Both at the size the game draws them (240 px tall standing, shown here at x FILM_K) and
the executor's victim at `DIST` floor units, as the arena will snap them. The victim's pale cloth
and plume are painted blue: the game gives blue the victim's colour, the executor's pale cloth his.

    python3 -P tools/arte/armi/finish_cavalieri.py [spadone spada ascia mazza]
    -> art_src/armi/finish_cavalieri/<executor>_<robusto|1mano>_inizio_16x9.png
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import video_to_sprites as v  # noqa: E402
import finish_inizio as one_hand  # noqa: E402

GROUND = 650
FILM_K = 1.6            # screen px -> film px
KNIGHT_PX = 240.0       # a standing knight on screen
EXEC_X = 300            # the executor's feet in the film
# executor: his execution clip (first frame = his guard), floor units to the victim
EXECUTORS = {
    "spadone": ("art_src/knight/robusto/esecuzione.mp4", 270),
    "spada": ("art_src/armi/spada_scudo/esecuzione.mp4", 200),
    "ascia": ("art_src/armi/ascia/esecuzione.mp4", 240),
    "mazza": ("art_src/armi/mazza/esecuzione.mp4", 290),
}
OUT = ROOT / "art_src/armi/finish_cavalieri"


def first_frame(video):
    with tempfile.TemporaryDirectory() as d:
        png = Path(d) / "f0.png"
        subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-i", str(ROOT / video), "-vframes", "1", str(png)], check=True)
        return np.asarray(Image.open(png).convert("RGB"))


def executor(video):
    """The executor (facing right), his feet anchor and the scale to KNIGHT_PX tall in the film."""
    src = first_frame(video)
    m = v.drop_specks(v.key(src, v.background_green(src)))
    ax, ay, h = v.feet_anchor(m, 0.1)
    return Image.fromarray(m, "RGBA"), (ax, ay), KNIGHT_PX * FILM_K / h


def no_blade(rgba):
    """The Robusto's two-handed sword lies on the ground from his hand: the thin low part that
    sticks out beyond the thick body goes, and what is left apart from the body."""
    a = rgba[..., 3] > 40
    thick = nd.binary_opening(a, structure=np.ones((31, 31)))
    xs = np.nonzero(thick.any(0))[0]
    ys = np.nonzero(a.any(1))[0]
    low = np.zeros_like(a)
    low[ys.max() - int(0.3 * (ys.max() - ys.min())):, :] = True
    out_x = np.ones_like(a)
    out_x[:, xs.min() - 6:xs.max() + 7] = False
    keep = a & ~(low & out_x)
    lab, n = nd.label(keep)
    keep = lab == 1 + int(np.argmax(nd.sum(keep, lab, range(1, n + 1))))
    out = rgba.copy()
    out[..., 3] = np.where(nd.binary_dilation(keep, iterations=1) & a, out[..., 3], 0)
    return out


def robusto_victim():
    """The Robusto kneeling (tools/arte/knight/robusto/finish_inizio.py), facing left, blue cloth."""
    src = np.asarray(Image.open(ROOT / "art_src/knight/robusto/inginocchio_16x9.png").convert("RGB"))
    k = no_blade(v.drop_specks(v.key(src, v.background_green(src))))
    kim = Image.fromarray(one_hand.blue_cloth(k), "RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    return kim, (kim.width - 602, 669), 0.486 * 0.8 * FILM_K


def one_hand_victim():
    film, (ax, ay), k = one_hand.knight()
    kim = Image.fromarray(film, "RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    return kim, (kim.width - ax, ay), k * 0.8 * FILM_K


def main():
    OUT.mkdir(exist_ok=True)
    victims = {"robusto": robusto_victim(), "1mano": one_hand_victim()}
    for name in sys.argv[1:] or list(EXECUTORS):
        video, dist = EXECUTORS[name]
        ex = executor(video)
        for vname, vic in victims.items():
            out = Image.new("RGBA", (1280, 720), (0, 255, 0, 255))

            def put(im, anchor, scale, x):
                im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
                out.alpha_composite(im, (round(x - anchor[0] * scale), round(GROUND - anchor[1] * scale)))
            put(*ex, EXEC_X)
            put(*vic, EXEC_X + dist * FILM_K)
            dst = OUT / f"{name}_{vname}_inizio_16x9.png"
            out.convert("RGB").save(dst)
            print(name, vname, "victim x", EXEC_X + dist * FILM_K, "--place", EXEC_X, GROUND, round(1 / FILM_K, 4))


if __name__ == "__main__":
    main()

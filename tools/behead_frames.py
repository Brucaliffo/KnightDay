"""Make a headless copy of a sprite animation (for a beheaded body).

Finds the head (helm + plume) on the first frame, follows it through the clip as a rigid
patch (position + rotation, matched by masked colour difference), and writes the same
frames with the head erased:

    python3 -P tools/behead_frames.py crollo                 # -> knight_sprites/crollo_decapitato/
    python3 -P tools/behead_frames.py crollo --preview out.png

The head box on the first frame uses the same rule as the game (sprite_knight_view.gd
_head_box): the visor is the part of the helm furthest forward, the neck sits 0.15 of the
figure height below its tip, and the box spans 0.19 of the height back from the visor.
Plume pixels (light, unsaturated, warm) above the neck belong to the head too.
"""
import argparse
import json
import math
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.signal import fftconvolve

ROOT = Path(__file__).resolve().parent.parent / "assets" / "characters" / "knight_sprites"
SEARCH = 14        # px the head may move between two frames
ANGLES = 10        # degrees it may turn between two frames
ANGLE_STEP = 2


def load(d: Path) -> tuple[dict, list[np.ndarray]]:
    meta = json.loads((d / "anim.json").read_text())
    frames = [np.asarray(Image.open(d / f"{i:03d}.png").convert("RGBA")).astype(np.float32) / 255.0
              for i in range(meta["frames"])]
    return meta, frames


def main_run_right(alpha_row: np.ndarray) -> int:
    xs = np.nonzero(alpha_row)[0]
    if xs.size == 0:
        return -1
    breaks = np.nonzero(np.diff(xs) > 1)[0]
    starts = np.r_[xs[0], xs[breaks + 1]]
    ends = np.r_[xs[breaks], xs[-1]]
    k = int(np.argmax(ends - starts))
    return int(ends[k])


def head_mask(fr: np.ndarray) -> np.ndarray:
    a = fr[..., 3] > 0.5
    ys = np.nonzero(a.any(1))[0]
    top, h = int(ys[0]), float(ys[-1] + 1 - ys[0])
    visor_x, visor_y = -1, -1
    for y in range(top + int(h * 0.05), top + int(h * 0.3)):
        r = main_run_right(a[y])
        if r > visor_x:
            visor_x, visor_y = r, y
    neck = int(visor_y + h * 0.15)
    x0 = int(visor_x - h * 0.19)
    m = np.zeros_like(a)
    m[top:neck + 1, x0:visor_x + 6] = True
    c = fr[..., :3]
    mx, mn = c.max(-1), c.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    plume = (mx > 0.45) & (sat < 0.42) & ((c[..., 0] - c[..., 2]) > 0.045)
    plume[neck:] = False
    return (m | plume) & a


def premult(fr: np.ndarray) -> np.ndarray:
    return np.concatenate([fr[..., :3] * fr[..., 3:4], fr[..., 3:4]], axis=-1)


def warp(img: Image.Image, src_c, dst_c, angle_deg: float, size) -> Image.Image:
    """Output pixel p maps from input R(-a)(p - dst_c) + src_c."""
    a = math.radians(angle_deg)
    ca, sa = math.cos(a), math.sin(a)
    # inverse rotation
    A, B, D, E = ca, sa, -sa, ca
    cx = src_c[0] - (A * dst_c[0] + B * dst_c[1])
    cy = src_c[1] - (D * dst_c[0] + E * dst_c[1])
    return img.transform(size, Image.AFFINE, (A, B, cx, D, E, cy), resample=Image.BILINEAR)


def track(frames: list[np.ndarray], mask0: np.ndarray):
    ys, xs = np.nonzero(mask0)
    c0 = (float(xs.mean()), float(ys.mean()))
    r = int(max(xs.max() - xs.min(), ys.max() - ys.min()) * 0.75) + 4
    P = 2 * r + 1
    src = Image.fromarray((premult(frames[0]) * 255).astype(np.uint8), "RGBA")
    msrc = Image.fromarray((mask0 * 255).astype(np.uint8), "L")
    poses = [(c0[0], c0[1], 0.0)]
    for i in range(1, len(frames)):
        px, py, pa = poses[-1]
        img = premult(frames[i])
        H, W = img.shape[:2]
        pad = r + SEARCH + 2
        big = np.pad(img, ((pad, pad), (pad, pad), (0, 0)))
        cx, cy = int(round(px)) + pad, int(round(py)) + pad
        win = big[cy - r - SEARCH: cy + r + SEARCH + 1, cx - r - SEARCH: cx + r + SEARCH + 1]
        best = (math.inf, px, py, pa)
        for da in range(-ANGLES, ANGLES + 1, ANGLE_STEP):
            ang = pa + da
            t = np.asarray(warp(src, c0, (r, r), ang, (P, P))).astype(np.float32) / 255.0
            m = np.asarray(warp(msrc, c0, (r, r), ang, (P, P))).astype(np.float32) / 255.0
            mf = m[::-1, ::-1]
            ssd = fftconvolve((win ** 2).sum(-1), mf, mode="valid")
            for ch in range(4):
                ssd -= 2.0 * fftconvolve(win[..., ch], (m * t[..., ch])[::-1, ::-1], mode="valid")
            ssd += float((m[..., None] * t ** 2).sum())
            ssd /= max(float(m.sum()), 1.0)
            k = np.unravel_index(int(np.argmin(ssd)), ssd.shape)
            if ssd[k] < best[0]:
                best = (float(ssd[k]), px + (k[1] - SEARCH) + (int(round(px)) - px),
                        py + (k[0] - SEARCH) + (int(round(py)) - py), ang)
        poses.append(best[1:])
    return c0, poses


def erase(frames, mask0, c0, poses):
    msrc = Image.fromarray((mask0 * 255).astype(np.uint8), "L")
    out = []
    for fr, (x, y, a) in zip(frames, poses):
        H, W = fr.shape[:2]
        m = warp(msrc, c0, (x, y), a, (W, H))
        m = np.asarray(m.filter(__import__("PIL.ImageFilter", fromlist=["MaxFilter"]).MaxFilter(5))) > 60
        g = fr.copy()
        g[m, 3] = 0.0
        out.append((g, m))
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("name")
    ap.add_argument("--preview")
    ap.add_argument("--set", default="knight_sprites", help="character folder (knight_spada, ...)")
    a = ap.parse_args()
    root = ROOT.parent / a.set
    src = root / a.name
    meta, frames = load(src)
    mask0 = head_mask(frames[0])
    c0, poses = track(frames, mask0)
    res = erase(frames, mask0, c0, poses)
    if a.preview:
        H, W = frames[0].shape[:2]
        cols = 8
        rows = (len(res) + cols - 1) // cols
        sheet = Image.new("RGBA", (W * cols, H * rows), (40, 40, 40, 255))
        for i, ((g, m), fr) in enumerate(zip(res, frames)):
            im = Image.fromarray((fr * 255).astype(np.uint8), "RGBA")
            tint = np.zeros((H, W, 4), np.uint8)
            tint[m] = (0, 255, 255, 140)
            im.alpha_composite(Image.fromarray(tint, "RGBA"))
            ImageDraw.Draw(im).text((4, 4), f"#{i} a={poses[i][2]:.0f}", fill=(255, 255, 0, 255))
            sheet.alpha_composite(im, ((i % cols) * W, (i // cols) * H))
        sheet.save(a.preview)
        print("preview ->", a.preview)
        return
    dst = root / f"{a.name}_decapitato"
    if dst.exists():
        shutil.rmtree(dst)
    dst.mkdir()
    for i, (g, _) in enumerate(res):
        Image.fromarray((g * 255).astype(np.uint8), "RGBA").save(dst / f"{i:03d}.png")
    meta = dict(meta, name=dst.name, source=f"{meta.get('source')} (head erased by behead_frames.py)")
    (dst / "anim.json").write_text(json.dumps(meta, indent=1))
    print(f"{dst.name}: {len(res)} frames")


if __name__ == "__main__":
    main()

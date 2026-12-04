#!/usr/bin/env python3
"""Turn a green-screen video clip (e.g. made with Sora) into an animation for the game.

Step 1, look at the clip (writes a numbered contact sheet, nothing else):
    python3 -P tools/video_to_sprites.py clip.mp4 --preview sheet.png [--fps 12]

Step 2, export the chosen time range as an animation:
    python3 -P tools/video_to_sprites.py clip.mp4 --name fendente --start 0.8 --end 2.1 \
        [--fps 12] [--hit 5] [--flip]

Output: assets/characters/knight_sprites/<name>/000.png ... + anim.json
        (--out assets/characters/monsters/<id> for a monster)
  - green removed (same keyer as tools/chroma_key.py), green spill removed
  - every frame on one canvas, aligned on the feet of the FIRST frame (the camera is fixed,
    so real foot movement inside the clip is kept)
  - scaled so the knight is HEIGHT_PX tall in the first frame (--px for big monsters: more detail)
  - anim.json: frame count, fps, anchor (feet) in canvas pixels, hit frame
Player colours are applied in the game by a shader, so only one set of frames is stored.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chroma_key import HIGH, LOW  # noqa: E402  (same thresholds as the still-image keyer)

OUT = "assets/characters/knight_sprites"
HEIGHT_PX = 300          # knight height in the stored frames (shown at ~240 px in game)
PAD = 6


def extract(video, fps, start=None, end=None, dedupe=False):
    tmp = tempfile.mkdtemp(prefix="v2s_")
    cmd = ["ffmpeg", "-loglevel", "error"]
    if start is not None:
        cmd += ["-ss", str(start)]
    if end is not None:
        cmd += ["-to", str(end)]
    # GIFs from video generators often repeat frames with uneven delays: mpdecimate drops the repeats.
    vf = f"fps={fps}" + (",mpdecimate" if dedupe else "")
    cmd += ["-i", video, "-vf", vf, "-fps_mode", "vfr", os.path.join(tmp, "%04d.png")]
    subprocess.run(cmd, check=True)
    files = sorted(os.path.join(tmp, f) for f in os.listdir(tmp))
    return tmp, files


def background_green(rgb):
    """How green the clip's background is (green minus the larger of red and blue), from the
    frame border. Pure #00FF00 gives ~170; some generators give a pale green near 80."""
    rgb = rgb.astype(np.float32)
    border = np.concatenate([rgb[:8].reshape(-1, 3), rgb[-8:].reshape(-1, 3),
                             rgb[:, :8].reshape(-1, 3), rgb[:, -8:].reshape(-1, 3)])
    r, g, b = np.median(border, axis=0)
    return float(g - max(r, b))


def key(rgb, bg_green=None):
    rgb = rgb.astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    low, high = LOW, HIGH
    if bg_green is not None:   # a pale background: scale the thresholds to it
        high = min(HIGH, 0.8 * bg_green)
        low = min(LOW, 0.3 * bg_green)
    t = np.clip((g - np.maximum(r, b) - low) / (high - low), 0.0, 1.0)
    alpha = 1.0 - t * t * (3.0 - 2.0 * t)
    g2 = np.minimum(g, np.maximum(r, b))
    # Video compression leaves faint noise in the background: drop very weak alpha.
    alpha = np.where(alpha < 0.08, 0.0, alpha)
    return np.dstack([r, g2, b, alpha * 255.0]).clip(0, 255).astype(np.uint8)


SPECKS = 0.01   # --specks: raise it to drop flying debris too


def drop_specks(rgba, share=None):
    """Removes what stands apart from the figure and is small: a generator's watermark,
    compression specks. Keeps every opaque piece at least `share` of the biggest."""
    from scipy import ndimage
    share = SPECKS if share is None else share
    solid = rgba[..., 3] > 40
    labels, n = ndimage.label(solid)
    if n <= 1:
        return rgba
    sizes = ndimage.sum(solid, labels, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes >= sizes.max() * share
    # Soft edges around a kept piece stay; anything else goes.
    near = ndimage.binary_dilation(keep[labels], iterations=3)
    out = rgba.copy()
    out[..., 3] = np.where(near, out[..., 3], 0)
    return out


def grey_steel(rgba, row):
    """Thin steel on green turns pink in 4:2:0 video: below `row` (a dropped blade) the pale pink
    goes back to grey. Deep red (a hilt) stays."""
    low = rgba[row:]
    r, g, b = (low[..., i].astype(int) for i in range(3))
    pink = (r > g) & (b >= g - 4) & (r - b < 70)
    low[pink, :3] = ((r + g + b) // 3)[pink][:, None]


def retouch(frames, path):
    """Hand retouch from a json list of {"frames": [first, last], "poly": [[x, y], ...]}, in
    picture pixels and in order: erased, or painted where the figure is if it has "color".
    "only": "blue" touches only the bluish pixels inside (a plume), "not_blood" spares the blood;
    "solid" paints the whole polygon opaque."""
    with open(path) as f:
        for edit in json.load(f):
            first, last = edit["frames"]
            for fr in frames[first:last + 1]:
                mask = Image.new("L", (fr.shape[1], fr.shape[0]))
                ImageDraw.Draw(mask).polygon([tuple(p) for p in edit["poly"]], fill=255)
                inside = np.asarray(mask) > 0
                r, g, b = (fr[..., i].astype(np.int16) for i in range(3))
                if edit.get("only") == "blue":
                    inside &= (b - r > 12) & (b >= g)
                elif edit.get("only") == "not_blood":
                    inside &= ~((r - np.maximum(g, b) > 40) & (r > 1.8 * np.maximum(g, b)))
                if "color" in edit:
                    fr[inside, :3] = edit["color"]
                    if edit.get("solid"):   # where something lay over it (a pool under the head)
                        fr[inside, 3] = 255
                else:
                    fr[inside, 3] = 0


def clean_edge(rgba):
    """Blurred red on green keys out olive: within 2 pixels of the transparency the green is
    held near the blue, so blood and cloth edges stay red."""
    from scipy import ndimage
    a = rgba[..., 3]
    edge = (a > 0) & ((a < 250) | ndimage.binary_dilation(a < 128, iterations=2))
    r, g, b = (rgba[..., i].astype(float) for i in range(3))
    most = b + np.maximum(r - b, 0.0) * 0.25
    rgba[edge, 1] = np.minimum(g, most)[edge].astype(np.uint8)


def feet_anchor(rgba, share=0.03):
    """Bottom-centre of the figure: mean x of the lowest `share` of opaque rows. A wide stance
    (one foot lower than the other) needs a bigger share, or the anchor lands on one foot."""
    a = rgba[..., 3] > 128
    ys, xs = np.nonzero(a)
    top, bottom = ys.min(), ys.max()
    band = bottom - max(3, int((bottom - top) * share))
    return float(xs[ys >= band].mean()), float(bottom), float(bottom - top)


def preview(video, fps, out, dedupe=False):
    tmp, files = extract(video, fps, dedupe=dedupe)
    try:
        cell = 200
        cols = 8
        rows = (len(files) + cols - 1) // cols
        sheet = Image.new("RGB", (cell * cols, (cell + 18) * rows), (30, 25, 22))
        d = ImageDraw.Draw(sheet)
        for i, f in enumerate(files):
            im = Image.open(f).convert("RGB")
            im.thumbnail((cell, cell))
            x, y = (i % cols) * cell, (i // cols) * (cell + 18)
            sheet.paste(im, (x, y + 18))
            d.text((x + 4, y + 3), f"#{i}" if dedupe else f"#{i}  t={i / fps:.2f}s", fill=(255, 230, 120))
        sheet.save(out)
        print(f"{len(files)} frames at {fps} fps -> {out}")
    finally:
        shutil.rmtree(tmp)


def export(video, name, fps, start, end, hit, flip, dedupe=False, loop_from=None, height_px=HEIGHT_PX,
           out=OUT, play_fps=None, hold=None, feet=0.03, ref_first=False, pingpong=False, steps=None,
           advance=None, stride=None, place=None, drop=None, steel=None, wipe=None,
           touch=None, edge=False, px=HEIGHT_PX, sharpen=None, pin=False):
    tmp, files = extract(video, fps, start, end, dedupe)
    try:
        frames = []
        bg = background_green(np.asarray(Image.open(files[0]).convert("RGB")))
        for f in files:
            rgba = drop_specks(key(np.asarray(Image.open(f).convert("RGB")), bg))
            if steel is not None:
                grey_steel(rgba, steel)
            if edge:
                clean_edge(rgba)
            if flip:
                rgba = rgba[:, ::-1]
            frames.append(rgba)
        ref = frames[0]
        if ref_first:   # every clip of a set starts on the same drawing: measure on that one
            ref_tmp, ref_files = extract(video, fps, None, 1.0 / fps + 0.01)
            rgb = np.asarray(Image.open(ref_files[0]).convert("RGB"))
            ref = drop_specks(key(rgb, background_green(rgb)))
            shutil.rmtree(ref_tmp)
        if wipe:    # an effect the generator added beside the figure (dust, a flash)
            first, wx, wy = wipe
            for fr in frames[first:]:
                fr[wy:, wx:, 3] = 0
        if touch:
            retouch(frames, touch)
        if drop:    # a splice: these frames are cut out
            del frames[drop[0]:drop[1] + 1]
        if pingpong:
            frames += frames[-2:0:-1]
        if pin:       # the body stays where the game puts the fighter: the travel the generator
            # drew (a jump forward, a charge) is taken out; the arena's own lunge moves him instead
            def body_x(fr):
                ys, xs = np.nonzero(fr[..., 3] > 128)
                return float(np.median(xs)) if len(xs) else 0.0
            x_ref = body_x(frames[0])
            moved = []
            for fr in frames:
                dx = round(x_ref - body_x(fr))
                sh = np.zeros_like(fr)
                if dx >= 0:
                    sh[:, dx:] = fr[:, :fr.shape[1] - dx]
                else:
                    sh[:, :dx] = fr[:, -dx:]
                moved.append(sh)
            frames = moved
        if advance:   # a walk that crosses the picture: take its travel out, so that it loops
            n = len(frames)
            frames = [np.roll(fr, (-round(advance[1] * i / n), -round(advance[0] * i / n)), (0, 1))
                      for i, fr in enumerate(frames)]
        if place:     # a shot composed for the game: where the feet point is and its scale are known
            ax, ay, scale = place
            scale *= px / HEIGHT_PX
        else:
            ax, ay, height = feet_anchor(ref, feet)
            scale = height_px / height * px / HEIGHT_PX
        # One canvas that fits every frame around the shared anchor.
        x0 = y0 = 10 ** 9
        x1 = y1 = -10 ** 9
        for fr in frames:
            ys, xs = np.nonzero(fr[..., 3] > 8)
            x0, x1 = min(x0, xs.min()), max(x1, xs.max())
            y0, y1 = min(y0, ys.min()), max(y1, ys.max())
        x0, y0 = x0 - PAD, y0 - PAD
        x1, y1 = x1 + PAD, y1 + PAD
        w, h = round((x1 - x0) * scale), round((y1 - y0) * scale)
        out_dir = os.path.join(out, name)
        if os.path.isdir(out_dir):
            shutil.rmtree(out_dir)
        os.makedirs(out_dir)
        for i, fr in enumerate(frames):
            im = Image.fromarray(fr, "RGBA").crop((x0, y0, x1, y1))   # pads past the picture's edge
            im = im.resize((w, h), Image.LANCZOS)
            if sharpen:   # a long two-character shot comes out softer than the clips
                alpha = im.getchannel("A")
                im = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=sharpen, threshold=2))
                im.putalpha(alpha)
            im.save(os.path.join(out_dir, f"{i:03d}.png"))
        meta = {"name": name, "frames": len(frames), "fps": play_fps or fps, "size": [w, h],
                "anchor": [float((ax - x0) * scale), float((ay - y0) * scale)],
                "hit": hit if hit is not None else len(frames) // 2,
                "loop_from": loop_from,
                "source": os.path.basename(video), "start": start, "end": end}
        if px != HEIGHT_PX:
            meta["px"] = px
        if hold is not None:
            meta["hold"] = hold
        if steps:
            meta["steps"] = steps
        if stride:
            meta["stride"] = stride
        if sharpen:
            meta["sharpen"] = sharpen
        with open(os.path.join(out_dir, "anim.json"), "w") as f:
            json.dump(meta, f, indent=1)
        print(f"{name}: {len(frames)} frames {w}x{h}, anchor {meta['anchor']}, hit frame {meta['hit']}")
    finally:
        shutil.rmtree(tmp)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("--preview")
    ap.add_argument("--name")
    ap.add_argument("--fps", type=float, default=12)
    ap.add_argument("--start", type=float)
    ap.add_argument("--end", type=float)
    ap.add_argument("--hit", type=int, help="frame index where the blade lands")
    ap.add_argument("--flip", action="store_true", help="mirror if the knight faces left")
    ap.add_argument("--dedupe", action="store_true", help="drop repeated frames (GIFs)")
    ap.add_argument("--loop-from", type=int, help="play once, then loop back and forth from this frame")
    ap.add_argument("--height", type=float, default=HEIGHT_PX,
                    help="figure height in the first frame (lower it for clips that start kneeling)")
    ap.add_argument("--out", default=OUT, help="parent folder (default: the knight's)")
    ap.add_argument("--play-fps", type=float, help="playback speed if different from the sampling --fps (GIFs)")
    ap.add_argument("--hold", type=int, help="frame held while charging a heavy blow")
    ap.add_argument("--feet", type=float, default=0.03,
                    help="share of the figure's height, from the bottom, whose middle is the anchor "
                         "(0.12 for a wide stance)")
    ap.add_argument("--ref-first", action="store_true",
                    help="size and anchor from the clip's very first frame, not the first one kept "
                         "(clips that all start on the same picture)")
    ap.add_argument("--pingpong", action="store_true", help="then backwards: a loop for a clip that has none")
    ap.add_argument("--steps", type=lambda v: [int(x) for x in v.split(",")],
                    help="frames where a foot lands, e.g. 3,12 (footstep sound)")
    ap.add_argument("--advance", type=lambda v: [float(x) for x in v.split(",")],
                    help="DX,DY in video pixels travelled in one loop of a walk that crosses the picture")
    ap.add_argument("--stride", type=float,
                    help="ground covered by one loop of a walk, in stored pixels (no sliding feet)")
    ap.add_argument("--place", type=lambda v: [float(x) for x in v.split(",")],
                    help="X,Y,SCALE of a composed shot (two characters): feet point in video pixels "
                         "and stored pixels per video pixel, instead of measuring them")
    ap.add_argument("--drop", type=lambda v: [int(x) for x in v.split("-")],
                    help="A-B: cut these frames out of the middle (counted from --start)")
    ap.add_argument("--wipe", type=lambda v: [int(x) for x in v.split(",")],
                    help="FROM,X,Y: from this frame on (counted from --start) erase what is right of "
                         "X and below Y in the picture (dust the generator added)")
    ap.add_argument("--specks", type=float, default=0.01,
                    help="drop detached pieces smaller than this share of the figure (0.1 for debris)")
    ap.add_argument("--clean-edge", action="store_true",
                    help="no olive rim on blood and blurred red (see clean_edge)")
    ap.add_argument("--retouch", help="json of polygons to erase or paint by frame (see retouch)")
    ap.add_argument("--steel", type=int, help="turn pink steel grey below this row of the picture")
    ap.add_argument("--px", type=float, default=HEIGHT_PX,
                    help="store a standing figure this tall instead of 300 (big monsters: 480, the video's "
                         "own detail); written as px in anim.json, all clips of a set alike")
    ap.add_argument("--pin", action="store_true",
                    help="keep the body on the anchor: take out the travel the video drew (attacks)")
    ap.add_argument("--sharpen", type=int,
                    help="unsharp mask strength in percent on the stored frames (finishers: 70)")
    a = ap.parse_args()
    SPECKS = a.specks
    if a.preview:
        preview(a.video, a.fps, a.preview, a.dedupe)
    elif a.name:
        export(a.video, a.name, a.fps, a.start, a.end, a.hit, a.flip, a.dedupe, a.loop_from, a.height,
               a.out, a.play_fps, a.hold, a.feet, a.ref_first, a.pingpong, a.steps,
               a.advance, a.stride, a.place, a.drop, a.steel, a.wipe, a.retouch, a.clean_edge,
               a.px, a.sharpen, a.pin)
    else:
        ap.error("use --preview or --name")

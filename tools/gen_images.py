#!/usr/bin/env python3
"""Generate the game's still images with the OpenAI image API and put them where the game reads them.

The list comes from tools/art_manifest.json (written by tools/make_prompts.py): each entry has the
prompt, the size to ask for, the raw file in art_src/ and how it goes into assets/ ("place").
Animated clips are videos and are still made by hand.

API key: OPENAI_API_KEY in the environment or in a .env file in the project folder
(one line: OPENAI_API_KEY=sk-...). .env is in .gitignore; the key is never printed.

Usage (from the project folder):
  python3 -P tools/gen_images.py --list                      what exists and what is missing
  python3 -P tools/gen_images.py --dry-run piazze            what would be generated, no calls
  python3 -P tools/gen_images.py piazze mercanti             generate the missing ones of these groups
  python3 -P tools/gen_images.py piazza_monti --force --extra "the forge must be at the top left"
                                                             redo one, with a correction added to the prompt
  python3 -P tools/gen_images.py --place piazze              only put existing raw files into assets/
  python3 -P tools/gen_images.py --sheet out.png piazze      contact sheet of the results, to look at them
  python3 -P tools/gen_images.py --models                    image models this key can use

Names on the command line are entry ids or group names (mostri, sfondi, piazze, mercanti, icone,
mappa, armi), or "all". Without --force an entry whose raw file exists is skipped. A replaced file
is kept in art_src/_versioni/. Every call is logged in art_src/gen_log.jsonl.
"""
import argparse
import base64
import concurrent.futures
import json
import os
import shutil
import sys
import time
import urllib.error
import urllib.request
import uuid

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_sheet  # noqa: E402  (green keying for sheets of props / icons)

MANIFEST = "tools/art_manifest.json"
LOG = "art_src/gen_log.jsonl"
OLD = "art_src/_versioni"
API = "https://api.openai.com/v1"
DEFAULT_MODEL = os.environ.get("OPENAI_IMAGE_MODEL", "gpt-image-2.6-sunburst")
STANDARD = {"landscape": "1536x1024", "portrait": "1024x1536", "square": "1024x1024"}


def api_key() -> str:
    key = os.environ.get("OPENAI_API_KEY", "")
    if not key and os.path.exists(".env"):
        for line in open(".env"):
            if line.strip().startswith("OPENAI_API_KEY="):
                key = line.split("=", 1)[1].strip().strip('"').strip("'")
    if not key:
        sys.exit("Manca la chiave: metti OPENAI_API_KEY=... nel file .env della cartella del progetto.")
    return key


def load() -> list:
    return json.load(open(MANIFEST))


def select(entries: list, names: list) -> list:
    if not names or "all" in names:
        return entries
    out = [e for e in entries if e["id"] in names or e["group"] in names]
    unknown = [n for n in names if not any(e["id"] == n or e["group"] == n for e in entries)]
    if unknown:
        sys.exit("Non conosco: " + ", ".join(unknown) + "  (vedi --list)")
    return out


# --- API ------------------------------------------------------------------------------

def _post_json(path: str, body: dict, key: str) -> dict:
    req = urllib.request.Request(API + path, data=json.dumps(body).encode(), method="POST",
                                 headers={"Authorization": "Bearer " + key, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        return json.loads(r.read())


def _post_multipart(path: str, fields: dict, files: list, key: str) -> dict:
    boundary = uuid.uuid4().hex
    parts = []
    for k, v in fields.items():
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    for name, filename, data, ctype in files:
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"; filename="{filename}"\r\n'
                     f"Content-Type: {ctype}\r\n\r\n".encode() + data + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    req = urllib.request.Request(API + path, data=b"".join(parts), method="POST",
                                 headers={"Authorization": "Bearer " + key,
                                          "Content-Type": "multipart/form-data; boundary=" + boundary})
    with urllib.request.urlopen(req, timeout=600) as r:
        return json.loads(r.read())


def _fallback_size(size: str) -> str:
    w, h = (int(x) for x in size.split("x"))
    return STANDARD["landscape"] if w > h * 1.1 else STANDARD["portrait"] if h > w * 1.1 else STANDARD["square"]


def generate(e: dict, key: str, model: str, extra: str, quality: str) -> bytes:
    prompt = e["prompt"] + (("\n" + extra) if extra else "")
    size = e["size"]
    for attempt in range(3):
        try:
            if e.get("ref"):
                refs = e["ref"] if isinstance(e["ref"], list) else [e["ref"]]   # one picture, or several
                files = [("image[]", os.path.basename(r), open(r, "rb").read(),
                          "image/webp" if r.endswith(".webp") else "image/png") for r in refs]
                res = _post_multipart("/images/edits", {"model": model, "prompt": prompt, "size": size,
                                                        "quality": quality, "n": "1"}, files, key)
            else:
                res = _post_json("/images/generations", {"model": model, "prompt": prompt, "size": size,
                                                         "quality": quality, "n": 1}, key)
            return base64.b64decode(res["data"][0]["b64_json"])
        except urllib.error.HTTPError as err:
            msg = err.read().decode(errors="replace")
            if err.code == 400 and "size" in msg.lower() and size != _fallback_size(size):
                print(f"  {e['id']}: misura {size} non accettata, provo {_fallback_size(size)}")
                size = _fallback_size(size)
                continue
            if "insufficient_quota" in msg or "credit_balance" in msg:
                raise RuntimeError("l'account OpenAI non ha crediti: aggiungili su platform.openai.com > Billing")
            if err.code in (429, 500, 502, 503) and attempt < 2:
                time.sleep(20 * (attempt + 1))
                continue
            raise RuntimeError(f"HTTP {err.code}: {msg[:400]}")
    raise RuntimeError("troppi tentativi")


# --- Into the game --------------------------------------------------------------------------

def _cover(img: Image.Image, w: int, h: int) -> Image.Image:
    k = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    x, y = (img.width - w) // 2, (img.height - h) // 2
    return img.crop((x, y, x + w, y + h))


def _fit(img: Image.Image, longest: int) -> Image.Image:
    k = longest / max(img.size)
    return img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS) if k < 1 else img


def _key_crop(img: Image.Image, pad: int = 8) -> Image.Image:
    if img.mode == "RGBA" and np.asarray(img)[..., 3].min() < 8:   # the model sent it see-through already
        rgba = np.asarray(img).copy()
        rgba[..., 3] = np.where(rgba[..., 3] < 24, 0, rgba[..., 3])   # its faint haze round the figure
        from scipy import ndimage
        lab, n = ndimage.label(rgba[..., 3] > 0)
        if n > 1:   # stray specks away from the figure
            sizes = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
            rgba[..., 3] *= np.isin(lab, 1 + np.nonzero(sizes >= sizes.max() * 0.02)[0])
    elif _on_white(img):
        rgba = _white_key(np.asarray(img.convert("RGB")).astype(np.float32))
    else:
        rgba = cut_sheet.key(np.asarray(img.convert("RGB")).astype(np.float32))
    ys, xs = np.nonzero(rgba[..., 3] > 12)
    if ys.size == 0:
        return Image.fromarray(rgba, "RGBA")
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, rgba.shape[0])
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, rgba.shape[1])
    return Image.fromarray(rgba[y0:y1, x0:x1], "RGBA")


def _on_white(img: Image.Image) -> bool:
    """Asked for see-through, the model sometimes paints a plain white ground instead."""
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    edge = np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3), a[:, :4].reshape(-1, 3), a[:, -4:].reshape(-1, 3)])
    return bool(((edge.min(1) > 225) & (np.ptp(edge, 1) < 25)).mean() > 0.9)


def _white_key(rgb: np.ndarray) -> np.ndarray:
    """Takes a white ground away: every near-white patch, also the small gaps between leaves and blades.
    Round them each pixel is a mix of white and the piece's own colour nearby: the mix is undone
    (alpha from how much white is in it), so no pale rim and no pale specks are left."""
    from scipy import ndimage
    mn, mx = rgb.min(-1), rgb.max(-1)
    ground = (mn > 205) & (mx - mn < 40)
    near = ndimage.binary_dilation(ground, iterations=3) & ~ground
    # Gaps too small to hold pure white: pale, greyish and much brighter than all round them.
    speck = (mn > 150) & (mx - mn < 60) & (mn > ndimage.median_filter(mn, 9) + 45)
    near |= ndimage.binary_dilation(speck, iterations=1) & ~ground
    sure = ~ndimage.binary_dilation(ground, iterations=3)          # the piece's colour, far from white
    w = ndimage.gaussian_filter(sure.astype(np.float32), 4)
    fg = np.dstack([ndimage.gaussian_filter(rgb[..., i] * sure, 4) for i in range(3)]) / np.maximum(w, 1e-3)[..., None]
    fg = np.where((w > 0.02)[..., None], fg, rgb.mean((0, 1)) * 0.5)
    d_c, d_f = 255.0 - rgb, np.maximum(255.0 - fg, 1.0)
    a = np.clip((d_c * d_f).sum(-1) / (d_f * d_f).sum(-1), 0.0, 1.0)   # c = a*fg + (1-a)*white
    a = np.where(near, a, np.where(ground, 0.0, 1.0))
    col = (rgb - (1.0 - a[..., None]) * 255.0) / np.maximum(a[..., None], 1e-3)
    col = np.where(near[..., None], np.clip(col, np.minimum(fg, rgb) - 30, None), rgb)
    rgba = np.dstack([np.clip(col, 0, 255), a * 255.0]).astype(np.uint8)
    lab, n = ndimage.label(rgba[..., 3] > 24)
    if n > 1:   # stray specks away from the piece
        sizes = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
        keep = np.isin(lab, 1 + np.nonzero(sizes >= sizes.max() * 0.02)[0])
        rgba[..., 3] = np.where(ndimage.binary_dilation(keep, iterations=2), rgba[..., 3], 0)
    # The see-through pixels take the colour of the nearest solid one: shrunk or blurred in the game,
    # the edge then blends into its own colour, not into a white rim.
    solid = rgba[..., 3] > 128
    if solid.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~solid, return_indices=True)
        thin = rgba[..., 3] <= 128
        rgba[..., :3] = np.where(thin[..., None], rgba[iy, ix, :3], rgba[..., :3])
    return rgba


def _despill(img: Image.Image) -> Image.Image:
    """Takes the green screen's reflection off the figure: green no higher than the mean of red and blue plus a
    quarter of their gap, so greys and warm firelit tones stay and yellow-green spill turns back to brown."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    r, b = a[..., 0], a[..., 2]
    a[..., 1] = np.minimum(a[..., 1], (r + b) * 0.5 + np.abs(r - b) * 0.25)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def place(e: dict) -> list:
    """Puts the raw file into assets/. Returns the files written."""
    p = e.get("place")
    if not p or not os.path.exists(e["out"]):
        return []
    img = Image.open(e["out"])
    written = []
    if p["kind"] == "cover":
        os.makedirs(os.path.dirname(p["to"]), exist_ok=True)
        _cover(img.convert("RGB"), *p["size"]).save(p["to"])
        written.append(p["to"])
    elif p["kind"] == "key":
        os.makedirs(os.path.dirname(p["to"]), exist_ok=True)
        cut = _key_crop(img)
        if p.get("despill"):
            cut = _despill(cut)
        _fit(cut, p.get("max", 1024)).save(p["to"])
        written.append(p["to"])
    elif p["kind"] == "sheet":
        cols, rows = p["cols"], p["rows"]
        rgb = img if img.mode == "RGBA" else img.convert("RGB")
        for i, name in enumerate(p["names"]):
            c, r = i % cols, i // cols
            inset = 6
            box = (round(c * rgb.width / cols) + inset, round(r * rgb.height / rows) + inset,
                   round((c + 1) * rgb.width / cols) - inset, round((r + 1) * rgb.height / rows) - inset)
            to = p["to"].format(name=name)
            os.makedirs(os.path.dirname(to), exist_ok=True)
            pad = 10**6 if p.get("whole_cell") else 4   # whole cell: every frame at the same scale and place
            cut = _key_crop(rgb.crop(box), pad)
            if p.get("despill"):
                cut = _despill(cut)
            _fit(cut, p.get("max", 256)).save(to)
            written.append(to)
    return written


# --- Contact sheet ----------------------------------------------------------------------------

def contact_sheet(entries: list, path: str, thumb: int = 420) -> None:
    have = [e for e in entries if os.path.exists(e["out"])]
    if not have:
        sys.exit("Nessuna immagine da mostrare.")
    cols = min(4, len(have))
    rows = (len(have) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * thumb, rows * (thumb + 28)), (40, 34, 30))
    d = ImageDraw.Draw(sheet)
    for i, e in enumerate(have):
        im = Image.open(e["out"]).convert("RGB")
        im.thumbnail((thumb - 8, thumb - 8))
        x, y = (i % cols) * thumb, (i // cols) * (thumb + 28)
        sheet.paste(im, (x + (thumb - im.width) // 2, y + 4 + (thumb - 8 - im.height) // 2))
        d.text((x + 6, y + thumb + 6), e["id"], fill=(240, 226, 184))
    sheet.save(path)
    print(f"{path}: {len(have)} immagini")


# --- Main -------------------------------------------------------------------------------------

def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--force", action="store_true", help="regenerate even if the file exists")
    ap.add_argument("--extra", default="", help="text added to the prompt (a correction)")
    ap.add_argument("--place", action="store_true", help="only put existing raw files into assets/")
    ap.add_argument("--sheet", default="", help="write a contact sheet of these entries")
    ap.add_argument("--models", action="store_true")
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--quality", default="high", choices=["low", "medium", "high"])
    ap.add_argument("--jobs", type=int, default=3)
    a = ap.parse_args()
    entries = load()

    if a.models:
        req = urllib.request.Request(API + "/models", headers={"Authorization": "Bearer " + api_key()})
        ids = sorted(m["id"] for m in json.loads(urllib.request.urlopen(req, timeout=60).read())["data"])
        print("\n".join(i for i in ids if "image" in i or "dall" in i))
        return
    if a.list:
        for e in entries:
            print(f"{'[x]' if os.path.exists(e['out']) else '[ ]'} {e['group']:9} {e['id']:24} {e['size']:10} {e['title']}")
        return
    chosen = select(entries, a.names)
    if a.sheet:
        contact_sheet(chosen, a.sheet)
        return
    if a.place:
        for e in chosen:
            for f in place(e):
                print("->", f)
        return
    todo = [e for e in chosen if a.force or not os.path.exists(e["out"])]
    print(f"Da generare: {len(todo)} immagini con {a.model} (qualità {a.quality}).")
    for e in todo:
        print(f"  {e['id']:24} {e['size']:10} -> {e['out']}" + ("  (con riferimento)" if e.get("ref") else ""))
    if a.dry_run or not todo:
        return
    key = api_key()
    os.makedirs(OLD, exist_ok=True)

    def run(e: dict) -> tuple:
        t0 = time.time()
        try:
            data = generate(e, key, a.model, a.extra, a.quality)
        except Exception as err:  # noqa: BLE001  (report and go on with the others)
            return e, None, str(err)
        os.makedirs(os.path.dirname(e["out"]), exist_ok=True)
        if os.path.exists(e["out"]):
            base = os.path.splitext(os.path.basename(e["out"]))[0]
            shutil.move(e["out"], f"{OLD}/{base}_{time.strftime('%Y%m%d-%H%M%S')}.png")
        open(e["out"], "wb").write(data)
        with open(LOG, "a") as log:
            log.write(json.dumps({"id": e["id"], "model": a.model, "quality": a.quality, "size": e["size"],
                                  "extra": a.extra, "time": time.strftime("%Y-%m-%d %H:%M:%S"),
                                  "seconds": round(time.time() - t0)}, ensure_ascii=False) + "\n")
        return e, place(e), ""

    failed = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, a.jobs)) as pool:
        for e, written, err in pool.map(run, todo):
            if err:
                failed += 1
                print(f"ERRORE {e['id']}: {err}")
            else:
                print(f"ok {e['id']} -> {e['out']}" + "".join(f"\n     -> {f}" for f in written))
    if failed:
        sys.exit(f"{failed} non riuscite")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Il Drago Vermiglio in volo sulla mappa, visto dall'alto: 4 pose su un foglio 2x2 (OpenAI, come
tools/gen_images.py), tagliate in assets/map/fauna/drago_<posa>.png (512 px, stessa scala).

  python3 -P tools/arte/mostri/drago/mappa.py           genera il foglio e lo taglia
  python3 -P tools/arte/mostri/drago/mappa.py --place   solo il taglio
"""
import json
import os
import sys
import time

sys.path.insert(0, "tools")
import gen_images as G  # noqa: E402

OUT = "art_src/mostri/drago/mappa_foglio.png"
NAMES = ["drago_planata", "drago_ali_su", "drago_ali_giu", "drago_ruggito"]
PROMPT = (
    "Game sprite sheet on a chroma-key green screen, 2x2 grid. Hand-painted realistic dark-fantasy illustration, "
    "natural muted colors, soft daylight from the top left, one creature per cell, each centered in its cell with a "
    "wide margin, all four exactly the same size and the same style, no cell borders. "
    "A huge red dragon seen from directly above (top-down view, as a bird's-eye map would show it), flying toward "
    "the right edge (head on the right, tail on the left): deep crimson scales darker almost black along the back, a "
    "row of spines along the neck, back and tail, two long swept-back horns, big bat-like wings with dark red "
    "membranes, a long tail. "
    "Top left: 1) gliding, both wings fully spread flat and wide, the tail straight behind. "
    "Top right: 2) the same dragon, wings raised and swept forward in the up-stroke, seen from above (the wings "
    "look shorter and narrower). "
    "Bottom left: 3) the same dragon, wings swept fully down and back in the down-stroke. "
    "Bottom right: 4) the same dragon gliding with wings spread, the neck stretched forward and the jaws wide open "
    "in a roar, a faint orange glow in the throat. "
    "The background of the whole sheet is one flat uniform pure chroma-key green (#00FF00) everywhere, edge to "
    "edge: no black, no dark areas, no glow, no halo, no vignette, no shadows, no ground, no fire, no smoke, no text.")
ENTRY = {"id": "drago_mappa", "prompt": PROMPT, "size": "1536x1536", "out": OUT,
         "place": {"kind": "sheet", "cols": 2, "rows": 2, "names": NAMES, "to": "assets/map/fauna/{name}.png",
                   "max": 512, "whole_cell": True}}


def main() -> None:
    if "--place" not in sys.argv:
        t0 = time.time()
        data = G.generate(ENTRY, G.api_key(), G.DEFAULT_MODEL, "", "high")
        open(OUT, "wb").write(data)
        with open(G.LOG, "a") as log:
            log.write(json.dumps({"id": ENTRY["id"], "model": G.DEFAULT_MODEL, "quality": "high", "size": ENTRY["size"],
                                  "extra": "", "time": time.strftime("%Y-%m-%d %H:%M:%S"),
                                  "seconds": round(time.time() - t0)}, ensure_ascii=False) + "\n")
    for f in G.place(ENTRY):
        print(f)


if __name__ == "__main__":
    main()

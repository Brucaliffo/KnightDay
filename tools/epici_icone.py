#!/usr/bin/env python3
"""Cuts the epic pieces' icon sheets (made with ChatGPT from the prompts in the conversation of
December 2026: 3x2 on flat green) into assets/ui/negozio/<id>.png, as gen_images.py does for the
shop's sheets.

  art_src/ui/epici_<land>.png: spada, spadone, ascia, mazza, scudo, piastre (reading order)
  art_src/ui/epici_anelli.png: the six epic rings (world_sim.gd EPIC_RINGS order)
  art_src/ui/anelli_comuni.png: the four plain rings, 2x2 (vita, vigore / forza, brace)

Usage (from the project folder):  python3 -P tools/epici_icone.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_images  # noqa: E402

LANDS = ["palude", "rovine", "foresta", "monti"]
PIECES = ["spada", "spadone", "ascia", "mazza", "scudo", "piastre"]
# Like the plain greatsword's picture, the greatswords have the hilt at the top right
# (gear_icons.gd TURN stands them tip up from there).
RINGS = ["anello_cuore", "anello_fiato", "anello_furia", "anello_drago", "anello_quercia", "anello_lupo"]
PLAIN_RINGS = ["anello_vita", "anello_vigore", "anello_forza", "anello_brace"]


def main() -> None:
    sheets = [(f"art_src/ui/epici_{z}.png", [f"{p}_{z}" for p in PIECES]) for z in LANDS]
    sheets.append(("art_src/ui/epici_anelli.png", RINGS))
    sheets.append(("art_src/ui/anelli_comuni.png", PLAIN_RINGS))
    for src, names in sheets:
        cols, rows = (2, 2) if len(names) == 4 else (3, 2)
        e = {"out": src, "place": {"kind": "sheet", "cols": cols, "rows": rows, "names": names,
                                   "to": "assets/ui/negozio/{name}.png", "max": 256}}
        for f in gen_images.place(e):
            print(f)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Proposte dell'immagine di partenza del Drago Vermiglio in arena (OpenAI, come tools/gen_images.py).

  python3 -P tools/arte/mostri/drago/proposte.py [A B ...]

Scrive art_src/mostri/drago/proposte/<id>.png e registra ogni chiamata in art_src/gen_log.jsonl.
"""
import concurrent.futures
import json
import os
import sys
import time

sys.path.insert(0, "tools")
import gen_images as G  # noqa: E402

BASE = ("Side view of a colossal red dragon for a 2D fighting game, hand-painted realistic dark-fantasy "
        "illustration, natural muted colors, soft light from the top left. The dragon is so huge that only "
        "its front half fits in the picture: its body comes into the picture from the LEFT edge, cut off by "
        "the left border (the back, hind legs, rest of the wings and tail are outside the picture, beyond the "
        "left edge). We see its long muscular neck, the horned head facing RIGHT, the deep chest, the big "
        "front leg with long black talons planted on the ground at the bottom of the picture, and the "
        "leading edge of one folded wing rising behind the shoulders. The head is held high, about a "
        "quarter from the top, with the jaws closed, a faint ember glow between the teeth and in the "
        "throat. The right half of the picture is empty, for the knight it fights (a knight would come up "
        "only to its knee). Strictly side view, the head in profile looking right. ")
END = ("Flat uniform pure chroma-key green background (#00FF00) everywhere around it, edge to edge: no "
       "ground, no shadow, no smoke, no fire, no glow on the background, no vignette, no text, no frame.")
PROPOSTE = {
    "A_cresta": "Deep crimson scales, darker almost black along the back, a row of sharp spines from the head "
                "down the neck, two long swept-back horns, a bony brow, a lighter dull-orange armoured belly "
                "plating on the throat and chest. Old, scarred and heavy.",
    "B_cornuto": "Blood-red scales with a bronze sheen at the edges, a heavy blunt head crowned with many short "
                 "curved horns like a crown, a frill of torn skin under the jaw, thick plated belly scales the "
                 "color of old brick, scars and broken spines along the neck. Massive and ancient.",
}


def main() -> None:
    names = sys.argv[1:] or list(PROPOSTE)
    key = G.api_key()

    def run(n: str) -> str:
        t0 = time.time()
        e = {"id": "drago_" + n, "prompt": BASE + PROPOSTE[n] + " " + END, "size": "1536x1024"}
        data = G.generate(e, key, G.DEFAULT_MODEL, "", "high")
        out = f"art_src/mostri/drago/proposte/{n}.png"
        open(out, "wb").write(data)
        with open(G.LOG, "a") as log:
            log.write(json.dumps({"id": e["id"], "model": G.DEFAULT_MODEL, "quality": "high", "size": e["size"],
                                  "extra": "", "time": time.strftime("%Y-%m-%d %H:%M:%S"),
                                  "seconds": round(time.time() - t0)}, ensure_ascii=False) + "\n")
        return out

    with concurrent.futures.ThreadPoolExecutor(len(names)) as ex:
        for out in ex.map(run, names):
            print(out)




# Ritocco di A_cresta (testa più grossa): python3 -P tools/arte/mostri/drago/proposte.py --ritocco
RITOCCO = ("Keep this exact red dragon, same pose, same colors, same scales, same spines and horns style, same "
           "framing cut by the left edge, same flat chroma-key green background (#00FF00). Change only the head: "
           "{how} The neck stays as it is and widens smoothly into the bigger head. Strictly side view, head in "
           "profile looking right, jaws closed, faint ember glow between the teeth.")
RITOCCHI = {
    # Seconda prova (A2 e A3 venivano enormi): solo un po' più grossa.
    "A4_un_quarto": "make the head only slightly bigger, about a fifth larger than now, a little deeper snout and "
                    "slightly heavier jaws; a subtle change, it must not look oversized.",
    "A5_un_terzo": "make the head a little bigger, about a third larger than now, a slightly longer and deeper snout "
                   "and a stronger jaw; a moderate change, it must not look oversized.",

    "A2_testa": "make the head clearly bigger and heavier, about one and a half times its size now, with a longer "
                "deeper snout, massive jaws and a thick lower jaw, so it is in proportion with the huge chest.",
    "A3_testona": "make the head much bigger and more brutal, about twice its size now, a broad heavy skull, a long "
                  "deep snout and huge jaws, a strong jaw line with big teeth showing at the edge, the horns as "
                  "long as now, so it looks powerful against the huge chest.",
}


def ritocco() -> None:
    key = G.api_key()

    def run(n: str) -> str:
        t0 = time.time()
        e = {"id": "drago_" + n, "prompt": RITOCCO.format(how=RITOCCHI[n]), "size": "1536x1024",
             "ref": "art_src/mostri/drago/proposte/A_cresta.png"}
        data = G.generate(e, key, G.DEFAULT_MODEL, "", "high")
        out = f"art_src/mostri/drago/proposte/{n}.png"
        open(out, "wb").write(data)
        with open(G.LOG, "a") as log:
            log.write(json.dumps({"id": e["id"], "model": G.DEFAULT_MODEL, "quality": "high", "size": e["size"],
                                  "extra": "ritocco di A_cresta", "time": time.strftime("%Y-%m-%d %H:%M:%S"),
                                  "seconds": round(time.time() - t0)}, ensure_ascii=False) + "\n")
        return out

    with concurrent.futures.ThreadPoolExecutor(2) as ex:
        for out in ex.map(run, [n for n in RITOCCHI if n in sys.argv] or RITOCCHI):
            print(out)


if __name__ == "__main__":
    ritocco() if "--ritocco" in sys.argv else main()

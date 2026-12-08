#!/usr/bin/env python3
"""The control charts as entries in tools/art_manifest.json, then generate with
    python3 -P tools/gen_images.py comandi

Twelve charts: keyboard right-handed / left-handed, PlayStation-style pad and Xbox-style pad (in a
fight / on the map and in the backpack), each in Italian and in English. Files in assets/ui/comandi/:
<name>.png (Italian) and <name>_en.png (English), name one of tastiera_destra, tastiera_sinistra,
pad_ps_scontro, pad_ps_mappa, pad_xbox_scontro, pad_xbox_mappa.

In a fight left/right turn the knight, Shift (L2/LT on the pad) held makes him step back.
The keys are the ones of scripts/controls.gd (SCHEMES) and scripts/main.gd (pad buttons): change
them there first, then here, then regenerate (--force).
"""
import json

MANIFEST = "tools/art_manifest.json"

LANG_NAME = {"it": "Italian", "en": "English"}


def style(lang):
    return ("Game controls reference chart, dark medieval fantasy, drawn in brown and black ink on a sheet of aged cream "
            "parchment with stains, worn edges and a thin hand-inked border, like a page of a knight's manual. "
            "Clean, very legible, flat front view, everything centered with generous margins. "
            "Every label is short, written in a clear serif book hand in dark brown ink, spelled EXACTLY as given in "
            f"quotes, {LANG_NAME[lang]}, no other words anywhere. Thin ink leader lines go from each highlighted key or button "
            "to its label. Keys or buttons not mentioned are drawn faint and unlabelled.")


# Every word on the charts, per language.
W = {
    "it": {"destra": "Destrorsi", "sinistra": "Mancini", "move": "Muovi", "interact": "Interagisci", "attack": "Colpo",
           "block": "Parata", "dodge": "Schivata", "inventory": "Zaino", "menu": "Menu", "bash": "Spallata",
           "thrust": "Affondo (con {b})", "use": "Usa", "back": "Indietro", "sell": "Vendi", "diary": "Diario",
           "combo": "Avanti + {a}: affondo   {k} + {a}: spallata   {t}: gira   Shift + {t}: arretra",
           "retreat": "Arretra (tieni)", "turn": "Muovi / gira",
           "pad_fight": "Pad - Combattimento", "pad_map": "Pad - Mappa e zaino"},
    "en": {"destra": "Right-handed", "sinistra": "Left-handed", "move": "Move", "interact": "Interact", "attack": "Strike",
           "block": "Block", "dodge": "Dodge", "inventory": "Backpack", "menu": "Menu", "bash": "Shoulder bash",
           "thrust": "Thrust (with {b})", "use": "Use", "back": "Back", "sell": "Sell", "diary": "Diary",
           "combo": "Forward + {a}: thrust   {k} + {a}: shoulder bash   {t}: turn   Shift + {t}: back off",
           "retreat": "Back off (hold)", "turn": "Move / turn",
           "pad_fight": "Pad - Combat", "pad_map": "Pad - Map and backpack"},
}

PADS = {
    "ps": {"look": "A generic modern twin-stick gamepad with no brand or logo, seen from the front and slightly from above "
                   "so the shoulder buttons show; its two sticks sit side by side below the face buttons and the d-pad, "
                   "and its four face buttons on the right are marked with a cross, a circle, a square and a triangle.",
           "rb": "R1", "lb": "L1", "lt": "L2", "a": "cross", "b": "circle", "x": "square", "y": "triangle",
           "start": "the Options button (right of the touchpad)", "select": "the Share button (left of the touchpad)"},
    "xbox": {"look": "A generic modern gamepad in the Xbox layout with no brand or logo, seen from the front and slightly "
                     "from above so the bumpers show: offset sticks (the left stick high on the left, the d-pad low on the "
                     "left, the right stick low on the right), and four round face buttons on the right marked with the "
                     "letters A (bottom), B (right), X (left) and Y (top), all in plain ink with no colours.",
             "rb": "RB", "lb": "LB", "lt": "LT", "a": "A", "b": "B", "x": "X", "y": "Y",
             "start": "the Menu button (three lines, right of centre)", "select": "the View button (two squares, left of centre)"},
}


def keyboard(lang, hand):
    w = W[lang]
    if hand == "destra":
        keys = (f"W, A, S, D with one label \"{w['move']}\"; E labelled \"{w['interact']}\"; "
                f"J labelled \"{w['attack']}\"; K labelled \"{w['block']}\"; L labelled \"{w['dodge']}\"; "
                f"I labelled \"{w['inventory']}\"; the left Shift key labelled \"{w['retreat']}\"; the space bar labelled \"{w['dodge']}\"; Esc labelled \"{w['menu']}\". ")
        combo = w["combo"].format(a="J", k="K", t="A/D")
    else:
        keys = (f"the four arrow keys with one label \"{w['move']}\"; F labelled \"{w['attack']}\"; "
                f"D labelled \"{w['block']}\"; S labelled \"{w['dodge']}\"; E labelled \"{w['inventory']}\"; "
                f"R labelled \"{w['interact']}\"; the left Shift key labelled \"{w['retreat']}\"; Enter labelled \"{w['interact']}\"; Esc labelled \"{w['menu']}\". ")
        combo = w["combo"].format(a="F", k="D", t="←/→")
    return (style(lang) + "\n"
            f"A full computer keyboard drawn from above. Title at the top: \"{w[hand]}\". "
            f"Highlighted in warm gold: {keys}Small note under the title: \"{combo}\".")


def pad(lang, kind, page):
    w, p = W[lang], PADS[kind]
    if page == "scontro":
        title = w["pad_fight"]
        labels = (f"left stick \"{w['turn']}\"; {p['lt']} \"{w['retreat']}\"; {p['rb']} \"{w['attack']}\"; {p['lb']} \"{w['block']}\"; "
                  f"{p['a']} button \"{w['dodge']}\"; {p['b']} button \"{w['bash']}\"; "
                  f"{p['x']} button \"{w['thrust'].format(b=p['rb'])}\"; {p['start']} \"{w['menu']}\".")
    else:
        title = w["pad_map"]
        labels = (f"left stick \"{w['move']}\"; {p['a']} button \"{w['interact']}\"; {p['y']} button \"{w['inventory']}\"; "
                  f"{p['x']} button \"{w['use']}\"; {p['b']} button \"{w['back']}\"; {p['lb']} \"{w['sell']}\"; "
                  f"{p['select']} \"{w['diary']}\"; {p['start']} \"{w['menu']}\".")
    return style(lang) + "\n" + p["look"] + f" Title at the top: \"{title}\". Labels: {labels}"


ENTRIES = []
for lang in ["it", "en"]:
    sfx = "" if lang == "it" else "_en"
    jobs = [(f"tastiera_{h}", f"Tastiera, {h}", keyboard(lang, h)) for h in ["destra", "sinistra"]]
    jobs += [(f"pad_{k}_{pg}", f"Pad {k}, {pg}", pad(lang, k, pg)) for k in ["ps", "xbox"] for pg in ["scontro", "mappa"]]
    for name, title, prompt in jobs:
        ENTRIES.append((f"comandi_{name}{sfx}", f"{title} ({lang})", prompt, "1536x1024",
                        f"art_src/ui/comandi/{name}{sfx}.png", None,
                        {"kind": "cover", "size": [1536, 1024], "to": f"assets/ui/comandi/{name}{sfx}.png"}))

manifest = json.load(open(MANIFEST))
manifest = [e for e in manifest if e["group"] != "comandi"]
for iid, title, prompt, size, out, ref, place in ENTRIES:
    manifest.append({"id": iid, "group": "comandi", "title": title, "prompt": prompt, "size": size,
                     "out": out, "place": place, "ref": ref})
open(MANIFEST, "w").write(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
print("comandi:", len(ENTRIES), "immagini nel manifest")

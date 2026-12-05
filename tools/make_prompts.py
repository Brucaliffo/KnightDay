#!/usr/bin/env python3
"""Build docs/art/prompt-completi.md (every prompt, copy-ready) from docs/art/mostri-e-arene.md.

Usage:  python3 -P tools/make_prompts.py   (run from the project folder)
Monster attacks, defences and deaths are in the M table below.
"""
import re
guide = open('docs/art/guida-grafica.md').read()
STYLE_BG = re.search(r"## 2\. Stile.*?```text\n(.*?)```", guide, re.S).group(1).strip()
brief = open('docs/art/mostri-e-arene.md').read()
STILL_STYLE = ("Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody lighting, "
               "painterly brush strokes, consistent with a grim knightly game.")
END = ("Static camera, full body always in frame with space above the head, flat solid green background, "
       "no shadows, no camera movement. Smooth continuous motion, video at 24 frames per second, 2 to 3 seconds long.")
# id, zone, level, name, look (from brief), attack, strong, defence (None / ("block", what) / ("dodge", text)), death, floating
M = [
 ("strega", "Palude", 1, "Strega delle torbe", "a swing of her crooked staff", "a burst of yellowish swamp gas blown from her lantern toward the front", ("dodge", "It quickly hops backward to dodge, then returns to its fighting stance."), None, False),
 ("annegato", "Palude", 2, "Annegato", "a hooking slash of the rusty boat hook", "a gush of murky swamp water and weed, vomited forward onto an enemy in front of it (the enemy is not shown)",("block", "the haft of its boat hook held across the body"), None, False),
 ("melmoide", "Palude", 3, "Melmoide", "a heavy punch of its mud fist", "a two-handed overhead smash of both mud fists",("block", "both heavy mud arms crossed in front of its body"), "It is badly wounded: it sags, loses its shape and collapses into a shapeless heap of mud and bones on the ground, then lies still.", False),
 ("scheletro", "Rovine", 1, "Scheletro", "a downward slash of its rusty sword", "a shield charge: it lowers its sword, pulls the round shield back to its shoulder and crouches, then lunges forward and rams the shield into an enemy in front of it with its whole body weight (the enemy is not shown); the sword stays low and does not swing", ("block", "its cracked round shield"), "It is badly wounded: it staggers and falls apart into a pile of bones on the ground, the sword and shield dropping beside it.", False),
 ("spettro", "Rovine", 2, "Spettro", "a sweeping cut of its spectral sickle", "a wide spinning sweep of the sickle, turning around once", ("dodge", "It quickly glides backward to dodge, then returns to its fighting stance."), "It is badly wounded: it shudders, shrinks and crumbles into a heap of tattered grey cloth on the ground, then lies still.", True),
 ("cavaliere_caduto", "Rovine", 3, "Cavaliere caduto", "a downward slash of its greatsword", "a huge overhead blow of the greatsword with both hands", ("block", "its greatsword held across the body"), None, False),
 ("spinoso", "Foresta", 1, "Spinoso", "a raking swipe of its thorn claws", "curling into a thorny ball and rolling forward, then uncurling", ("dodge", "It quickly jumps backward to dodge, then returns to its fighting stance."), "It is badly wounded: it cracks and falls apart into a pile of dry branches and thorns on the ground, then lies still.", False),
 ("lupo_mannaro", "Foresta", 2, "Lupo mannaro", "a raking slash of its claws", "a leap forward with jaws wide open and claws out", ("dodge", "It quickly jumps backward to dodge, then returns to its fighting stance."), None, False),
 ("cornuto", "Foresta", 3, "Cornuto del bosco", "a sweeping blow of its tree-limb arm", "a charge forward with its head lowered and antlers first", ("block", "both wooden arms crossed in front of its body"), "It is badly wounded: it creaks, falls to its knees and topples over, breaking into a heap of dark wood and moss on the ground, then lies still.", False),
 ("orco", "Monti", 1, "Orco", "a swing of its iron-studded club", "a huge overhead smash of the club with both hands", ("block", "its club held across the body with both hands"), None, False),
 ("troll", "Monti", 2, "Troll", "a swing of the boulder held in both hands", "a heavy stomp that shakes the ground, raising dust and pebbles", ("block", "the boulder in both hands in front of its chest like a shield"), None, False),
 ("guardiano", "Monti", 3, "Guardiano di pietra", "a straight punch of its stone fist", "slamming both stone fists into the ground", ("block", "both stone arms crossed in front of its body"), "It is badly wounded: it cracks all over and falls apart into a pile of stones on the ground, the runes going dark.", False),
]
looks = dict(re.findall(r"- \*\*(.+?)\*\*: `(.+?)`", brief))
import json, os
# Still images that tools/gen_images.py can generate by API (clips are videos: made by hand).
# size: what to ask for; out: the raw file in art_src/; place: how it goes into the game.
manifest = []
def img(iid, group, title, prompt, size, out, place=None, ref=None):
    manifest.append({"id": iid, "group": group, "title": title, "prompt": prompt, "size": size,
                     "out": out, "place": place, "ref": ref})
out = []
w = out.append
w("# Tutti i prompt, pronti da copiare\n")
w("Generato da `docs/art/mostri-e-arene.md` (lì ci sono le spiegazioni). Ogni blocco si copia così com'è.\n")
w("**Come consegnarli**: metti i file in `art_src/mostri/<id>/` con il nome della clip "
  "(per esempio `art_src/mostri/scheletro/attacco.mp4`, l'immagine ferma `scheletro.png`), "
  "e gli sfondi in `art_src/sfondi/<luogo>_<n>.png` (per esempio `tana_palude_2.png`). "
  "Oppure mandameli in chat come finora. Spunta le caselle man mano.\n")
w("**Le clip vanno generate e scaricate come video mp4** (24–30 fotogrammi al secondo), non come GIF: "
  "la GIF tiene solo 8–9 pose e l'animazione va a scatti. Va bene solo il file scaricato direttamente dal "
  "generatore; un mp4 ricavato da una GIF ha le stesse 8–9 pose ripetute e non serve.\n")
w("**Risoluzione**: si sceglie nelle impostazioni del generatore, non nel prompt (scriverla nel testo non cambia niente). "
  "Metti la più alta disponibile, almeno **720p** (1280×720), formato orizzontale 3:2 o 16:9. "
  "Il mostro deve risultare alto almeno 300 pixel; sotto, in gioco viene ingrandito e si vede sfocato. "
  "Se il generatore esporta solo GIF, cerca l'opzione di qualità o dimensione massima.\n")
w("**Ordine**: prima lo Scheletro (pilota), poi gli altri mostri; gli sfondi quando vuoi, in parallelo.\n")
w("## Indice\n")
for m in M:
    w(f"- [{m[3]}](#{m[0]}) — {m[1]}, liv. {m[2]}")
w("- [Sfondi delle tane](#sfondi-delle-tane)\n- [Sfondi all'aperto](#sfondi-allaperto)")
w("- [Armi del cavaliere](#armi) — ascia, mazza, spada e scudo")
w("- [Piazze dei villaggi](#piazze) — dove si cammina tra le botteghe")
w("- [Mercanti](#mercanti) — la scena dentro la bottega")
w("- [Icone dei negozi](#icone-negozi)")
w("- [Mappa: avamposti e cavallo](#mappa-extra)\n")
for (mid, zone, lv, name, atk, strong, dfn, death, floating) in M:
    look = looks[name]
    w(f'<a id="{mid}"></a>\n## {name} — {zone}, liv. {lv}  (`{mid}`)\n')
    w("### [ ] Immagine ferma (1:1 o 2:3), da usare come riferimento per tutte le clip\n")
    pose = "floating in a fighting pose" if floating else "standing in a fighting stance"
    still = (f"{STILL_STYLE}\nFull body side view of {look}, facing right, {pose}, whole body visible with margin around it. "
             "Flat solid pure green background (#00FF00), no shadow on the background, no green on the creature, no text.")
    w("```text\n" + still + "\n```\n")
    if not os.path.isdir(f"assets/characters/monsters/{mid}"):   # reference for the clips, only for monsters still to do
        img(f"mostro_{mid}", "mostri", f"{name}: immagine ferma", still, "1024x1536", f"art_src/mostri/{mid}/{mid}.png")
    start = "Side view of the same creature from the reference image, facing right."
    clips = []
    if floating:
        clips.append(("guardia", "It hovers in place in its fighting pose, the shroud swaying slowly, rising and falling a little. Seamless loop."))
        clips.append(("camminata", "It drifts forward in place at a steady pace, as if on a treadmill, the shroud trailing behind, the body does not move across the frame. Seamless loop."))
    else:
        clips.append(("guardia", "It stands in place in its fighting stance, breathing slowly, small natural movements, weight shifting slightly. Feet stay planted. Seamless loop."))
        clips.append(("camminata", "It walks forward in place at a steady fighting pace, as if on a treadmill, the body does not move across the frame. Seamless loop."))
    clips.append(("attacco", f"It winds up and strikes forward once with {atk}, then returns to its fighting stance."))
    clips.append(("attacco_forte", f"It slowly winds up a big, clearly visible charged attack, holding the pose for a moment, then unleashes {strong}, then recovers to its fighting stance."))
    clips.append(("colpito", "It is struck by a heavy blow from the front: it recoils backward, staggers, then recovers to its fighting stance."))
    clips.append(("morte", death or "It is badly wounded: it staggers, collapses to the ground and lies still."))
    if dfn:
        if dfn[0] == "block":
            clips.append(("difesa", f"It raises {dfn[1]} to block a blow from the front, holds the block, then lowers it back to its fighting stance."))
        else:
            clips.append(("difesa", dfn[1]))
    for clip, action in clips:
        w(f"### [ ] `{clip}`\n")
        w("```text\n" + f"{start} {action} {END}\n```\n")
places_l = ["tana_palude", "tana_rovine", "tana_foresta", "tana_monti"]
places_o = ["palude", "rovine", "foresta", "monti"]
rows = {}
for line in brief.splitlines():
    m = re.match(r"\| `(\w+)` \| (.*) \|$", line)
    if m:
        cells = [c.strip() for c in m.group(2).split(" | ")]
        rows[m.group(1)] = cells
def bg_section(title, anchor, places):
    w(f'<a id="{anchor}"></a>\n## {title}\n')
    w("Formato 32:15 (se lo strumento arriva solo a 3:2, allarga poi i lati). Allega lo sfondo della foresta "
      "come riferimento di stile. Midjourney: aggiungi `--ar 32:15 --style raw`.\n")
    for p in places:
        for i, cell in enumerate(rows[p], 1):
            scene = re.search(r"`(SCENE:.*?)`", cell)
            if not scene:
                w(f"### [x] `{p}` {i} — c'è già\n")
                continue
            w(f"### [ ] `{p}` {i}\n")
            w("```text\n" + STYLE_BG + "\n" + scene.group(1) + "\n```\n")
            img(f"{p}_{i}", "sfondi", f"Sfondo {p} {i}", STYLE_BG + "\n" + scene.group(1), "2560x1200",
                f"art_src/sfondi/{p}_{i}.png", {"kind": "cover", "size": [2560, 1200], "to": f"assets/backgrounds/{p}/{i}/full.png"})
bg_section("Sfondi delle tane", "sfondi-delle-tane", places_l)
bg_section("Sfondi all'aperto", "sfondi-allaperto", places_o)

# --- Weapons for the knight (same clip names as assets/characters/knight_sprites/) ---------
WEAPONS = [
 ("ascia", "Ascia da battaglia", "a heavy two-handed battle axe with a long dark wooden haft and a wide curved iron blade",
  "a two-handed downward chop of the axe from high above onto the neck of a kneeling enemy in front of him (the enemy is not shown)"),
 ("mazza", "Mazza ferrata", "a heavy two-handed flanged iron mace with a long wooden haft wrapped in leather",
  "a crushing two-handed overhead blow of the mace onto a kneeling enemy in front of him (the enemy is not shown)"),
 ("spada_scudo", "Spada e scudo", "an arming sword in the right hand and a heater shield painted plain off-white (blank, no emblem) strapped on the left arm",
  "a final downward thrust of the sword into a kneeling enemy in front of him (the enemy is not shown)"),
]
KSTART = "Side view of the same armored knight from the reference image, facing right, holding {w}."
KEND = ("Static camera, full body always in frame with space above the head, flat solid green background, "
        "no shadows, no camera movement. Smooth continuous motion, video at 24 frames per second, 2 to 3 seconds long.")
w('<a id="armi"></a>\n## Armi del cavaliere\n')
w("Riferimento: l'immagine del cavaliere che c'è già (`art_src/knight/knight_green.webp`). Prima l'immagine "
  "ferma con l'arma nuova, poi le clip partendo da quella. Le clip hanno gli stessi nomi di quelle dello "
  "spadone; `crollo_decapitato` lo creo io. Consegna in `art_src/armi/<id>/<clip>.mp4`.\n")
for wid, wname, wdesc, exe in WEAPONS:
    shield = wid == "spada_scudo"
    w(f"### {wname} (`{wid}`)\n")
    w("#### [ ] Immagine ferma (2:3)\n")
    wstill = (f"{STILL_STYLE}\nFull body side view of the same armored knight from the reference image, facing right, "
              f"now holding {wdesc}, standing in a ready guard, whole body visible with margin around it. Same armor, same cloak. "
              "Flat solid pure green background (#00FF00), no shadow on the background, no text.")
    w("```text\n" + wstill + "\n```\n")
    img(f"arma_{wid}", "armi", f"Cavaliere con {wname.lower()}", wstill, "1024x1536", f"art_src/armi/{wid}/{wid}.png",
        ref="art_src/knight/knight_green.webp")
    W = "the shield" if shield else "the weapon"
    acts = [
     ("guardia", f"He stands in place in a ready guard, breathing slowly: chest rises and falls, shoulders shift slightly, weight moves gently between the feet. Feet stay planted. Calm, alert, heavy armor. Seamless loop."),
     ("camminata", "He walks forward in place in his ready guard at a steady fighting pace, as if on a treadmill, the body does not move across the frame. Seamless loop."),
     ("parata", "He raises the shield in front of his body to block a blow from the front, braces behind it, holds the block, then lowers it back to his guard." if shield else
                "He lifts the weapon horizontally above his head with both hands in a high hanging guard to block a blow from above, holds the block, then lowers it back to his guard."),
     ("schivata", "He quickly leaps backward to dodge a blow, landing balanced, then returns to his guard."),
     ("colpito", "He is struck by a heavy blow from the front: he recoils, staggers back one step, then recovers to his guard."),
     ("fendente", "He winds up and delivers one strong downward diagonal blow from high right to low left, then returns to his guard."),
     ("rovescio", "He delivers one fast horizontal backhand swing from left to right, then returns to his guard."),
     ("pesante", "He slowly raises the weapon high above his head, holds the pose for a moment, then brings it down in one tremendous overhead blow, then recovers to his guard." if not shield else
                 "He slowly raises the sword high above his head, shield held low, holds the pose for a moment, then brings the sword down in one tremendous overhead blow, then recovers to his guard."),
     ("affondo", "He lunges forward with one long step and thrusts the sword straight ahead, then steps back to his guard." if shield else
                 "He lunges forward with one long step and jabs the head of the weapon straight ahead, then steps back to his guard."),
     ("spallata", "He takes a short step forward and slams the shield forward in a violent shield bash, then returns to his guard." if shield else
                  "He takes a short step forward and rams forward with his shoulder, then returns to his guard."),
     ("inginocchio", "He is badly wounded: he sways, drops heavily to both knees and stays kneeling, the weapon lowered, swaying slightly."),
     ("crollo", "Kneeling on both knees on the ground, he sways, his whole body goes limp like he fainted, and he slowly slumps over and slides down to lie on his side on the ground, the weapon dropping beside him. He ends lying still."),
     ("esecuzione", f"He steps forward and delivers {exe}, then stands still, breathing heavily."),
     ("vittoria", "He celebrates: he raises the weapon high above his head in triumph, then lowers it and rests it proudly, standing tall."),
    ]
    for clip, act in acts:
        w(f"#### [ ] `{clip}`\n")
        w("```text\n" + KSTART.format(w=wdesc) + " " + act + " " + KEND + "\n```\n")

w('<a id="piazze"></a>\n## Piazze dei villaggi\n')
w("Entrando in un avamposto o nel castello si cammina in una piazza vista dall'alto a 3/4 (come la mappa) e si va "
  "alle porte delle botteghe. **16:9, almeno 1920×1080, sfondo dipinto (niente verde), nessuna persona.** "
  "Le botteghe vanno sempre negli stessi posti, il gioco ci mette le porte: **forgia in alto a sinistra, stalla in alto a destra, "
  "erborista sul lato sinistro, taverna sul lato destro, pozzo al centro, cancello aperto in basso al centro**. "
  "Se il generatore le sposta un po' non importa: dopo misuro le porte sul dipinto. "
  "Consegna in `art_src/villaggi/<id>.png`.\n")
SQUARE = ("Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody warm lighting, painterly brush strokes, "
          "consistent with a grim knightly game. Seen from above at a 3/4 top-down angle, like a game map, wide 16:9 view of a small "
          "cobbled village square, no people, no animals, no text. Layout: two shop buildings along the top edge with their doors facing "
          "down onto the square (top left: a blacksmith forge with an anvil sign hanging over the door and a glowing chimney; top right: "
          "a stable with a horseshoe sign and a hay loft), one shop on the left edge with its door facing right (a herbalist with a "
          "mortar-and-pestle sign, herbs drying under the eaves), one shop on the right edge with its door facing left (a tavern with "
          "a tankard sign and warm lit windows), a round stone well in the middle of the square, an open wooden gate in the middle of "
          "the bottom edge. The middle of the square is open and walkable.")
for sid, sname, desc in [
    ("piazza_palude", "Piazza della Palude", "A swamp village on stilts and boardwalks over dark water, mossy timber houses, reeds and fog, a wooden well with a bucket."),
    ("piazza_rovine", "Piazza delle Rovine", "A village built among ancient broken marble columns and ruins, pale stone houses patched with timber, dust and weeds between the cobbles."),
    ("piazza_foresta", "Piazza della Foresta", "A forest village under tall dark trees, log houses with mossy shingle roofs, roots and ferns at the edges of the square."),
    ("piazza_monti", "Piazza dei Monti", "A mountain village of grey stone houses with heavy slate roofs, patches of snow, a cliff and pine trees behind."),
    ("cortile_castello", "Cortile del castello", "The inner courtyard of a stone castle: high battlements around, the four shops built against the walls, banners without emblems, the castle gate at the bottom."),
]:
    w(f"### [ ] {sname} (`{sid}`)\n")
    w("```text\n" + SQUARE + "\n" + desc + "\n```\n")
    img(sid, "piazze", sname, SQUARE + "\n" + desc, "1920x1088", f"art_src/villaggi/{sid}.png",
        {"kind": "cover", "size": [1280, 720], "to": f"assets/village/{sid}/full.png"})

w('<a id="mercanti"></a>\n## Mercanti\n')
w("La scena dentro la bottega, come nei giochi anni 80: il mercante dietro il banco che guarda il giocatore. "
  "**16:9, almeno 1920×1080, sfondo dipinto (niente verde).** Il mercante sta nella metà sinistra, a mezzo busto; "
  "**il terzo in basso è il piano del banco, vuoto** (il gioco ci mette sopra la merce); in alto a destra resta un po' "
  "di spazio libero per il fumetto. Consegna in `art_src/mercanti/<id>.png`.\n")
PORTRAIT = ("Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody warm lighting, "
            "painterly brush strokes, consistent with a grim knightly game, in the spirit of 1980s adventure game shop screens. "
            "Wide 16:9 interior scene seen from the customer's side of a wooden shop counter. The merchant stands behind the counter "
            "in the left half of the image, half body, three-quarter view, looking at the viewer. The bottom third of the image is the "
            "empty top of the wooden counter, nothing on it. Quieter background in the upper right. No text, no frame.")
for mid, mname, desc in [
    ("armaiolo", "Armaiolo", "A burly blacksmith with a soot-stained leather apron and thick forearms, holding a hammer, in a dark forge lit by glowing coals, weapons, shields and armor hanging on the wall behind him."),
    ("maniscalco", "Maniscalco", "A weathered stable master with a short grey beard and a horseshoe in his hand, in a dim wooden stable, the head of a dark horse looking over a stall door beside him, hay and harness on the wall."),
    ("pozionista", "Pozionista", "A sharp-eyed old herbalist woman with a hood and silver rings, holding a small glass flask of red liquid, shelves of jars, dried herbs and candles behind her."),
    ("oste", "Oste", "A heavy-set innkeeper with a big moustache and a sly grin, a tankard in one hand and two bone dice in the other, a smoky tavern with a fireplace and barrels behind him."),
]:
    w(f"### [ ] {mname} (`{mid}`)\n")
    w("```text\n" + PORTRAIT + "\n" + desc + "\n```\n")
    img(f"mercante_{mid}", "mercanti", mname, PORTRAIT + "\n" + desc, "1920x1088", f"art_src/mercanti/{mid}.png",
        {"kind": "cover", "size": [1280, 720], "to": f"assets/merchants/{mid}.png"})

w('<a id="icone-negozi"></a>\n## Icone dei negozi\n')
w("Come le icone degli oggetti: foglio 4x2 su verde. Consegna in `art_src/ui/`. Sono la merce sul banco: "
  "dal foglio A servono le ultime quattro (cuoio, maglia, piastre, cavallo), dal B le prime quattro e la sesta "
  "(forza, vigore, dadi, voce, e il ferro chiodato che vale per i ferri da ghiaccio). La pozione di cura è già l'icona rossa che c'è.\n")
ICON_HEAD = "Game UI item icons sprite sheet, 4x2 grid, each icon centered in its cell, dark medieval fantasy, hand-painted, consistent style: "
ICON_TAIL = " Flat solid pure green background, no text."
SHEETS = [
 ("icone_armi", "Foglio A: armi e armature", "a two-handed greatsword, a two-handed battle axe, a two-handed flanged mace, an arming sword crossed over a plain off-white heater shield, a leather armor vest, a chainmail shirt, a steel plate breastplate, a saddled dark horse head with bridle.",
  ["arma_spadone", "arma_ascia", "arma_mazza", "arma_spada_scudo", "cuoio", "maglia", "piastre", "cavallo"]),
 ("icone_negozi", "Foglio B: pozioni, taverna e simboli dei negozi", "an orange potion of strength in a glass flask, a blue potion of vigor in a glass flask, two bone dice, a rolled parchment note tied with string, an anvil with a hammer, a spiked iron horseshoe for ice with steel studs, a stone mortar and pestle with herbs, a wooden tankard of ale.",
  ["forza", "vigore", "dadi", "voce", "simbolo_armaiolo", "ferri", "simbolo_pozionista", "simbolo_taverna"]),
]
for sid, stitle, items, names in SHEETS:
    w(f"### [ ] {stitle} (`{sid}`)\n")
    w("```text\n" + ICON_HEAD + items + ICON_TAIL + "\n```\n")
    img(sid, "icone", stitle, ICON_HEAD + items + ICON_TAIL, "2048x1024", f"art_src/ui/{sid}.png",
        {"kind": "sheet", "cols": 4, "rows": 2, "names": names, "to": "assets/ui/negozio/{name}.png", "max": 256})

# Foglio C: the pieces of gear that had no picture of their own (zaino e armi).
GEAR_PROMPT = ("Game UI item icons sprite sheet, 3x1 grid (three icons side by side), each icon centered in its cell with margin, "
    "dark medieval fantasy, hand-painted, same style and lighting as the reference image: "
    "a plain one-handed arming sword with a cross guard and leather grip, lying on the diagonal with the handle at the bottom left "
    "and the tip at the top right, exactly like the weapons in the reference; "
    "a plain wooden heater shield made of vertical oak planks with a dark iron rim, front view; "
    "a heavy steel heater shield with riveted iron bands and a round central boss, front view. "
    "Flat solid pure green background (#00FF00), no shadows on the background, no text.")
w("### [ ] Foglio C: spada e scudi (`icone_scudi`)\n")
w("```text\n" + GEAR_PROMPT + "\n```\n")
img("icone_scudi", "icone", "Foglio C: spada e scudi", GEAR_PROMPT, "1536x1024", "art_src/ui/icone_scudi.png",
    {"kind": "sheet", "cols": 3, "rows": 1, "names": ["spada", "scudo", "scudo_ferro"], "to": "assets/ui/negozio/{name}.png", "max": 256},
    ref="art_src/ui/icone_armi.png")

# Foglio D: the four plain rings (world_sim.gd RINGS), drawn as a gold band and a stone until now;
# like the epic rings of art_src/ui/epici_anelli.png but plainer. Reading order: vita, vigore / forza, brace.
RINGS_PROMPT = ("Game UI item icons sprite sheet, 2x2 grid, each ring centered in its cell with wide margin, "
    "dark medieval fantasy, hand-painted, same style, lighting and three-quarter angle as the rings in the reference image, "
    "but plainer: common rings, not legendary ones. Top left: a simple gold band with a red ruby. "
    "Top right: a simple silver band with a green emerald. Bottom left: a sturdy gold band with a deep violet amethyst. "
    "Bottom right: a dark iron band with a glowing orange ember stone. "
    "Flat solid pure green background (#00FF00), no shadows on the background, no text.")
w("### [ ] Foglio D: anelli comuni (`anelli_comuni`)\n")
w("```text\n" + RINGS_PROMPT + "\n```\n")
img("anelli_comuni", "icone", "Foglio D: anelli comuni", RINGS_PROMPT, "1024x1024", "art_src/ui/anelli_comuni.png",
    {"kind": "sheet", "cols": 2, "rows": 2, "names": ["anello_vita", "anello_vigore", "anello_forza", "anello_brace"],
     "to": "assets/ui/negozio/{name}.png", "max": 256}, ref="art_src/ui/epici_anelli.png")

# Foglio E: the emblems of the stats on the backpack's board (pack_board.gd ROWS), gold on its dark medallions.
STATS_PROMPT = ("Game UI icon sprite sheet, 5x2 grid, each icon centered in its cell with wide margin, dark medieval fantasy, "
    "hand-painted, consistent style. Each icon is one small emblem cast in antique gold metal, slightly worn, with soft warm "
    "highlights, a simple bold silhouette readable at a very small size, no circle, frame or plate around it. "
    "Top row, left to right: a heart; a sword pointing straight up; a single drop of sweat; an hourglass; a spearhead pointing right. "
    "Bottom row, left to right: a lightning bolt; a circular arrow going round; a heater shield; a heater shield split by a crack; a flame. "
    "Flat solid pure green background (#00FF00), no shadows on the background, no text.")
w("### [ ] Foglio E: emblemi delle statistiche (`icone_statistiche`)\n")
w("```text\n" + STATS_PROMPT + "\n```\n")
img("icone_statistiche", "icone", "Foglio E: emblemi delle statistiche", STATS_PROMPT, "1536x1024", "art_src/ui/icone_statistiche.png",
    {"kind": "sheet", "cols": 5, "rows": 2, "names": ["max_hp", "power", "cost_mult", "slow", "reach_bonus",
     "max_stamina", "regen", "guard_mult", "guard_break", "fire"], "to": "assets/ui/statistiche/{name}.png", "max": 256})

# The puddles the slime's thrown mud leaves on the arena floor (scripts/arena_mud.gd), painted instead of drawn.
MUD_PROMPT = ("Game effect sprite sheet, 2x2 grid, each puddle centered in its cell with wide margin, dark medieval fantasy, "
    "painted loosely like an oil painting with visible brush strokes, not a glossy 3D render, muted earthy colors, moody lighting, "
    "the same dark brown mud as the creature in the reference image. Each cell: one splat of thick matte swamp mud lying flat on "
    "the ground, seen from a low oblique angle so it looks like a wide flat oval (about three times wider than tall), irregular "
    "splashed edge with a few small drops around it, only a few soft wet highlights, darker at the rim. Half sunk in the mud, "
    "remains of the creature's past victims, two or three per puddle and different in each: old yellowed bones, a rib cage, "
    "a skull, a skeletal hand reaching out, a rusted dented knight's helmet, a broken sword hilt, a strand of dark muddy olive-brown "
    "swamp weed. Four different shapes. Flat solid pure bright green background (#00FF00) in every cell exactly like the reference "
    "image's background, no dark background, no glow, no vignette, no ground, no shadow on the background, no green in the mud, "
    "no creature, no text.")
w("### [ ] Chiazze di melma del melmoide (`chiazze_melma`)\n")
w("```text\n" + MUD_PROMPT + "\n```\n")
img("chiazze_melma", "mostri", "Chiazze di melma del melmoide", MUD_PROMPT, "1536x1024", "art_src/mostri/melmoide/chiazze.png",
    {"kind": "sheet", "cols": 2, "rows": 2, "names": ["0", "1", "2", "3"],
     "to": "assets/characters/monsters/melmoide/chiazze/{name}.png", "max": 512, "despill": True}, ref="art_src/mostri/melmoide/inizio_16x9.png")

w('<a id="mappa-extra"></a>\n## Mappa: avamposti e cavallo\n')
w("Come i segnalini della mappa: vista dall'alto a 3/4, oggetto singolo su verde, 1:1. Consegna in `art_src/map/`.\n")
MARK = ("Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody lighting, painterly brush strokes. "
        "Seen from above at a 3/4 top-down angle, as on a game map. Single object, centered, full object visible with margin, "
        "flat solid pure green background (#00FF00), no shadow on the background, no text.")
for mid, mname, desc in [
    ("avamposto_1", "Avamposto 1", "A small fortified outpost: a square wooden palisade, a tall wooden watchtower, two canvas tents, a stone house with a smoking chimney, a few crates and barrels."),
    ("avamposto_2", "Avamposto 2", "A fortified roadside inn: a two-storey timber inn with warm lit windows, stables with a fenced paddock, a low stone wall around, a hanging sign without letters."),
    ("cavaliere_a_cavallo", "Cavaliere a cavallo", "An armored knight with a long pale off-white cloak riding a dark brown warhorse, side view facing right, the horse walking."),
    ("cavallo_libero", "Cavallo senza cavaliere", "A saddled dark brown warhorse standing alone with no rider, reins hanging, side view facing right."),
]:
    w(f"### [ ] {mname} (`{mid}`)\n")
    w("```text\n" + MARK + "\n" + desc + "\n```\n")
    img(mid, "mappa", mname, MARK + "\n" + desc, "1024x1024", f"art_src/map/{mid}.png",
        {"kind": "key", "to": f"assets/map/markers/{mid}.png", "max": 900})

open('docs/art/prompt-completi.md', 'w').write("\n".join(out))
open('tools/art_manifest.json', 'w').write(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
print("images in tools/art_manifest.json:", len(manifest))
n_clip = sum(1 for l in out if l.startswith("### [ ]"))
print("blocks to generate:", n_clip, "| missing looks:", [m[3] for m in M if m[3] not in looks])

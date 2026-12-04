"""Prompts for the second prologue's new pictures (docs/prologo_storyboard.md): adds or updates the "prologo2"
entries in tools/art_manifest.json, then generate with  python3 -P tools/gen_images.py prologo2
(prologo2_osservatorio_acceso uses prologo2_osservatorio as its reference: generate that one first).

Nothing here may look like the finale (assets/finale/): no black sun or eclipse, no inside of the Observatory, no
beam of light on an altar, no drawing of the Seals. The wanderer's face always stays hidden under his hood."""
import json

MANIFEST = "tools/art_manifest.json"

SCENE = ("Hand-painted 2D cinematic illustration, painterly gouache and oil with visible brush strokes, dark "
         "medieval fantasy, gritty and very moody, deep black shadows, consistent with a grim knightly game. "
         "Wide 16:9 composition, the main subject well inside the frame with room around it. "
         "No text, no letters, no logo, no frame, no border, no signature, no watermark.")
# The tale: a legend told by the fire (the theatre tones it sepia and gold later).
TALE = SCENE + ("\nThe mood of a legend told by the fire: dramatic chiaroscuro, the edges of the picture falling "
                "into darkness.")

NIGHT = "art_src/prologo/sfondi/locanda_notte.png"      # the tavern room at night
DOOR = "art_src/prologo/sfondi/arrivo_porta.png"        # its front door, from inside
ROAD = "art_src/prologo/sfondi/arrivo_strada.png"       # the road outside
OSTE = "art_src/prologo/modelli/oste.png"
VIAND = "art_src/prologo/modelli/viandante.png"
CASATI = "art_src/prologo/racconto/casati.png"
TOWER = "assets/ui/menu/sfondo.png"                     # the menu's picture: the tower far away

SAME_V = ("The old wanderer from the reference picture, the same man: same patched grey-brown hooded cloak, long "
          "tangled white beard, rope belt with purse and wooden cup, gnarled staff. The hood stays low: his eyes and "
          "the upper face are always hidden in deep shadow, only the beard and the tip of the nose show. "
          "No crown, no ring, no jewel, no seal, nothing royal about him: a poor old traveller.")
SAME_O = ("The innkeeper from the reference picture, the same man: same face, big moustache, heavy-set build, hair, "
          "apron and clothes exactly as they are.")
ROOM = ("The same tavern room as in the reference picture: same stone fireplace, dark wooden bar with jugs and "
        "barrels behind it, heavy beams, warm firelight and smoke, small windows streaked with rain.")


def cover(name):
    return {"kind": "cover", "size": [3840, 2160], "to": f"assets/prologo2/{name}.png"}


ENTRIES = [
    # --- La locanda (B, C): also the frames the Kling clips start and end on.
    ("prologo2_bancone", "B1: il viandante seduto al bancone, l'oste dietro", SCENE + "\n" + ROOM + "\n" + SAME_V
     + "\n" + SAME_O + "\n"
     "SCENE: night. A medium-wide shot of the bar: the old wanderer sits on a stool at the bar, seen in side "
     "profile facing right, his staff leaning against the bar, rain still dripping from his cloak onto the floor. "
     "Behind the bar, on the right, the innkeeper faces him, wiping a tankard with a rag and eyeing him with "
     "suspicion. Firelight from the left on the wanderer's back. A few patrons blurred in the dark background.",
     "3840x2160", "art_src/prologo2/bancone.png", [NIGHT, VIAND, OSTE], cover("bancone")),
    ("prologo2_oste", "B1, B4: l'oste dietro al bancone, primo piano", SCENE + "\n" + ROOM + "\n" + SAME_O + "\n"
     "SCENE: night. Close shot of the innkeeper behind his bar, from the waist up, three-quarter view facing left "
     "towards a customer out of frame, wiping a wooden tankard with a rag, one eyebrow raised, half amused and half "
     "suspicious. Shelves of jugs and barrels behind him, warm firelight on his face from the left.",
     "3840x2160", "art_src/prologo2/oste.png", [OSTE, NIGHT], cover("oste")),
    ("prologo2_viandante", "B2: il viandante al bancone, primo piano, volto in ombra", SCENE + "\n" + ROOM + "\n"
     + SAME_V + "\n"
     "SCENE: night. Close shot of the old wanderer sitting at the bar, from the chest up, three-quarter view facing "
     "right, his gnarled hands around an empty wooden cup on the bar, drops of rain falling from the edge of his "
     "hood, firelight flickering on his white beard from the left, the eyes completely lost in black shadow. "
     "Calm, patient, unreadable.",
     "3840x2160", "art_src/prologo2/viandante.png", [VIAND, NIGHT], cover("viandante")),
    ("prologo2_oste_soglia", "C3: l'oste sulla soglia guarda il vecchio andare via", SCENE + "\n" + SAME_O + "\n"
     "SCENE: night, heavy rain. Seen from inside the tavern, behind the innkeeper: he stands in the open doorway, "
     "his broad back and shoulders dark against the night, one hand on the door frame, calling out into the rain. "
     "Far down the muddy road, small and almost lost in the dark and the rain, the old hooded wanderer walks away "
     "with his staff. Warm light from the room spills past the innkeeper onto the wet threshold and the puddles; "
     "everything outside is cold blue-black.",
     "3840x2160", "art_src/prologo2/oste_soglia.png", [OSTE, DOOR], cover("oste_soglia")),
    ("prologo2_viandante_va", "C4: il viandante cammina via nella pioggia, di spalle", SCENE + "\n" + SAME_V + "\n"
     "SCENE: night, heavy slanting rain, on the muddy road outside the tavern. The old wanderer seen from behind, "
     "whole figure, walking away from us into the dark, leaning on his staff, hood up, his soaked patched cloak lit "
     "faintly by the warm light of the tavern behind the camera. He does not turn. Ahead of him the road disappears "
     "into a black stormy country with bare trees.",
     "3840x2160", "art_src/prologo2/viandante_va.png", [VIAND, ROAD], cover("viandante_va")),

    # --- Il racconto (R2, R4, R5, R6) and the end (C5).
    ("prologo2_duello", "R2: due cavalieri di casati diversi si scontrano", TALE + "\n"
     "SCENE: night, rain, on a muddy hill. Two armoured knights of rival houses clash, swords locked, sparks flying: "
     "one wears a green tabard with a silver serpent, the other a red tabard with a golden stag, as on the banners "
     "of the reference picture. Closed helmets, dented armour, torn cloaks whipping in the wind, fierce and desperate. "
     "Behind them a broken banner in the mud.",
     "3840x2160", "art_src/prologo2/duello.png", CASATI, cover("duello")),
    ("prologo2_tana", "R4: una tana, un bagliore d'oro nel buio", TALE + "\n"
     "SCENE: the mouth of a monster's lair in a cliff of dark rock at dusk: a black cave with old bones and broken "
     "weapons scattered on the ground before it, claw marks on the stone, a pair of glowing eyes in the dark. Deep "
     "inside, far back in the darkness, a faint warm golden glow, like something precious hidden there; the object "
     "itself is not visible, only its light. Menacing and tempting.",
     "3840x2160", "art_src/prologo2/tana.png", None, cover("tana")),
    ("prologo2_osservatorio", "R5: l'Osservatorio spento, da lontano", TALE + "\n"
     "SCENE: night. Seen from far away, across a wide dark valley full of mist, the tall lonely stone tower of the "
     "reference picture with a dome on top stands at the centre of the land, black and lifeless, no light at all "
     "in it. Low heavy clouds, a cold pale moon hidden behind them. The tower is small in the frame, in the middle "
     "distance, the valley and four roads leading towards it. Only the outside, never the inside.",
     "3840x2160", "art_src/prologo2/osservatorio.png", TOWER, cover("osservatorio")),
    ("prologo2_osservatorio_acceso", "C5: l'Osservatorio si riaccende nella tempesta", TALE + "\n"
     "SCENE: exactly the same view, valley, tower and camera as in the reference picture, but now a storm: rain and "
     "lightning, and from the dome on top of the far tower a warm golden light has woken up and rises straight into "
     "the clouds, lighting them from below. The light is seen only from far away, outside.",
     "3840x2160", "art_src/prologo2/osservatorio_acceso.png", "art_src/prologo2/osservatorio.png",
     cover("osservatorio_acceso")),
    ("prologo2_presagi", "R6: i presagi", TALE + "\n"
     "SCENE: evening over a poor medieval village of thatched roofs. A blood-red comet with a long tail crosses the "
     "dark sky; under it great black flocks of crows wheel and cry. In the foreground an old stone well: the bucket "
     "pulled up is full of black water spilling over its edge. A frightened villager with a lantern looks up at the "
     "sky. The moon and the sun are not in the sky. Ominous, uneasy.",
     "3840x2160", "art_src/prologo2/presagi.png", None, cover("presagi")),

    # --- Frames for the short Kling shots (fixed camera, cut between the door and the bar): the same pictures
    # with the wanderer gone, so he can walk into or out of them.
    ("prologo2_bancone_vuoto", "A2b, C2a: il bancone senza il viandante", SCENE + "\n"
     "Exactly the same picture as the reference: the same tavern room, bar, fireplace, innkeeper, stool, light, colours "
     "and camera, every detail unchanged, EXCEPT that the old hooded wanderer and his staff are gone: the stool at the "
     "bar is empty, with a small puddle of rain water on the floor beside it. The innkeeper is still behind the bar "
     "wiping a tankard, now glancing to the left towards the room.",
     "3840x2160", "art_src/prologo2/bancone_vuoto.png", "art_src/prologo2/bancone.png", cover("bancone_vuoto")),
    ("prologo2_porta_vuota", "A2a, C2b: la porta aperta, senza il viandante", SCENE + "\n"
     "Exactly the same picture as the reference: the same tavern room, open front door, rainy night outside, lightning, "
     "tables, patrons, candles, light, colours and camera, every detail unchanged, EXCEPT that the old hooded wanderer "
     "is gone: the doorway is empty, only rain blowing in over the wet threshold. The patrons look towards the door.",
     "3840x2160", "art_src/prologo2/porta_vuota.png", "art_src/prologo/sfondi/uscita.png", cover("porta_vuota")),
]

manifest = json.load(open(MANIFEST))
ids = {iid for iid, *_ in ENTRIES}
manifest = [e for e in manifest if e["id"] not in ids]
for iid, title, prompt, size, out, ref, place in ENTRIES:
    manifest.append({"id": iid, "group": "prologo2", "title": title, "prompt": prompt, "size": size,
                     "out": out, "place": place, "ref": ref})
open(MANIFEST, "w").write(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
print("prologo2:", len(ENTRIES), "immagini nel manifest")

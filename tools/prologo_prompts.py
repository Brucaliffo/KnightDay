"""Prompts for the prologue's pictures (docs/prologo_storyboard.md): adds or updates the "prologo"
entries in tools/art_manifest.json, then generate with  python3 -P tools/gen_images.py prologo
(the character models first: the later pictures use them as references)."""
import json

MANIFEST = "tools/art_manifest.json"

MODEL = ("Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody warm lighting, "
         "painterly brush strokes, consistent with a grim knightly game. Character model sheet for an animator: "
         "the same person shown twice side by side, full body from head to feet with margin, standing in a neutral "
         "pose, on the left seen from the front, on the right seen in exact side profile facing right. "
         "Flat plain mid-grey background, soft even light, no scenery, no shadow on the ground. "
         "No text, no labels, no letters, no frame.")

ENTRIES = [
    ("modello_oste", "Modello: l'oste", MODEL + "\n"
     "The innkeeper from the reference picture, the same man: keep his face, big moustache, sly grin, heavy-set "
     "build, hair and clothes exactly as they are. Show him full body, with his apron, shirt, trousers and boots.",
     "1536x1024", "art_src/prologo/modelli/oste.png", "assets/merchants/oste.png"),
    ("modello_re_giovane", "Modello: il re da giovane, cavaliere senza corona", MODEL + "\n"
     "A young landless knight about 25 years old, ambitious and hungry: tall and lean, sharp hawk nose, narrow hard "
     "grey eyes, thin lips, high cheekbones, black hair to the jaw, short pointed black beard. Worn dented plate "
     "armour over a faded dark red gambeson, a plain sword at the hip, a ragged brown cloak, no crest, no crown.",
     "1536x1024", "art_src/prologo/modelli/re_giovane.png", None),
    ("modello_re", "Modello: il re incoronato", MODEL + "\n"
     "The same man as in the reference picture, keep his face, build and features exactly: now he is the king, "
     "the same age because he does not grow old. A thin crown of dark gold with four empty settings, a long cloak "
     "of deep crimson with dark fur on the shoulders, ornate blackened plate armour with gold trim, rings on his "
     "fingers, a cold proud possessive expression.",
     "1536x1024", "art_src/prologo/modelli/re.png", "art_src/prologo/modelli/re_giovane.png"),
]

BG = ("Hand-painted 2D video game background, painterly gouache and oil illustration with visible brush strokes, "
      "dark medieval fantasy, gritty and moody, consistent with a grim knightly game, rich atmospheric depth with "
      "haze and smoke between planes, muted earthy palette with a few saturated warm accents. Camera at the eye "
      "level of a seated person. Wide 16:9 composition. Completely empty of people: no people, no characters, "
      "no creatures, no text, no letters, no logo, no UI, no frame, no border, no signature, no watermark.")

ENTRIES.append(
    ("prologo_locanda_notte", "Sfondo: la sala della locanda, di notte", BG + "\n"
     "SCENE: the common room of an old roadside tavern on a rainy night. On the left a large stone fireplace with a "
     "roaring fire, the main light of the room, warm orange light flickering on the walls. On the right, at the "
     "back, a dark wooden bar with shelves of jugs, bottles and barrels behind it, nobody behind it. Rough wooden "
     "tables and benches in the middle with empty tankards and dripping candles, low ceiling with heavy dark beams, "
     "hanging herbs and an iron lantern, small leaded windows streaked with rain, deep shadows in the corners, smoke "
     "hanging under the beams. The floor in front is open and empty.",
     "3840x2160", "art_src/prologo/sfondi/locanda_notte.png", None))

# --- La locanda ---------------------------------------------------------------------------------
# Cut-outs: one figure or object on flat green, lit like the night room (locanda_notte.png): warm
# orange firelight from the fireplace on the LEFT, a cool dim blue rim from the rain windows on the right.
CUT = ("Dark medieval fantasy, hand-painted digital painting, painterly brush strokes, muted desaturated colors, "
       "consistent with a grim knightly game. A single cut-out element for a layered 2D scene, shown whole with a "
       "clear margin on every side, nothing cropped. Lit by warm orange firelight from the left and a faint cool "
       "blue rim light from the right, dark shadows. Flat solid pure green background (#00FF00) everywhere around "
       "it, no shadow on the background, no floor, no scenery. No text, no letters, no frame.")
NIGHT = "art_src/prologo/sfondi/locanda_notte.png"
OSTE = "art_src/prologo/modelli/oste.png"
VIAND = "art_src/prologo/modelli/viandante.png"
BEVONI = "art_src/prologo/locanda/bevoni.png"


def key(name, longest=1600):
    return {"kind": "key", "to": f"assets/prologo/locanda/{name}.png", "max": longest, "despill": True}


def cover(name):
    return {"kind": "cover", "size": [3840, 2160], "to": f"assets/prologo/sfondi/{name}.png"}


ENTRIES[-1] = ENTRIES[-1] + (cover("locanda_notte"),)
ENTRIES += [
    ("prologo_esterno_notte", "Sfondo: la locanda da fuori, notte di pioggia", BG + "\n"
     "SCENE: a lonely two-storey timber and stone roadside tavern at night in heavy rain, seen from the muddy road "
     "in front of it. Warm orange light glowing from its small leaded windows and from the half-open heavy door, "
     "smoke from the chimney bent by the wind, a wooden sign without letters swinging on an iron bracket, puddles "
     "reflecting the windows, dark wet trees and a stormy blue-black sky behind. The muddy road runs from the left "
     "edge to the door, open and empty.",
     "3840x2160", "art_src/prologo/sfondi/esterno_notte.png", None, cover("esterno_notte")),
    ("prologo_locanda_giorno", "Sfondo: la stessa sala, di giorno", BG + "\n"
     "SCENE: exactly the same tavern room as in the reference picture, same camera, same fireplace, tables, bar, "
     "beams and windows in the same places, but the next morning: the fire is reduced to embers, the candles are "
     "out, pale grey daylight comes through the windows after the rain, dust in the light beams, a calm and "
     "quiet mood. Still nobody in the room.",
     "3840x2160", "art_src/prologo/sfondi/locanda_giorno.png", NIGHT, cover("locanda_giorno")),
    ("prologo_bancone", "Primo piano: il bancone", CUT + "\n"
     "The front of a long dark wooden tavern bar counter seen straight from the front at eye level, as a wide "
     "horizontal strip: thick worn planks, a stained cloth, two pewter tankards and a clay jug on the top, iron "
     "bands. Only the counter, nothing behind it.",
     "1536x1024", "art_src/prologo/locanda/bancone.png", None, key("bancone", 2400)),
    ("prologo_avventori", "Primo piano: avventori di spalle", CUT + "\n"
     "Three tavern patrons seen from behind, from the waist up, sitting shoulder to shoulder on a bench with their "
     "backs to us, hoods and shabby wool caps, hunched, almost black silhouettes with a thin warm edge of light, "
     "one raising a tankard. Close to the camera, a dark foreground element.",
     "1536x1024", "art_src/prologo/locanda/avventori.png", None, key("avventori", 2400)),
    ("prologo_tavolo", "Primo piano: tavolo con candele", CUT + "\n"
     "The near corner of a rough wooden tavern table seen from close and slightly above, with three dripping "
     "candles burning in iron holders, a pewter tankard, a wooden bowl, spilled ale and a few coins. Only the "
     "table corner, no legs visible below the bottom edge.",
     "1536x1024", "art_src/prologo/locanda/tavolo.png", None, key("tavolo", 2000)),
    ("prologo_oste_boccale", "L'oste: dietro il bancone, asciuga un boccale", CUT + "\n"
     "The innkeeper from the reference picture, the same man with the same face, moustache, build and clothes: "
     "from the waist up as if standing behind a bar, three-quarter view facing left, drying a pewter tankard with "
     "a rag, half-amused and bored, glancing sideways.",
     "1024x1536", "art_src/prologo/locanda/oste_boccale.png", OSTE, key("oste_boccale")),
    ("prologo_oste_ride", "L'oste: ride e indica", CUT + "\n"
     "The innkeeper from the reference picture, the same man with the same face, moustache, build and clothes: "
     "from the waist up, three-quarter view facing left, laughing loudly with his head thrown back, belly "
     "shaking, pointing mockingly to the left with a thick finger, the rag in his other hand.",
     "1024x1536", "art_src/prologo/locanda/oste_ride.png", OSTE, key("oste_ride")),
    ("prologo_oste_racconta", "L'oste: si sporge a raccontare", CUT + "\n"
     "The innkeeper from the reference picture, the same man with the same face, moustache, build and clothes: "
     "from the waist up, leaning forward on his forearms as if over a bar, three-quarter view facing right, "
     "telling a secret in a low voice, eyebrows raised, one hand half-raised, conspiratorial and pleased. "
     "Soft grey daylight from the right instead of firelight.",
     "1024x1536", "art_src/prologo/locanda/oste_racconta.png", OSTE, key("oste_racconta")),
    ("prologo_bevoni", "Due ubriachi che sbattono i boccali", CUT + "\n"
     "Two drunk peasants sitting side by side on a bench, from the knees up, laughing raucously and banging their "
     "wooden tankards together so that ale splashes: on the left a skinny one with a crooked nose, a few teeth and "
     "a floppy red cap; on the right a big bald one with a bushy brown beard and a patched green tunic. Red "
     "cheeks, unkempt, poor clothes. Three-quarter view facing right.",
     "1536x1024", BEVONI, None, key("bevoni", 2000)),
    ("modello_viandante", "Modello: il viandante", MODEL + "\n"
     "An old wandering storyteller, a vagrant: broad-shouldered and stooped, wrapped in a long patched grey-brown "
     "travelling cloak with a deep hood pulled low, so that his face is in shadow and only a long tangled white "
     "beard and the tip of a weathered nose show. Worn leather boots, a rope belt with a small purse and a wooden "
     "cup, a long gnarled walking staff in his right hand, rough bare hands. Humble and poor, no jewellery, no "
     "weapons, no armour, nothing precious.",
     "1536x1024", VIAND, None, None),
]

SAME_V = ("The old wanderer from the reference picture, the same man: same patched grey-brown hooded cloak, long "
          "tangled white beard, rope belt with purse and wooden cup, gnarled staff. The hood stays low: his eyes and "
          "the upper face are always hidden in deep shadow, only the beard and the tip of the nose show.")
ENTRIES += [
    ("prologo_viandante_cammina", "Il viandante cammina sotto la pioggia, di lato", CUT + "\n" + SAME_V + "\n"
     "Full body, exact side view facing right, walking with a slow heavy step leaning on his staff, cloak and hood "
     "soaked and dripping with rain, head bowed. Lit by cold blue night light from above and a warm orange glow "
     "from the right, ahead of him.",
     "1024x1536", "art_src/prologo/locanda/viandante_cammina.png", VIAND, key("viandante_cammina")),
    ("prologo_viandante_racconta", "Il viandante seduto racconta, mano alzata", CUT + "\n" + SAME_V + "\n"
     "Full figure sitting on a low wooden stool, three-quarter view facing right, leaning slightly forward, one "
     "hand raised with open palm as he tells a story, the staff leaning against his shoulder, calm and patient. "
     "The fire is on his LEFT: strong warm orange light on his left side.",
     "1024x1536", "art_src/prologo/locanda/viandante_racconta.png", VIAND, key("viandante_racconta")),
    ("prologo_viandante_volto", "Il viandante, primo piano col volto in ombra", CUT + "\n" + SAME_V + "\n"
     "Close-up portrait from the chest up, three-quarter view facing right, the deep hood filling the top of the "
     "picture, only the lower face visible: the long white beard, a weathered nose tip and the corner of a thin "
     "mouth, firelight flickering on the beard from the left, the eyes completely lost in black shadow.",
     "1024x1536", "art_src/prologo/locanda/viandante_volto.png", VIAND, key("viandante_volto")),
    ("prologo_viandante_esce", "Il viandante in piedi, se ne va", CUT + "\n" + SAME_V + "\n"
     "Full body standing, seen from behind three-quarters, turning away towards the right as he leaves, leaning on "
     "his staff, pulling the hood over his head with the other hand, the back of the cloak with its patches. "
     "Warm firelight from the left on his back.",
     "1024x1536", "art_src/prologo/locanda/viandante_esce.png", VIAND, key("viandante_esce")),
    ("prologo_ubriaco", "Un ubriaco ride col boccale alzato", CUT + "\n"
     "The skinny drunk with the crooked nose and the floppy red cap from the reference picture, the same man, "
     "alone: from the knees up, sitting, three-quarter view facing right, laughing with his mouth wide open, "
     "raising his wooden tankard high towards someone on the right, ale spilling, mocking.",
     "1024x1536", "art_src/prologo/locanda/ubriaco.png", BEVONI, key("ubriaco")),
]

# The arrival told in still pictures (no cut-out walking): the wanderer painted into each scene.
SCENE = ("Hand-painted 2D cinematic illustration, painterly gouache and oil with visible brush strokes, dark "
         "medieval fantasy, gritty and very moody, deep black shadows, consistent with a grim knightly game. "
         "Wide 16:9 composition. No text, no letters, no logo, no frame, no border, no signature, no watermark.")
ENTRIES += [
    ("prologo_arrivo_strada", "L'arrivo: il vecchio si avvicina lungo la strada", SCENE + "\n" + SAME_V + "\n"
     "SCENE: night, heavy slanting rain. Low camera on the muddy road right outside a lonely roadside tavern, "
     "looking down the road: the old wanderer comes towards us out of the dark, alone, in the middle distance, "
     "leaning on his staff, hood low, soaked cloak. The warm orange light of the tavern windows, out of frame on the "
     "right, falls on him and on the puddles at his feet; everything else is cold blue-black, bare dead trees, "
     "a stormy sky. He is small in the frame, lonely.",
     "3840x2160", "art_src/prologo/sfondi/arrivo_strada.png", VIAND, cover("arrivo_strada")),
    ("prologo_arrivo_soglia", "L'arrivo: sulla soglia", SCENE + "\n" + SAME_V + "\n"
     "SCENE: night, rain. Close shot of the old wanderer stopping at a heavy wooden tavern door, seen from the side "
     "in three-quarters, from the chest up, his gnarled hand with the staff, his hood dripping with rain, head bowed. "
     "A thin blade of warm orange light from the door just opening falls across his beard and hand; the rest is dark "
     "wet stone and blue night.",
     "3840x2160", "art_src/prologo/sfondi/arrivo_soglia.png", VIAND, cover("arrivo_soglia")),
    ("prologo_arrivo_porta", "L'arrivo: la porta si apre, visto da dentro", SCENE + "\n" + SAME_V + "\n"
     "SCENE: inside a dim tavern at night, looking at its heavy wooden front door swinging open: in the doorway "
     "stands the dark silhouette of the old hooded wanderer with his staff, backlit by a flash of lightning in the "
     "rainy night behind him, rain blowing in over the threshold, wet floorboards gleaming. Near the camera, the "
     "warm firelight of the room on the door's edge and on the planks; his face is not visible at all.",
     "3840x2160", "art_src/prologo/sfondi/arrivo_porta.png", VIAND, cover("arrivo_porta")),
]

ENTRIES += [
    ("prologo_uscita", "L'uscita: il viandante se ne va dalla porta da cui è entrato", SCENE + "\n" + SAME_V + "\n"
     "SCENE: exactly the same tavern room, front door, tables, patrons and camera as in the reference picture, the "
     "same heavy wooden door standing open on the rainy night, a distant flash of lightning. The old wanderer is now "
     "leaving: seen from behind in the doorway, whole figure from hood to boots, stepping out over the threshold "
     "into the rain, leaning on his staff, hood up, his back and patched cloak lit by the warm firelight of the "
     "room. The patrons at the tables on the left turn to watch him go. His face is not visible at all.",
     "3840x2160", "art_src/prologo/sfondi/uscita.png", "art_src/prologo/sfondi/arrivo_porta.png", cover("uscita")),
]

# --- Il racconto (R1-R9): still pictures, the characters painted in; the theatre tones them like a memory.
TALE = SCENE + ("\nThe mood of a legend told by the fire: dramatic chiaroscuro, faces and gestures readable, "
                "the edges of the picture falling into darkness.")
RE_G = "art_src/prologo/modelli/re_giovane.png"
RE = "art_src/prologo/modelli/re.png"
SIGILLI = ("four round ancient seals of dark gold and stone, each carved with its emblem as in the reference "
           "tiles: an ouroboros around an infinity sign (Eternity), a tree of life (Life), a ruined arch with a "
           "crystal (Memory), a crown over mountains (Dominion)")
SAME_G = ("The young knight from the reference picture, the same man: same face, hawk nose, narrow grey eyes, black "
          "hair to the jaw, short pointed black beard, dented armour over a faded dark red gambeson, ragged brown cloak.")
SAME_R = ("The king from the reference picture, the same man: same face, hawk nose, narrow grey eyes, black hair, "
          "short pointed black beard, thin dark gold crown, crimson cloak with dark fur, blackened armour with gold trim.")


def tale(name):
    return {"kind": "cover", "size": [3840, 2160], "to": f"assets/prologo/racconto/{name}.png"}


ENTRIES += [
    ("racconto_cavaliere", "R1: il cavaliere senza corona", TALE + "\n" + SAME_G + "\n"
     "SCENE: dusk after a battle, a field of mud, smoke and broken spears, fallen soldiers and torn banners half "
     "sunk in the mud. The young knight walks alone through it towards us, sword in hand, looking past us at "
     "something far away with hungry, ambitious eyes. A red sun low behind the smoke.",
     "3840x2160", "art_src/prologo/racconto/cavaliere.png", RE_G, tale("cavaliere")),
    ("racconto_patto", "R2: il patto", TALE + "\n" + SAME_G + "\n"
     "SCENE: inside an ancient circular stone sanctuary on a mountain top, at night. The young knight kneels on one "
     "knee, small, at the bottom of the picture, his face lifted, lit from above by an impossible column of pale "
     "golden light falling through an opening in the dome. In the light, high above him, four round seals float. "
     "There is no figure in the light: only the light itself, too bright, strange, watching.",
     "3840x2160", "art_src/prologo/racconto/patto.png", RE_G, tale("patto")),
    ("racconto_doni", "R2: i quattro Doni", TALE + "\n"
     "SCENE: close-up, " + SIGILLI + ", floating side by side in a column of impossible pale golden light against "
     "pure darkness, slowly turning, motes of light around them. Nothing else.",
     "3840x2160", "art_src/prologo/racconto/doni.png", "art_src/prologo/modelli/sigilli_ref.png", tale("doni")),
    ("racconto_incoronazione", "R3: l'incoronazione", TALE + "\n" + SAME_R + "\n"
     "SCENE: a great dark stone throne hall lit by braziers. The king sits on a massive throne at the top of the "
     "steps, proud and cold, a round gold seal hanging at his neck. At the foot of the steps four defeated lords in "
     "different armours kneel with bowed heads, their banners thrown on the floor before them.",
     "3840x2160", "art_src/prologo/racconto/incoronazione.png", RE, tale("incoronazione")),
    ("racconto_eterno", "R4: il re che non invecchia", TALE + "\n" + SAME_R + "\n"
     "SCENE: the same throne hall, years later. The king stands in front, exactly as young as before, gripping a "
     "round gold seal possessively against his chest, suspicious. Behind him, in the shadows, stand his four "
     "children, now middle-aged and greying, two sons and two daughters in rich but sombre clothes, looking at him "
     "with resentment.",
     "3840x2160", "art_src/prologo/racconto/eterno.png", RE, tale("eterno")),
    ("racconto_richiesta", "R6: la richiesta", TALE + "\n" + SAME_R + "\n"
     "SCENE: the ancient circular stone sanctuary on the mountain top, at night, the column of impossible pale "
     "golden light falling from the opening in the dome. The king stands before it, furious, his crown askew, one arm "
     "thrust out towards the light, demanding, his face twisted by rage and fear.",
     "3840x2160", "art_src/prologo/racconto/richiesta.png", RE, tale("richiesta")),
    ("racconto_notte", "R7: la Notte senza aurora", TALE + "\n"
     "SCENE: a wide view of a dark medieval kingdom of swamps, ruins, forests and mountains under a black sun with a "
     "thin burning ring, the sky a dead ashen grey. From a lonely tower in the middle of the land four glowing seals "
     "fly apart like falling stars with long trails, one towards each corner of the land.",
     "3840x2160", "art_src/prologo/racconto/notte.png", None, tale("notte")),
    ("racconto_casati", "R8: i quattro casati", TALE + "\n"
     "SCENE: a dark stone hall where four great heraldic banners hang side by side, lit by torches from below, "
     "without any letters: a silver serpent on dark green; a broken tower on grey; a golden stag on deep red; a "
     "black raven on dark blue. Torn edges, old and proud.",
     "3840x2160", "art_src/prologo/racconto/casati.png", None, tale("casati")),
    ("racconto_maledizione", "R9: la maledizione", TALE + "\n"
     "SCENE: a dark battlefield at night under a black sky. Four knights in different armours and cloaks lie fallen "
     "in the mud, and as ghostly pale light gathers around them they are rising again, one on his knees, one half up "
     "on his sword, one standing, one still lying, as if death will not keep them. Cold, eerie and sad.",
     "3840x2160", "art_src/prologo/racconto/maledizione.png", None, tale("maledizione")),
]
ENTRIES_SECOND = [
    ("racconto_congiura", "R5: la congiura", TALE + "\n"
     "The four middle-aged greying children of the king from the reference picture, the same four people with the "
     "same faces and clothes, without the king.\n"
     "SCENE: a dark room at night, the four of them leaning over a table lit by a single candle, whispering a plot, "
     "a rough drawing of four seals on a parchment between them. In the doorway behind them, half hidden in the "
     "dark, a shadow is listening.",
     "3840x2160", "art_src/prologo/racconto/congiura.png", "art_src/prologo/racconto/eterno.png", tale("congiura")),
]
ENTRIES += ENTRIES_SECOND

manifest = json.load(open(MANIFEST))
ids = {iid for iid, *_ in ENTRIES}
manifest = [e for e in manifest if e["id"] not in ids]
for iid, title, prompt, size, out, ref, *place in ENTRIES:
    manifest.append({"id": iid, "group": "prologo", "title": title, "prompt": prompt, "size": size,
                     "out": out, "place": place[0] if place else None, "ref": ref})
open(MANIFEST, "w").write(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
print("prologo:", len(ENTRIES), "immagini nel manifest")

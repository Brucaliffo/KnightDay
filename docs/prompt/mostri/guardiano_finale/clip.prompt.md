# Il Testimone, guardiano dell'Osservatorio: le clip Kling

Lo scontro finale (livello 4) sulla soglia dell'Osservatorio: un servitore del Vegliante, non lui
(`docs/piano_lore.md`). Alto e scarno, tunica blu notte con costellazioni d'oro, cappuccio buio con due occhi
rossi, bastone con la sfera armillare dagli anelli a lama.

Immagine ferma: `testimone.png` (= `testimone_e.png`, OpenAI `gpt-image-2.6-sunburst` con `tools/gen_images.py`;
prompt in `prompt.md`). Scartati: `testimone_a/b` (un occhio solo), `c/d` (due braccia destre), `f`; la Sfinge
(`sfinge_a/b`) era più bella ma troppo grossa per l'arena.

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `testimone.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same towering gaunt hooded guardian from the reference image, in long night-blue robes embroidered with faded gold constellations, a pitch-black hood with two glowing red eyes, holding a tall iron staff topped by a brass armillary sphere with bladed rings in its far hand, its near bony hand reaching forward, always facing right.`

FINE: `It has exactly two arms: one holds the staff, the other is the bare bony hand. The red eyes keep glowing steadily without flashing. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no smoke, no sparks, no particles, no magic effects, no glow bursts. Static camera, whole body always in frame with space above the head and above the staff, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of rustling cloth and creaking metal only, no music.`

- **guardia**: `It stands in place, slowly swaying like a tall reed: the tattered robes ripple, the long fingers of the reaching hand curl and uncurl slowly, the rings of the armillary sphere turn slowly around each other. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with long slow gliding steps as if on a treadmill, the hem of the robes dragging, the staff moving with each step and the reaching hand held forward; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It swings the staff once in a wide horizontal arc in front of it, the bladed rings of the sphere cutting through the empty air at chest height, then brings the staff back to the starting stance. Only one swing in the whole clip. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly raises the staff high above its head with both hands while the bladed rings of the sphere spin faster, holds it there for a moment, then brings it crashing straight down onto the ground just in front of it, then straightens to the starting stance. The blow hits nothing: no impact flash, no shockwave, no dust. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: the hood and torso jerk backward, the reaching hand recoils toward the chest, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `It quickly glides backward a short way to dodge, the robes trailing, then returns to its fighting stance where it started.`
- **morte**: `It is mortally wounded: the red eyes slowly fade out and go dark, the staff slips from its hand and falls, and the robes collapse on the spot into an empty heap of night-blue cloth on the ground, as if no body was ever inside, then everything lies completely still until the end.`

Il verde del fondo restava sulla sfera sfocata (ottone color oliva): tolto da tutti i fotogrammi con
`python3 -P tools/despill_frames.py assets/characters/monsters/testimone <clip...>` (da rifare dopo ogni nuova esportazione).

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/testimone --feet 0.1 --px 480` più:

- **guardia**: `--ref-first --start 0 --end 2.98`
- **camminata**: `--start 1.0 --end 2.92 --steps 6,18 --stride 300` (dal fotogramma 12: prima parte da fermo)
- **attacco**: `--ref-first --start 0.25 --end 2.2 --hit 13 --pin` (gira su sé stesso, la sfera tesa in avanti al 16)
- **attacco_forte**: `--ref-first --start 0.25 --end 2.75 --hit 22 --hold 12 --pin` (bastone alzato 11-22, a terra al 25)
- **colpito**: `--ref-first --start 0.5 --end 2.5 --hit 2`
- **difesa**: `--ref-first --start 0.25 --end 2.2 --pin` (nel video scivola indietro di ~400 px: tolto)
- **morte**: `--ref-first --start 1.4 --end 2.98` (fermo fino al fotogramma 17)

Misure (`tests/measure_body.gd`, `tests/measure_reach.gd`): body 84, shift 19, hit [288, 241].
Job Kling in `jobs.txt`. Le clip mp4 non vanno in git.

## Finish "lo svuotamento" (`svuotamento.mp4`)

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p (36 crediti), `first_image`: `finish_inizio_16x9.png`
(`python3 -P tools/arte/knight/robusto/finish_inizio.py <site-packages> . testimone art_src/mostri/guardiano_finale/finish_inizio_16x9.png`;
`--place 398.37,650,0.6006`).

```text
Side view, dark fantasy video game finishing move, one continuous shot. The towering gaunt hooded guardian in long night-blue robes embroidered with faded gold constellations, a pitch-black hood with two glowing red eyes, holding a tall iron staff topped by a brass armillary sphere in one hand, on the left, always faces right. It has exactly two arms: one holds the staff, the other is a bare bony hand. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-1 second: the guardian leans forward and lays its long bony hand on top of the knight's helmet; the knight looks up. 1-3.5 seconds: the red eyes in the hood burn brighter; the knight shudders and struggles, grabbing the bony wrist with both hands, but grows weaker and weaker as if his life is drawn out of him through the helmet; his arms fall limp. 3.5-5 seconds: the guardian lifts its hand; the armor of the knight is now empty: it collapses on the spot piece by piece, helmet, breastplate, gauntlets and greaves clattering into a hollow heap of empty steel on the ground with the red cloak and blue tabard draped over it, a little dark red blood seeping from the joints. 5-6 seconds: the guardian straightens back to its stance with the staff, feet in the same place, and holds still; the empty armor lies still. No other characters, no dust cloud, no smoke, no sparks, no glow effects, no particles, no text. Static camera, both whole bodies always in frame with space above the staff, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: rustling cloth, a strained groan, steel armor clattering to the floor, no music.
```

Esito: invece di afflosciarsi vuota, l'armatura scoppia a 4,17 s (sangue e pezzi che volano) e il corpo resta
disteso a pezzi. Tenuto: si legge bene.
Esportazione: `video_to_sprites.py svuotamento.mp4 --name esecuzione --out assets/characters/monsters/testimone
--start 0 --end 5.99 --steel 652 --clean-edge --hit 100 --place 398.37,650,0.6006 --px 480 --sharpen 70 --fps 24`; poi in `anim.json`:

```json
{"blood": [[100, 450, 260, 60], [104, 470, 400, 40]], "prey": [300, 330, 16, 32], "remains": [[290, 430, 727, 90]]}
```
`finish` `devour`, `exec_hit` 4.17, `exec_time` 5.9.

## Suoni

`python3 -I -B tools/video_to_sounds.py testimone guardiano_finale` (tabella in `suoni.json`, `esecuzione` da `svuotamento.mp4`).

## Seconda finish "l'esplosione" (si alterna con lo svuotamento)

Uno scontro col Testimone usa lo svuotamento (`esecuzione`), il successivo l'esplosione (`game.gd`,
`FighterSim.finish`, `monsters.gd` `exec_b`/`exec_c`). L'esplosione ha due versioni:

- **da lontano** (`esecuzione_b`, `esplosione_lontano.mp4`): il cavaliere in ginocchio lontano viene sollevato col
  pensiero, a braccia e gambe aperte, gli occhi si accendono, esplode e si disgrega; a terra restano sangue e spada.
  Partenza `finish_lontano_16x9.png` (`finish_inizio.py ... testimone_lontano`: cavaliere 200 più in là,
  `--place 368.37,650,0.6006`). Nel gioco il film va 200 unità più lontano (`exec_b` [3.21, 5.9, 200, 0.9]): il cavaliere
  resta in ginocchio dov'è, il Testimone prima arretra per 0,9 s con la clip `difesa` (e il suo suono `parata`) fino
  a quella distanza, poi parte il film (`FighterSim.exec_back`).
- **da vicino** (`esecuzione_c`, `esplosione_vicino.mp4`, dalla partenza normale): se il cavaliere è proprio addosso
  (sotto 3/4 della distanza di colpo, `ArenaSim.NEAR_FINISH`). Il Testimone lo solleva tenendolo quasi per il collo.

Prompt (da lontano; quello da vicino è uguale senza "Far away from it" e "from where it stands"):

```text
Side view, dark fantasy video game finishing move, one continuous shot. The towering gaunt hooded guardian in long night-blue robes embroidered with faded gold constellations, a pitch-black hood with two glowing red eyes, holding a tall iron staff topped by a brass armillary sphere in one hand, on the left, always faces right and never moves from its place. It has exactly two arms: one holds the staff, the other is a bare bony hand. Far away from it on the right, the dark armored knight with the blue tabard, red cloak and ivory crest kneels, head bowed, his sword lying on the ground; the guardian never walks to him and never touches him, the distance between them stays the same. 0-1 second: the guardian slowly stretches its bony hand toward the distant knight, fingers spread, from where it stands. 1-3 seconds: by the power of its mind alone the knight is lifted off the ground in his own place: he rises slowly into the air, arms and legs spread wide, held rigid and helpless by an invisible force, floating at the guardian's head height, his red cloak hanging down. 3-4 seconds: the two eyes in the guardian's hood blaze an intense bright red; the floating knight trembles violently. 4-4.5 seconds: the knight explodes in mid-air: his body and armor burst apart into a thousand small fragments of steel, cloth and dark red blood that scatter outward. 4.5-6 seconds: the fragments disintegrate into nothing as they fall and vanish before reaching the ground; nothing of the knight remains, no body and no armor on the ground, only his sword lying where he knelt. The guardian lowers its hand back to its stance with the staff and holds still, its eyes dimming to their steady glow. No other characters, no smoke, no fire, no lightning, no magic beams, no text. Static camera, both whole bodies always in frame with space above the floating knight and the staff, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: a low rising hum, armor creaking, a muffled scream, a wet violent burst, falling metal fragments, no music.
```

Esportazione (scoppio a 3,21 s = fotogramma 77 a 24 fps), poi `tools/despill_frames.py` sulle tre esecuzioni:
`video_to_sprites.py esplosione_lontano.mp4 --name esecuzione_b --out assets/characters/monsters/testimone --start 0
--end 5.99 --steel 652 --clean-edge --hit 77 --place 368.37,650,0.6006 --px 480 --sharpen 70 --fps 24`
(`esecuzione_c` uguale da `esplosione_vicino.mp4` con `--place 398.37,650,0.6006`). In `anim.json`:

```json
esecuzione_b: {"blood": [[77, 830, 250, 80], [82, 830, 400, 40]], "prey": [640, 680, 60, 77], "remains": [[450, 590, 773, 75]], "soundtrack": "esecuzione_b"}
esecuzione_c: {"blood": [[77, 430, 220, 80], [82, 480, 400, 40]], "prey": [320, 350, 60, 77], "remains": [[290, 590, 743, 55]], "soundtrack": "esecuzione_c"}
```
Attenzione: riesportare `esecuzione` cancella i suoi blood/prey/remains (sopra, nello svuotamento): rimetterli.
Suoni `esecuzione_b`/`esecuzione_c` dall'audio delle due clip (`suoni.json`).

## Versioni a una mano (`_1mano`)

Per il cavaliere dei set a una mano (spada, ascia, mazza con scudo: `FighterSim.ONE_HANDED`) ogni finish ha la sua
versione col cavaliere in ginocchio a mani vuote, senza lo spadone a terra (come gli altri mostri,
`docs/art/mostri-e-arene.md`). Partenze da `python3 -P tools/arte/armi/finish_inizio.py testimone testimone_lontano`
(`finish_1mano_inizio_16x9.png`, `finish_1mano_lontano_inizio_16x9.png`); prompt uguali a quelli sopra con il
cavaliere "in steel plate armor with a blue tabard, red cloak and blue plumed crest ... empty-handed: no sword, no
shield and no weapon anywhere" e "No sword or weapon ever appears".

| film | clip | hit (24 fps) | `--place` |
|---|---|---|---|
| `esecuzione_1mano` | `svuotamento_1mano.mp4` | 82 (3,42 s) | 398.37,650,0.6006 |
| `esecuzione_b_1mano` | `esplosione_lontano_1mano.mp4` | 74 (3,08 s) | 368.37,650,0.6006 |
| `esecuzione_c_1mano` | `esplosione_vicino_1mano.mp4` | 82 (3,42 s) | 398.37,650,0.6006 |

Stessa esportazione delle altre, poi `tools/erase_ground_blade.py` e `tools/despill_frames.py`. Il server uccide al
colpo del film giusto: `monsters.gd` `exec_1mano` [3.42, 3.08, 3.42] (`FighterSim.exec_hits_1mano`, scelto in
`arena_sim.gd` dall'arma del cavaliere). In `anim.json`:

```json
esecuzione_1mano: {"blood": [[82, 400, 230, 60], [86, 430, 400, 40]], "prey": [320, 350, 16, 32], "remains": [[230, 430, 700, 85]], "soundtrack": "esecuzione_1mano"}
esecuzione_b_1mano: {"blood": [[74, 600, 350, 80], [79, 600, 480, 40]], "prey": [440, 470, 60, 74], "soundtrack": "esecuzione_b_1mano"}
esecuzione_c_1mano: {"blood": [[82, 500, 300, 80], [87, 520, 450, 40]], "prey": [320, 350, 60, 82], "soundtrack": "esecuzione_c_1mano"}
```
Nelle due esplosioni a una mano alla fine non resta niente a terra.

## Filmato d'arrivo (prima dello scontro)

`assets/filmati/testimone_arrivo.ogv` (15 s, Theora + Vorbis), da `arrivo/arrivo.mp4` (non committato):
portato da 24 a 60 fps interpolando:
`ffmpeg -i arrivo/arrivo.mp4 -vf "minterpolate=fps=60:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1:scd=fdiff:scd_threshold=8" -c:v libtheora -q:v 9 -c:a libvorbis -q:a 6 assets/filmati/testimone_arrivo.ogv`.
Kling `kling-video-v4_0`, 720p, 15 s: first_image `arrivo/inizio_16x9.png` (art_manifest `arrivo_sigilli`),
keyframe_1 `arrivo/mano_16x9.png` (art_manifest `arrivo_mano`, soggettiva sulla mano destra coi Sigilli).
Copione: il cavaliere sale la scalinata; primo piano della mano coi quattro Sigilli (non vengono incastonati);
la porta li sente, le costellazioni si accendono di rosso, si apre; nebbia, occhi rossi, esce il Testimone.
Nel gioco: `game.gd` GUARDIAN_INTRO, prima del conto alla rovescia; si salta con un tasto; una volta per partita.
La musica `scontro_testimone` parte col filmato e continua nello scontro senza stacchi.

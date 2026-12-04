# Troll dei monti: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `troll_tronco_martello.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.
Arma: il tronco-martello (`troll_tronco_martello` in `tools/art_manifest.json`, modifica OpenAI di `troll.png`,
che resta come prima versione col masso; c'è anche la variante scartata `troll_tronco.png`).

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same huge hunched mountain troll from the reference image, always facing right, gripping with both hands its crude war hammer: a thick tree trunk with a big rock lashed to the top with ropes.`

FINE: `There is one hammer only, rigid, always the same size: the trunk never bends and the rock never comes loose or breaks. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no debris, no flying splinters, no smoke, no particles. Static camera, whole body and whole hammer always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, no music.`

- **guardia**: `It stands in place in its fighting stance and breathes heavily: the huge chest and shoulders rise and fall, the lip curls over the tusks, the moss and hair sway slightly, the hammer head bobs a little, the weight shifts from foot to foot. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with slow heavy stomping steps as if on a treadmill, lifting one huge foot and then the other, the hammer held low across its body in both hands; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It pulls the hammer back over its rear shoulder and swings it once in a heavy horizontal arc forward at chest height, then brings it back to the starting stance. Both hands keep hold of the trunk. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly heaves the hammer high above its head with both hands, holds it there for a moment, then smashes the rock head straight down to the ground just in front of it, then lifts it back to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a roar, both feet stay planted, both hands keep the hammer, then it returns to the starting stance.`
- **difesa**: `In the first second it raises the hammer and holds the trunk horizontally across the front of its face and chest with both hands, as a bar to block, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `Its strength fails: the hammer slips from its hands and drops to the ground beside it, the knees give way and the huge body collapses forward on the spot, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/troll --feet 0.1 --ref-first --px 480` più
(fotogrammi a 12 al secondo):

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 1.1667 --end 2.5133` (fotogrammi 14-30, il giro si chiude a 31); poi in `anim.json`
  `"steps": [5, 13]`, `"stride": 352` (il piede appoggiato arretra di circa 21 px salvati a fotogramma)
- **attacco**: `--start 0.5 --end 2.6667 --hit 12`
- **attacco_forte**: `--start 0.9167 --end 2.98 --hit 12 --hold 7`
- **colpito**: `--start 1.0833 --end 2.5833 --hit 3`
- **difesa**: `--start 0.25 --end 2.98 --loop-from 5`
- **morte**: `--start 0.8333 --end 2.8333`

`--px 480`: salvate alte 480 px come il video, non 300, sennò nel gioco si ingrandiscono e perdono dettaglio.
`body` 180, `shift` 22 da `tests/measure_body.gd` (il martello davanti conta). Suoni: `video_to_sounds.py troll`.
Tutte riuscite al primo tentativo (126 crediti). La polvere del colpo forte è poca e resta.

## Finish "il martello" (attuale: `martello_b.mp4`)

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p (36 crediti), `first_image`: `finish_inizio_16x9.png`
(da `tools/arte/knight/robusto/finish_inizio.py ... troll`: troll più piccolo (S 1,25) a x 520, cavaliere a x 850, piedi
a y 650, così il martello alzato ha spazio). Stesso prompt della prima versione qui sotto.

La prima versione (`martello.mp4`, da `finish_inizio_vecchio_16x9.png`, troll a x 400) tagliava il martello al bordo
sinistro e in alto (fotogrammi 21-32): nel gioco si vedeva il martello mozzato dietro. Rifatta (36 crediti): ora resta
tutto dentro; solo i pezzi del cavaliere arrivano al bordo destro, e lì gli ultimi 76 px salvati sfumano a zero.

Esportazione (24 fotogrammi al secondo: a 12 il martello andava a scatti): `video_to_sprites.py martello_b.mp4
--name esecuzione --out assets/characters/monsters/troll --fps 24 --start 0 --end 5.99 --steel 652 --clean-edge --hit 56
--place 483.17,650,0.7059 --px 480 --sharpen 70`, poi sfumatura del bordo destro (alfa a rampa da x 1236 a 1312 su tutti
i fotogrammi), poi in `anim.json` (fotogrammi a 24 al secondo, pixel della tela di 774 px):

```json
{"blood": [[56,803,662.26,220],[58,848,616.26,160],[62,825,549.26,120]]}
{"prey": [644,723,54,58]}
{"remains": [[560,614.26,756,159],[205,718.26,355,55]]}
```
`finish` `devour`, `exec_hit` 2,33 (fotogramma 56), `exec_time` 5.9. Suono `esecuzione` da `martello_b.mp4`.

Prompt:
```text
Side view, dark fantasy video game finishing move, one continuous shot. The huge hunched mountain troll on the left always faces right and holds its crude war hammer: a thick tree trunk with a big rock lashed to the top with ropes. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-2 seconds: the troll shifts its weight forward and slowly heaves the hammer straight up high above its head with both hands, and holds it up there for a moment. 2-2.5 seconds: it brings the hammer straight down from above in one tremendous vertical blow, top to bottom, the rock head smashing down right onto the kneeling knight. At the impact the knight's body bursts apart: the helmeted head, both arms and both legs fly off in every direction, pieces of armor and the red cloak scatter, and a big burst of dark red blood sprays out. 2.5-4 seconds: the head, arms and legs land scattered on the floor all around, the hammer rests on the crushed remains in a wide spreading pool of blood. 4-6 seconds: the troll slowly lifts the hammer back to its stance, feet in the same place, and holds still; the scattered pieces and the pool of blood stay where they are. There is one hammer only, rigid, always the same size: the trunk never bends and the rock never breaks. No other characters, no dust, no smoke, no sparks, no text. Static camera, the whole troll and the whole hammer always in frame, also when raised overhead, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: a roar, a heavy crunching impact, armor clattering, no music.
```


# Cavaliere caduto: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `cavaliere_caduto.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same undead knight from the reference image, in blackened rusted plate armor with a torn dark red cloak and a faint red glow in the visor slit, always facing right, gripping its heavy notched greatsword with both hands.`

FINE: `There is one greatsword only, rigid, always the same size: the blade never bends or breaks. The red glow in the visor stays steady. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no sparks, no smoke, no particles. Static camera, whole body and whole sword always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of armor and the creature only, no music.`

- **guardia**: `It stands in place in its fighting stance, the greatsword raised and ready, breathing heavily: the armored shoulders rise and fall, the torn cloak sways, the weight shifts slightly. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with slow heavy armored steps as if on a treadmill, lifting one foot and then the other, the greatsword held ready in both hands; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It raises the greatsword and brings it down once in one heavy diagonal slash forward, then returns to the starting stance. Both hands keep hold of the sword. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly raises the greatsword high above its head with both hands, holds it there for a moment, then brings it straight down in one tremendous vertical blow to the ground just in front of it, then lifts it back to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a grunt, both feet stay planted, both hands keep the sword, then it returns to the starting stance.`
- **difesa**: `In the first second it raises the greatsword and holds the blade horizontally across the front of its body with both hands, as a bar to block, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `Its strength fails: the red glow in the visor fades out, the greatsword slips from its hands and drops to the ground beside it, the knees give way and the armored body collapses forward on the spot, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/cavaliere_caduto --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 0.0833 --end 2.8333 --steps 8,16,25,33 --advance 96,0 --stride 560`; poi `"steps": [8, 16, 25, 32]` in `anim.json` (33 fotogrammi)
- **attacco**: `--start 0.3333 --end 2.4167 --hit 10`
- **attacco_forte**: `--start 0.3333 --end 2.4167 --hit 14 --hold 7`
- **colpito**: `--start 0.4167 --end 1.9167 --drop 1-2 --hit 2` (tolta una striscia davanti alla spada)
- **difesa**: `--start 0.25 --end 1.25 --loop-from 9`
- **morte**: `--start 1.25 --end 2.98`

Suoni: `python3 -I -B tools/video_to_sounds.py cavaliere_caduto` (tagli in `suoni.json`).

## Esecuzione: "l'esecuzione"

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p, `first_image`: `finish_inizio.png` (`tools/arte/knight/robusto/finish_inizio.py <site> . cavaliere_caduto finish_inizio.png`; `--place 415.04,650,0.7353`). 36 crediti.

`Side view, dark fantasy video game finishing move, one continuous shot. The undead knight in blackened rusted plate armor with a torn dark red cloak and a red glow in the visor slit, on the left, always faces right, holding its heavy notched greatsword with both hands. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-1.5 seconds: the undead knight steps forward once and raises the greatsword high with both hands, the point down above the kneeling knight. 1.5-2.5 seconds: it drives the blade straight down into the gap between the kneeling knight's helmet and collar, at the throat; the kneeling knight jerks and grabs at the blade. 2.5-3.5 seconds: it pulls the greatsword back out and dark red blood pours from the knight's throat down his chest. 3.5-5 seconds: the knight sways and falls forward face down on the ground, and a pool of dark red blood spreads under him. 5-6 seconds: the undead knight steps back to its stance in the same place, greatsword held ready, and holds still; the body lies motionless. There is one greatsword only, rigid, always the same size. No other characters, no smoke, no sparks, no text. Static camera, both whole bodies always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: armor, a choked gasp, wet blade, a heavy fall, no music.`

Riuscito al primo tentativo (`gola.mp4`): la lama entra di traverso sotto l'elmo invece che dall'alto, il sangue è già nel video.
Esportazione: `video_to_sprites.py gola.mp4 --name esecuzione --out assets/characters/monsters/cavaliere_caduto
--start 0 --end 5.99 --steel 652 --clean-edge --hit 19 --place 415.04,650,0.7353 --sharpen 70`; poi in `anim.json`:

```json
{"hit": 56}
{"blood": [[17,470,245,120],[19,480,250,80]]}
{"gush": [[19,36,470,262]]}
{"prey": [395,425,72,73]}
{"remains": [[255,345,552,98],[60,410,195,33]]}
```
`finish` `devour`, `exec_hit` 4.67, `exec_time` 5.9. Suono `esecuzione` da `gola.mp4`.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.

```json
{"hit": 112, "blood": [[34, 470.0, 249.41180000000003, 120], [38, 480.0, 254.41180000000003, 80]], "gush": [[38, 72, 470.0, 266.4118]], "prey": [395.0, 425.0, 144, 146], "remains": [[255.0, 349.4118, 552, 98], [60.0, 414.4118, 195, 33]]}
```

## Pianta la spada e chiama gli spettri (`distanza`, 4 dicembre 2026)

Stessi INIZIO e FINE, 18 crediti, film `distanza.mp4`. Azione:
`It raises the greatsword high with both hands and drives the point straight down into the floor line just in front of its feet; it leans over the planted sword with both hands on the hilt, head bowed, as if calling the dead, holds that pose for a moment, then pulls the sword free and returns to the starting stance. Feet stay planted.`
Nella clip la spada resta distesa davanti a lui, con la punta a terra, invece che dritta.

Esportazione: `video_to_sprites.py art_src/mostri/cavaliere_caduto/distanza.mp4 --name distanza --out assets/characters/monsters/cavaliere_caduto --start 0 --end 2.75 --hit 26`

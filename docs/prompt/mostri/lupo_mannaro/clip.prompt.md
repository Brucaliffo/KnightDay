# Lupo mannaro: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `lupo_mannaro.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same gaunt werewolf from the reference image, with dark grey fur, tattered rags on its waist, long claws on its hands, walking on two legs, always facing right.`

FINE: `It has two clawed hands only, its body keeps the same shape and size. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no leaves flying, no smoke, no particles. Static camera, whole body always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, growls, snarls and heavy breathing, no music.`

- **guardia**: `It stands in place in its hunched fighting stance, claws ready, snarling: the shoulders rise and fall with heavy breathing, the fur ripples, the head twitches. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It prowls forward in place on two legs as if on a treadmill, hunched, lifting one foot and then the other, claws held ready; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It draws one clawed hand back and slashes it once forward in a fast swiping strike at chest height with a snarl, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly rears up and raises both clawed hands high above its head, holds the pose for a moment with a roar, then brings both claws down in one tremendous slash in front of it, then returns to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a yelp, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `It quickly leaps backward to dodge, then lands and steps back to its starting place and stance.`
- **morte**: `Its strength fails: it lets out a weakening howl, its knees give way and it collapses forward on the spot onto the ground, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/lupo_mannaro --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 0.0833 --end 2.75 --steps 1,9,17,25 --stride 480`
- **attacco**: `--start 0.4167 --end 2.1667 --hit 7`
- **attacco_forte**: `--start 0.4167 --end 2.6667 --hit 12 --hold 5`
- **colpito**: `--start 1.1667 --end 2.75 --hit 3`
- **difesa**: `--start 0.5833 --end 2.25`
- **morte**: `--start 0.8333 --end 2.98`

Suoni: `python3 -I -B tools/video_to_sounds.py lupo_mannaro` (tagli in `suoni.json`).

## Esecuzione: "l'ululato"

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p, `first_image`: `finish_inizio.png` (`tools/arte/knight/robusto/finish_inizio.py <site> . lupo_mannaro finish_inizio.png`; `--place 400.88,650,0.7212`). 36 crediti.

`Side view, dark fantasy video game finishing move, one continuous shot. The gaunt werewolf with dark grey fur, tattered rags on its waist and long claws on its hands, standing on two legs on the left, always faces right. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-1 second: the werewolf takes one step forward, grabs the kneeling knight by the shoulders with both clawed hands and slams him down flat on his back on the ground in front of it. 1-3 seconds: it bends over him, bites the helmet with its jaws and rips it off with a violent jerk of its head, then flings the helmet aside to the right where it lands and rolls to a stop; dark red blood sprays from the knight's neck, his body twitches and goes limp. 3-4 seconds: the werewolf steps back to its starting place and straightens up over the body. 4-5.5 seconds: it raises its muzzle to the sky and lets out a long howl, chest heaving. 5.5-6 seconds: it lowers its head back to its hunched fighting stance, feet in the same place, and holds still; the body and the helmet lie motionless on the ground. The werewolf never leaves its place and stays whole and in frame. No other characters, no smoke, no dust, no text. Static camera, both whole bodies always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: snarls, armor crashing, tearing metal, a long wolf howl, no music.`

Riuscito al primo tentativo (`ululato.mp4`): lo sbatte a terra, gli strappa l'elmo coi denti e lo lancia a destra,
poi ulula. Il sangue è già nel video.
Esportazione: `video_to_sprites.py ululato.mp4 --name esecuzione --out assets/characters/monsters/lupo_mannaro
--start 0 --end 5.99 --steel 652 --clean-edge --hit 30 --place 400.88,650,0.7212 --sharpen 70`; poi in `anim.json`:

```json
{"blood": [[21,365,185,110],[22,360,200,80],[24,300,320,60]]}
{"gush": [[22,40,300,322]]}
{"prey": [330,360,72,73]}
{"remains": [[225,285,380,85],[610,305,150,50],[0,338,95,22]]}
```
`finish` `devour`, `exec_hit` 2.5, `exec_time` 5.9. Suono `esecuzione` da `ululato.mp4`.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.

```json
{"hit": 60, "blood": [[42, 365.0, 185.0, 110], [44, 360.0, 200.0, 80], [48, 300.0, 320.0, 60]], "gush": [[44, 80, 300.0, 322.0]], "prey": [330.0, 360.0, 144, 146], "remains": [[225.0, 285.0, 380, 85], [610.0, 305.0, 150, 50], [0.0, 338.0, 95, 22]]}
```

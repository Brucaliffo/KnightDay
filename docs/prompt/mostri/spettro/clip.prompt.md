# Spettro: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `spettro.png` scontornato, alto 480 px, fondo del sudario a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same ghostly wraith from the reference image, in a tattered pale grey shroud, floating above the ground with no legs, long bony hands, holding its spectral sickle, always facing right.`

FINE: `It holds only its one sickle, always the same size. The wraith is fully opaque, not transparent, and keeps the same pale grey colour. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no smoke, no mist, no particles, no glow bursts. Static camera, whole body always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, hollow whispers and flapping cloth, no music.`

- **guardia**: `It hovers in place in its fighting stance, the sickle held ready: the tattered shroud ripples slowly, the body bobs gently up and down a little, the bony fingers of the free hand flex. Seamless idle loop, ending in the starting pose. It stays in the same place.`
- **camminata**: `It floats forward in place as if carried by a slow wind, perfectly upright and calm, with no running, no striding and no leaning forward: the whole body drifts smoothly and bobs gently up and down, the tattered hem of the shroud trails and ripples behind it, the arms and the sickle stay still in the ready pose; the body does not move across the frame. Seamless floating loop, ending in the starting pose.`
  (Prima versione, `camminata_corsa.mp4`, scartata: "glides forward" dava una corsa piegata in avanti.)
- **attacco**: `It draws the sickle back and swings it once in a wide horizontal sweeping slash forward at chest height, then returns to the starting stance. It does not travel across the frame.`
- **attacco_forte**: `It slowly draws the sickle far back, holding the pose for a moment, then spins around once on the spot with a huge wide sweeping slash of the sickle, and ends facing right again in the starting stance. It does not travel across the frame.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a hollow shriek, the shroud whips, it stays in place, then it returns to the starting stance.`
- **difesa**: `It quickly glides backward to dodge, the shroud streaming forward, then floats back to its starting place and stance.`
- **morte**: `Its strength fails: it lets out a fading shriek, shrinks and crumbles down into a heap of empty tattered grey cloth on the ground, the sickle falls beside it, and everything lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/spettro --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 0 --end 2.0` (un giro di fluttuazione, 24 fotogrammi; niente passi)
- **attacco**: `--start 0.3333 --end 2.6667 --drop 11-12 --hit 11`
- **attacco_forte**: `--start 0.4167 --end 2.9167 --hit 23 --hold 7`
- **colpito**: `--start 0.25 --end 2.5 --drop 6-14 --hit 3` (tolto il tratto in cui si gira all'indietro)
- **difesa**: `--start 0.3333 --end 2.75`
- **morte**: `--start 0.6667 --end 2.98`

Semi-trasparente nel gioco: `"ghost": [0.75, 0.45]` in `scripts/monsters.gd` (opacita' in alto e in fondo al sudario, ombra piu' tenue). Le clip restano opache per lo scontorno.

Suoni: `python3 -I -B tools/video_to_sounds.py spettro` (tagli in `suoni.json`).

## Esecuzione: "il gelo dell'anima"

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p, `first_image`: `finish_inizio.png` (`tools/arte/knight/robusto/finish_inizio.py <site> . spettro finish_inizio.png`; `--place 371.33,650,0.75`). 36 crediti.

`Side view, dark fantasy video game finishing move, one continuous shot. The ghostly wraith in a tattered pale grey shroud, floating with no legs, on the left always faces right, holding its spectral sickle in one hand. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-1 second: the wraith glides a little closer and grabs the top of the knight's helmet with its long bony free hand, pulling his head back so he faces upward. 1-3.5 seconds: a glowing pale blue-white ghostly soul in the shape of the knight is slowly ripped out of the helmet's visor and drawn into the wraith's open hood; the knight trembles and arches, his arms hang. 3.5-5 seconds: the soul is gone; the knight's armor turns dull and frosted, he withers and the empty armor collapses forward in a heap on the ground, the helmet rolling off, nothing inside. 5-6 seconds: the wraith floats back to its stance in the same place, sickle ready, and holds still; the empty armor lies motionless. The wraith is fully opaque and keeps the same pale grey colour. No other characters, no blood, no smoke, no mist, no particles except the soul itself, no text. Static camera, both whole bodies always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: hollow whispers, a long fading scream, armor clattering, no music.`

Tenuto il primo tentativo (`anima.mp4`), con i suoi difetti: lo spettro strappa via l'elmo, sale in alto trascinato
dall'anima e finisce lontano dal punto di partenza (tornando in guardia fa un salto). L'anima è nel video, già azzurra.
Esportazione: `video_to_sprites.py anima.mp4 --name esecuzione --out assets/characters/monsters/spettro
--start 0 --end 5.99 --steel 652 --clean-edge --hit 30 --place 371.33,650,0.75 --sharpen 70`; poi in `anim.json`:

```json
{"hit": 58}
{"prey": [380,410,72,73]}
{"remains": [[205,395,597,75]]}
```
Niente sangue. `finish` `devour`, `exec_hit` 4.83, `exec_time` 5.9. Suono `esecuzione` da `anima.mp4`.
La trasparenza ("ghost") vale solo a sinistra di `prey`: il cavaliere e quel che resta di lui restano solidi.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.

```json
{"hit": 116, "prey": [381.5, 411.5, 144, 146], "remains": [[206.5, 395.0, 597, 75]]}
```

## Volo: gli spettri del cavaliere caduto

Non è una clip dello spettro nemico: sono gli spettri che escono dalla spada del cavaliere caduto e girano intorno al
cavaliere (`scripts/arena_spirits.gd`). Senza falce, lunghi e stesi in avanti.

Immagine di partenza fatta dall'utente con OpenAI (`volo.png`), a partire da `spettro.png`, con questo prompt:

`Use the attached image as the reference for the character: the same ghostly wraith, with the same hooded head, the same pale grey tattered shroud, the same long bony hands and the same painted dark-fantasy style and colours. Change only the pose and the weapon: it holds NO weapon, no sickle, nothing in its hands. Side view, facing right. Its body is long and stretched horizontally forward, flying towards the right like a gust of wind: the hooded head leads, both long bony arms reach far forward with clawed open fingers, and the torso and the tattered shroud stream far back behind it, thinning into long ragged tails. It has no legs. It is about twice as long as it is tall. The wraith is fully opaque, not transparent, with no glow, no smoke, no mist and no particles around it. The whole body is in frame with some space all around it. Background: flat solid saturated bright green #00FF00 everywhere, no ground, no shadows, no gradient. Landscape 16:9.`

`volo_inizio.png`: `volo.png` centrato su 1280×720, largo il 78%. Clip `volo.mp4`: `image_to_video`,
`kling-video-v4_0_flash`, 3 secondi, 720p, `first_image` (18 crediti):

`Side view of the same ghostly wraith from the reference image, its long body stretched horizontally, always facing right, with no weapon. It flies in place towards the right as if pushed by a strong wind: the long body undulates gently like a serpent of cloth, the hooded skull head leads with its mouth open in a silent scream, the long bony arms reach forward and the clawed fingers slowly flex and grasp, the tattered ragged tails of the shroud whip and ripple continuously behind it. The body does not move across the frame and does not turn towards the camera. Seamless loop, ending in the starting pose. The wraith is fully opaque and keeps the same pale grey colour and the same size. The creature is completely alone: nothing enters the frame, no smoke, no mist, no particles, no glow. Static camera, whole body always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, a hollow wailing wind and flapping cloth, no music.`

Esportazione: `tools/video_to_sprites.py art_src/mostri/spettro/volo.mp4 --name volo --out assets/characters/monsters/spettro --fps 12 --start 0 --end 2.92 --ref-first`
(36 fotogrammi; a 2.96 s il video torna quasi uguale al primo, il giro si chiude).

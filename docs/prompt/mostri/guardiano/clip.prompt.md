# Guardiano dei monti: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `guardiano.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same huge stone golem guardian from the reference image, made of cracked carved stone with glowing orange runes, always facing right, fighting with its bare stone fists.`

FINE: `It holds no weapon. The runes keep glowing steadily without flashing. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no falling rocks, no debris, no smoke, no sparks, no particles. Static camera, whole body always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of grinding stone only, no music.`

- **guardia**: `It stands in place in its boxing stance, fists raised, and moves slowly and heavily: the stone shoulders rise and fall, the fists shift slightly, the torn cloth sways, the weight shifts a little. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with slow heavy grinding steps as if on a treadmill, lifting one stone foot and then the other, fists held up; the body does not move across the frame. Seamless walking loop.`
  Rifatta due volte, scartate: `camminata_girata_scartata.mp4` (flash, 18 crediti, `left foot forward, then right
  foot forward`: a metà si girava verso sinistra) e `camminata_papera_scartata.mp4` (`kling-video-v4_0` con
  `inizio_16x9.png` anche come `tail_image`, 30 crediti, `marches in place ... never pausing`: due passi regolari ma
  a ginocchia alte, una papera)
- **attacco**: `It pulls the rear stone fist back and throws one heavy straight punch forward at chest height, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly raises both clenched stone fists together high above its head, holds them for a moment, then hammers them straight down to the ground just in front of it, then straightens to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward stiffly, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `In the first second it raises both stone forearms crossed in front of its face and chest in a defensive guard, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `Its strength fails: the runes slowly fade out and go dark, the knees give way and the stone body collapses forward on the spot into a heavy lifeless heap, and lies completely still until the end.`
- **distanza** (FINE senza `The runes keep glowing steadily without flashing`): `It stops and straightens up: the orange runes on its stone body light up brighter one after another, from its fists up its arms and chest to its eyes, which blaze orange. Then it thrusts its head forward and stares hard ahead, eyes blazing, holding the stare for a moment, then slowly returns to its boxing stance as the runes calm down. It does not travel across the frame.`

## Rifatto: attacco

Il primo (`attacco_scartato.mp4`) tirava due pugni, ognuno con un lampo arancione e polvere sul pugno. Rifatto
(18 crediti) chiedendo `exactly one single heavy straight punch forward into the empty air ... Only one punch in
the whole clip. The punch hits nothing: no impact, no flash, no glow burst, no explosion, no shockwave, no dust
cloud at the fist`, poi fermo fino alla fine.

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/guardiano --feet 0.1 --px 480` più
(fotogrammi a 24 al secondo, `--fps 24`: il guardiano è il più lento, carica i colpi 1,9 volte più piano e il gioco
stira le clip sui suoi tempi; a 12 al secondo andava a scatti; `--ref-first` in tutte tranne la camminata):

- **guardia**: `--start 0 --end 0.5133 --pingpong`: solo i fotogrammi 0-6 del video a 12, dopo tira pugni nell'aria
- **camminata**: `--start 1.0 --end 1.97 --steps 8 --stride 216` senza `--ref-first` (nei primi fotogrammi si sposta
  di 80 px); giro 12-23 a 12 al secondo (si chiude a 24, il migliore del video). Il passo di Kling è irregolare e si
  richiude solo su una gamba, ma le due rifatte sono peggio: si tiene questa
- **attacco**: da `attacco_48.mp4`, il video a 48 al secondo con i fotogrammi intermedi
  (`ffmpeg -i attacco.mp4 -vf "minterpolate=fps=48:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1" -crf 12`):
  `--fps 48 --start 0.0833 --end 1.68 --drop 13-19 --hit 13`: tolte le strisciate sfocate con alone verde; la carica
  ha 13 fotogrammi invece di 7
- **attacco_forte**: `--start 0.5833 --end 2.93 --hit 34 --hold 12 --retouch tools/arte/mostri/guardiano/colpo_forte_polvere_24.json`
  (toglie la polvere a destra del pugno)
- **colpito**: `--start 0.75 --end 1.3467 --hit 2` (dal fotogramma 18 del video: al 14-17 passa una cosa sfocata in alto)
- **difesa**: `--start 0.25 --end 2.98 --loop-from 14`
- **morte**: `--start 1.0 --end 2.7633` (si sbriciola in un mucchio di pietre)
- **distanza** (lo sguardo di pietra): `--start 0 --end 3.0 --hit 29 --drop 36-51`: le rune si accendono dai pugni
  agli occhi, si sporge e fissa (raggio al 29), tolta metà dello sguardo fisso (il gioco gli dà 0,7 s per tornare in
  guardia); la polvere che fa ai piedi mentre fissa è lasciata
  Poi `tools/occhi_mostro.py assets/characters/monsters/guardiano/distanza`: scrive in `anim.json` dove sono gli occhi
  in ogni fotogramma (il raggio parte da lì anche quando si sporge)

`--px 480`: salvate alte 480 px come il video (prima 300: nel gioco le pietre sembravano impastate).
`body` 158, `shift` 7 da `tests/measure_body.gd`. Suoni: `video_to_sounds.py guardiano`. Crediti: 126 + 18 + 18 + 30 + 18.

## Finish "la pietrificazione" (attuale: `pietrificazione.mp4`)

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p (36 crediti), `first_image`: `finish_inizio_16x9.png`
(da `tools/arte/knight/robusto/finish_inizio.py ... guardiano`: guardiano a x 430, cavaliere a x 816, piedi a y 650).

```text
Side view, dark fantasy video game finishing move, one continuous shot. The huge stone golem guardian made of cracked carved stone with glowing orange runes on the left always faces right. The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right, head bowed, his sword lying on the ground. 0-1 second: the golem steps its weight forward, grabs the knight's helmet with one huge stone hand and lifts the knight off the ground, legs dangling; the sword stays on the ground. 1-3.5 seconds: the runes on the golem flare bright orange and the glow runs down its arm into the knight; the knight struggles and kicks while he turns to grey stone from the feet upward: boots, legs, tabard, cloak, chest, arms and finally the helmet and crest all become solid cracked grey stone, and the struggling slows and stops. 3.5-4.5 seconds: the knight is now a rigid grey stone statue; the golem squeezes its hand and the statue cracks all over and shatters into many grey stone chunks that fall to the floor, with a little dark red blood seeping from the broken pieces. 4.5-6 seconds: the golem lowers its arm back to its stance, feet in the same place, and holds still; the broken grey stone pieces lie still on the floor. The runes return to a steady glow. No other characters, no dust cloud, no smoke, no sparks, no text. Static camera, both whole bodies always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: grinding stone, crackling, a muffled scream, stone shattering, no music.
```

Riuscito al primo tentativo. Il cavaliere più che grigio diventa scuro, e alla fine resta un mucchio di pietre con
l'armatura in mezzo.
Esportazione: `video_to_sprites.py pietrificazione.mp4 --name esecuzione --out assets/characters/monsters/guardiano
--start 0 --end 5.99 --steel 652 --clean-edge --hit 47 --place 417.68,650,0.5682 --px 480 --sharpen 70`; poi in `anim.json`:

```json
{"blood": [[47,456,448,60],[49,480,528,40]]}
{"prey": [374.4,411.2,8,16]}
{"remains": [[344,472,625.6,128],[224,552,120,48]]}
```
`finish` `devour`, `exec_hit` 3.92, `exec_time` 5.9. Suono `esecuzione` da `pietrificazione.mp4`.

## Provata e scartata: "lo strappo" (`strappo_scartato.mp4`, 36 crediti)

Stesso modello, 6 s, stesso `finish_inizio_16x9.png`. Idea: strappa le due braccia al cavaliere, lui ricade in
ginocchio senza braccia, il golem le impugna insieme come un maglio e gli fa saltare la testa.

```text
... 0-1.5 seconds: the golem steps forward, grabs both of the knight's armored arms with its two huge stone hands and pulls them up, lifting the knight off his knees. 1.5-2.5 seconds: with one brutal wrench the golem rips both armored arms off the knight's body at the shoulders, a burst of dark red blood; the armless knight drops to his knees on the ground, swaying, alive, blood running from his shoulders. 2.5-4 seconds: the golem grips the two severed armored arms together by the wrists like a club, raises them high behind its shoulder and swings them in one tremendous horizontal blow at the knight's head: the helmeted head with its ivory crest flies off the shoulders to the right out of the picture, a spray of dark red blood. 4-6 seconds: the headless, armless body slumps forward and lies still ... the golem drops the two arms on the floor beside it, steps back to its stance ...
```
(inizio e fine come la pietrificazione)

Esito: lo strappo e il cavaliere in ginocchio senza braccia si leggono; il maglio sembra una clava di pietra (non
le braccia del cavaliere), la testa che vola sparisce in una nuvola di sangue sfocata, e il sangue a terra fa una
striscia per tutta la larghezza. Tenuta la pietrificazione. Per riprovare: dire che le braccia restano corazzate
e riconoscibili (spallacci, guanti) nelle mani del golem, e la testa con l'elmo e il pennacchio ben visibile che
vola, poco sangue nell'aria.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.

```json
{"hit": 94, "blood": [[94, 456.0, 448.0, 60], [98, 480.0, 528.0, 40]], "prey": [374.4, 411.2, 16, 32], "remains": [[344.0, 472.0, 625.6, 128.0], [224.0, 552.0, 120.0, 48.0]]}
```

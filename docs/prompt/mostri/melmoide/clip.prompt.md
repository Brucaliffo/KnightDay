# Melmoide (Ossario): le 8 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same headless mud creature from the reference image, always facing right.`

FINE: `It never grows a head; the rusty helmets stay stuck in the hump. The creature is completely alone: nothing enters the frame, nothing touches it, no falling mud, no drips, no puddle, no smoke, no particles. Static camera, whole body always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no shadows. Smooth continuous motion, crisp, little motion blur.`

- **guardia**: `It stands in place in its fighting stance and breathes slowly: the hump rises and falls, the rib cage on its chest opens and closes very slightly, the hanging algae sway gently, the weight shifts a little. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with slow heavy lumbering steps as if on a treadmill, lifting one foot and then the other, arms and algae swaying, the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It pulls the front arm back and throws one heavy straight punch forward at chest height, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly raises both huge fists high above its hump, holds them up for a moment, then slams both down together to the ground just in front of it, then straightens to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: the hump and torso jerk backward in pain, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `In the first second it raises both heavy mud arms crossed in front of its rib cage in a defensive guard, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `Its strength fails: it sags, the knees give way, it slumps down and collapses on the spot into a low lifeless heap of mud, bones and helmets, and lies completely still until the end.`
- **esecuzione**: `The rib cage on its chest swings wide open like jaws while both arms reach forward and down, then both arms scoop inward to its chest and the ribs snap shut tightly over the empty hollow. It shudders as it digests, the hump swells and settles.`

## Finish: un filmato unico di mostro e cavaliere

`kling-video-v4_0_flash`, 6 secondi, 720p (36 crediti), `first_image`: `divora_inizio_16x9.png`, composta dagli
sprite del gioco nella posizione in cui il gioco li lascia all'inizio dell'esecuzione (1,6 pixel del video per
pixel a schermo, linea dei piedi a y 650, posizione del mostro a x 470). Il pennacchio è dipinto blu: in gioco
prende il colore del giocatore. Sostituisce `esecuzione.mp4` con il mostro da solo. Se cambia l'eroe va rifatta.
Montaggio: tolti i fotogrammi 54-61 (a 12 al secondo), dove riapriva le braccia mentre sparivano gli stivali.

`Side view, dark fantasy video game finishing move, one continuous shot. The headless mud monster on the left always faces right; its mouth is the huge cage of ribs in its chest. The armored knight with the blue plume kneels on the right. 0-1 second: the monster lunges with both huge hands, grabs the knight firmly around the waist and lifts the knight off the ground; the sword falls from the knight's hand. 1-2 seconds: the knight struggles wildly in its grip, kicking both legs, arching and beating the mud arms with the fists, while the ribs open wide like jaws. 2-4 seconds: both hands stay on the knight the whole time, turn the knight head first and forcefully shove the knight into the rib mouth in three hard pushes, head and shoulders first, then the waist; the ribs chomp down and grind after every push, while the legs sticking out of the mouth keep thrashing and kicking frantically. 4-5 seconds: both hands push the twitching legs and boots all the way down the throat, the ribs snap shut and the knight is completely gone inside the monster. 5-6 seconds: the monster swallows heavily, a lump rises inside its hump, then it lowers both arms back to its hunched stance, feet in the same place. The monster never grows a head; the rusty helmets stay stuck in the hump. The arms are never spread out wide while swallowing. No other characters, no smoke, no text. Static camera, both whole bodies always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: wet growls, armor crunching, gulping, no music.`

Esportazione:
`video_to_sprites.py art_src/mostri/melmoide/divora.mp4 --name esecuzione --out assets/characters/monsters/melmoide --start 0 --end 5.99 --drop 54-61 --steel 652 --hit 54 --place 407.8,650,0.7075`
Attenzione: riscrive `anim.json`, quindi `blood`, `gush` e `prey` (sangue e colori, vedi scripts/devour.gd) vanno rimessi da git.

## Finish col cavaliere Robusto (attuale)

Stesso prompt, con `The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right,
head bowed, his sword lying on the ground` e `the sword stays on the ground`; `first_image`:
`divora_robusto_inizio_16x9.png` (da `tools/arte/knight/robusto/finish_inizio.py`), film `divora_robusto.mp4`.
Esportazione: `--start 0 --end 5.99 --drop 60-63 --steel 652 --hit 57 --place 407.8,650,0.7075`; poi in `anim.json`:

```json
{"blood": [[9,425,404,20],[21,369,249,50],[24,376,269,70],[30,365,180,60],[36,382,260,90],[39,373,262,70],[45,370,246,100],[48,394,269,80],[53,357,300,160],[55,350,250,220]]}
{"gush": [[21,30,372,255],[36,49,378,258],[51,57,357,300]]}
{"prey": [395,425,10,20]}
```
`exec_hit` 4.75, `exec_time` 5.6 in `scripts/monsters.gd`. Suoni: `divora_robusto.mp4`, saltati i fotogrammi 60-63.

### Rifatto: `divora_robusto_b.mp4` (attuale)

Il primo (`divora_robusto.mp4`, tenuto) teneva il cavaliere in aria fino a 4 secondi e lo ingoiava di colpo.
Rifatto (36 crediti) chiedendo di girarlo a testa in giù entro 1 secondo, tenuto basso davanti al petto e mai
sopra le spalle, e di spingerlo dentro piano, a tante piccole spinte, da 1,5 a 5 secondi con le gambe che
scalciano fuori. Risultato: testa nel petto al fotogramma 11, stivali spariti al 50.
Esportazione: `--start 0 --end 5.99 --steel 652 --hit 50 --place 407.8,650,0.7075` (nessun fotogramma tolto); poi:

```json
{"blood": [[11,333,145,40],[16,300,170,60],[22,292,175,70],[28,301,190,90],[33,300,185,70],[38,282,160,100],[44,282,160,90],[48,240,135,160],[50,233,130,220],[56,233,130,120]]}
{"gush": [[11,18,333,145],[18,28,292,175],[28,38,301,190],[38,48,282,160],[48,53,233,130]]}
{"prey": [400,431,10,20]}
```
`exec_hit` 4.17, `exec_time` 5.9. Suoni da `divora_robusto_b.mp4`, tutti i 72 fotogrammi.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.

```json
{"hit": 100, "blood": [[22, 333.0, 145.0, 40], [32, 300.0, 170.0, 60], [44, 292.0, 175.0, 70], [56, 301.0, 190.0, 90], [66, 300.0, 185.0, 70], [76, 282.0, 160.0, 100], [88, 282.0, 160.0, 90], [96, 240.0, 135.0, 160], [100, 233.0, 130.0, 220], [112, 233.0, 130.0, 120]], "gush": [[22, 36, 333.0, 145.0], [36, 56, 292.0, 175.0], [56, 76, 301.0, 190.0], [76, 96, 282.0, 160.0], [96, 106, 233.0, 130.0]], "prey": [400.0, 431.0, 20, 40]}
```

## Il lancio della zolla (`distanza`, 4 dicembre 2026)

`kling-video-v4_0_flash`, 3 secondi, 720p (18 crediti), `first_image`: `inizio_16x9.png`, film `distanza.mp4`.
Nella clip il mostro si gira di fronte prima del lancio e il fango schizza fino al bordo: lo si è tenuto così.

`The slime creature rears back, gathering itself, then violently thrusts its right arm forward toward the right side of the frame, fingers splayed like claws, gobs of mud and slime spraying off the arm. It holds the arm outstretched for a brief moment, then pulls it back and settles into exactly its starting pose. Fixed camera, no camera movement, full body always in frame, solid green background unchanged, no new objects.`

Esportazione (poi il fango al bordo e sul pavimento si toglie con `tools/melmoide_distanza_bordi.py`):
`video_to_sprites.py art_src/mostri/melmoide/distanza.mp4 --name distanza --out assets/characters/monsters/melmoide --start 0 --end 2.58 --hit 15`

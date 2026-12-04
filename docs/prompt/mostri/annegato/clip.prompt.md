# Annegato (Campanaro): le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same huge bloated drowned bell-ringer from the reference image, always facing right, holding with both hands the short chain of the big cracked bronze church bell.`

FINE: `His face stays eyeless; there is one bell only, rigid, always the same size and attached to the chain. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no drips, no puddle, no smoke, no particles. Static camera, whole body and weapon always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, no music.`

- **guardia**: `He stands in place in his fighting stance and breathes heavily: the bloated belly rises and falls, the jaw hangs and trembles, the bell sways very slightly on its chain, the weight shifts a little. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `He walks in place with slow heavy dragging steps as if on a treadmill, lifting one foot and then the other, the bell held off the ground and swaying; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `He pulls the bell back beside his hip and swings it once heavily forward at waist to chest height like a flail, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `He slowly heaves the bell high above his head with both arms, holds it for a moment, then slams it straight down to the ground just in front of him with a deep clang, then returns to the starting stance. Feet stay planted.`
- **colpito**: `He suddenly flinches by himself: head and fat torso jerk backward in pain with a gurgling groan, both feet stay planted, then he returns to the starting stance.`
- **difesa**: `In the first second he hoists the bell upright in front of his head and chest as a shield, both hands on it, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `His strength fails: the bell drops to the ground, the knees give way and the huge body collapses on the spot, slumped lifeless over the chain, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/annegato --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0.0000 --end 2.9800`
- **camminata**: `--start 0.5833 --end 2.3967 --steps 4,16 --advance 36,0 --stride 305`
- **attacco**: `--start 0.5833 --end 2.5633 --drop 15-17 --hit 15`
- **attacco_forte**: `--start 0.3333 --end 2.8133 --hit 22 --hold 15 --wipe 22,908,500`
- **colpito**: `--start 0.8333 --end 2.1467 --hit 3`
- **difesa**: `--start 0.2500 --end 2.4800 --loop-from 14`
- **morte**: `--start 0.3333 --end 2.3967`

Suoni: `python3 -I -B tools/video_to_sounds.py annegato` (tagli in `suoni.json`).
Tolti: la polvere accanto alla campana nel colpo forte (`--wipe`) e i fotogrammi 22-24 del colpo, dove la campana ricadeva prima di arrivare davanti.

## Finish "la campana a morto"

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p, 1 clip, `first_image`: `campana_inizio_16x9.png` (36 crediti).

`Side view, dark fantasy video game finishing move, one continuous shot. The huge bloated eyeless drowned bell-ringer on the left always faces right and holds a big cracked bronze church bell on a short chain. The armored knight with the blue plume kneels on the right. 0-1 second: the monster steps its weight forward, hoists the bell mouth-down high over the kneeling knight's head with both hands; the sword falls from the knight's hand to the ground. 1-2 seconds: it rams the bell straight down over the knight's head, swallowing the helmet and plume completely down to the shoulders; the knight stays on the knees, grabs the rim with both gloved hands and desperately tries to pull it off, body twisting. 2-4 seconds: the monster keeps one hand pressing on the bell and with the other fist hammers the top of the bell three separate heavy times; at every toll the bell shakes and sinks lower, the trapped knight thrashes frantically, arching, kicking a leg and clawing at the bell. 4-5 seconds: after the last blow the knight's arms drop limp and the body sags; the monster yanks the bell sharply upward and the headless armored body, with only a dark empty collar, falls flat on its side to the ground: the head and helmet stay hidden inside the bell. 5-6 seconds: the monster returns to its hunched stance holding the bell by the chain in front of it, feet in the same place, and everything holds still; the body lies motionless. There is one bell only, rigid, always the same size. The head is never seen again. No other characters, no blood spray, no puddle, no dust, no smoke, no sparks, no light flashes, no text. Static camera, both whole bodies and the bell always in frame, no camera movement, no zoom, no cuts. Flat solid saturated bright green #00FF00 background everywhere, no ground, no cast shadows. Crisp, little motion blur. Sounds: deep bell tolls, armor clanking, muffled struggle, wet growls, no music.`

Il filmato si discosta dal prompt: tre colpi di campana dall'alto invece dei pugni, sangue dipinto, e testa ancora
sul corpo alla fine. La testa e il pennacchio si tolgono in esportazione con `campana_ritocchi.json`.

Esportazione: `tools/video_to_sprites.py campana_a_morto.mp4 --name esecuzione --out assets/characters/monsters/annegato
--start 0 --end 5.99 --place 402.3,650,0.7212 --steel 652 --clean-edge --retouch campana_ritocchi.json --hit 52`

`--place` vale per `body` 150 e `shift` 20: se cambiano, il fotogramma di partenza va ricomposto.
L'esportazione riscrive `anim.json`: poi vanno rimessi questi dati (pixel salvati):

```json
{"blood": [[16, 448, 335, 50], [17.5, 452, 350, 30], [36, 470, 336, 70], [38, 480, 350, 40], [52, 548, 344, 170], [53, 590, 380, 90], [55.5, 648, 448, 60]]}
{"gush": [[17, 27, 460, 350], [37, 43, 480, 360], [53, 66, 644, 446]]}
{"prey": [392, 412, 100000, 100001]}
{"remains": [[390, 0, 434, 440], [300, 440, 524, 44]]}
```

## Finish col cavaliere Robusto (attuale)

Stesso prompt, con `The dark armored knight with the blue tabard, red cloak and ivory crest kneels on the right,
head bowed, his sword lying on the ground` e `swallowing the helmet and crest`; `first_image`:
`campana_robusto_inizio_16x9.png`, film `campana_robusto.mp4`. Anche qui la testa resta sul corpo quando la
campana si alza (fotogrammi 38-44 e 50-57): la si lascia, la testa se ne va al terzo colpo. (Prima la si toglieva
con un poligono fisso e un moncone dipinto, ma il cavaliere si muove: il poligono tagliava spalle e braccio dritti
e lasciava pezzi di cresta.) A terra la testa si toglie con `campana_robusto_ritocchi.json` e poi `campana_cresta.py`
(ciuffi della cresta rimasti, per colore dentro riquadri attorno alla testa).

`video_to_sprites.py campana_robusto.mp4 --name esecuzione --out assets/characters/monsters/annegato --start 0 --end 5.99
--place 402.3,650,0.7212 --steel 652 --clean-edge --retouch campana_robusto_ritocchi.json --hit 59`
poi `python3 -I -B campana_cresta.py <site> assets/characters/monsters/annegato/esecuzione` e in `anim.json`
`blood`, `gush`, `prey` [395.2, 416.9, 100000, 100001] e `remains` [[395.2, 0, 234.4, 482], [315.9, 428.4, 79.3, 53.4]]
(in pixel salvati; i valori di `blood` e `gush` sono quelli del file in git). `exec_hit` 4.92 in `scripts/monsters.gd`.


## Finish a 24 fotogrammi al secondo (attuale)

A 12 fotogrammi al secondo il finish andava a scatti e perdeva dettaglio: ora è esportato a 24, la velocità del
film. Stesso comando dell'esportazione qui sopra, con `--fps 24` e `--hit` doppio; i fotogrammi pari sono identici a
quelli di prima, quindi in `anim.json` i numeri di fotogramma sono raddoppiati (pixel uguali, spostati solo se la
tela è cresciuta). Rifatto con `tools/finish_24fps.py`.
Ritocchi con `--retouch campana_robusto_ritocchi_24.json` (gli stessi poligoni, ognuno anche sul fotogramma intermedio dopo il suo) e poi `python3 -I -B campana_cresta_24.py <site> assets/characters/monsters/annegato/esecuzione`.

```json
{"hit": 118, "blood": [[26, 510.6, 343.3, 50], [78, 503.4, 343.3, 70], [80, 507.0, 339.7, 40], [92, 510.6, 343.3, 60], [100, 503.4, 343.3, 70], [116, 402.4, 368.5, 150], [118, 395.2, 408.2, 90], [120, 388.0, 447.9, 90], [124, 382.2, 451.5, 60]], "gush": [[78, 88, 503.4, 341.8], [100, 114, 503.4, 341.8], [122, 140, 385.1, 451.5]], "prey": [395.2, 416.9, 100000, 100001], "remains": [[395.2, 0, 234.4, 482], [315.9, 428.4, 79.3, 53.4]]}
```

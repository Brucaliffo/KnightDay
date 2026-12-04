# Cavaliere Robusto: clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti).
`inizio_16x9.png` e' `../proposte/C_robusto.png` allargata a 16:9 sul verde e ridotta a 1280x720.

- **camminata** (prova): `Side view of the same robust armored knight from the reference image, always facing right, gripping the long sword with both hands low in front, the blade angled forward and down and steady. From the very first moment he walks in place as if on a treadmill with a heavy, menacing, determined warrior stride at a steady brisk pace: knees slightly bent, weight forward, chin down, shoulders rolling slightly with each step; each boot lifts clearly, lands heel first in front and slides evenly straight back under the body while planted; left and right legs alternate fully and swing naturally, at least two complete identical steps per side. The torn tabard and torn red cloak sway with the steps, the horsehair crest bobs a little. The body stays in the same place in the frame and does not drift. Seamless walking loop. He keeps exactly the same build, armor, helmet, crest and colors; there is one rigid sword only, always the same length, never released or raised. He is completely alone: no blood, no dust, no smoke, no sparks, no particles, no text. Static camera, whole body and sword always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of armored footsteps only, no music.`

Esito: buona al primo colpo. Non e' ancora nel gioco: si esporta quando c'e' il set completo.

Esportazione provata (in una copia del gioco):

`tools/video_to_sprites.py camminata.mp4 --name camminata --out <cartella> --fps 24 --start 1.25 --end 2.999
--place 602,669,0.486 --advance 34,0 --stride 235 --steps 14,34 --clean-edge`, poi `lino.py` sulla cartella esportata.

- Ciclo: 42 fotogrammi (30-71 a 24 fps). `--place`: punto tra i piedi nel ciclo (nel filmato il corpo avanza di
  circa 90 px prima del ciclo, quindi `--ref-first` sposterebbe lo sprite) e 300 px / 617 di altezza.
- A `WALK_SPEED` 195: 120 passi al minuto, 42 fotogrammi al secondo.
- `lino.py`: Kling vira il lino al rosa e lo scurisce, e il colore giocatore prendeva a chiazze. Le altre clip
  avranno lo stesso problema (le soglie in y del ritocco valgono per una figura in piedi).

## Il set (stesso fotogramma `inizio_16x9.png`, 18 crediti per 3 s, 30 per 5 s)

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same robust armored knight from the reference image, always facing right, gripping the long sword with both hands.`

FINE: `He keeps exactly the same build, armor, helmet, crest and colors; there is one rigid sword only, always the same length, never dropped. He is completely alone: nothing enters the frame, nothing touches him, no blood, no dust, no smoke, no sparks, no light flashes, no motion trails, no text. Static camera, whole body and sword always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of armor and steel only, no music.`
(per `ferito`: `never dropped, never released`)

- **guardia** (3 s): `In the first second he settles into a menacing fighting guard: knees bent, weight forward, chin down, the sword held low in front pointing at the enemy. Then he holds that guard breathing heavily: chest and shoulders rise and fall, the cloak and tabard sway slightly, the sword tip moves a little. Seamless idle loop ending in the same guard pose. Both feet stay planted in the same place.`
- **fendente** (3 s): `He raises the sword over his right shoulder and delivers one fast, powerful diagonal downward cut forward, from high to low in front of him, the blade ending low ahead, then returns to his low guard. Both feet stay planted, the body does not travel across the frame.`
- **rovescio** (3 s): `He delivers one fast, powerful horizontal backhand cut at chest height, sweeping the blade forward across in front of him, then returns to his low guard. Both feet stay planted, the body does not travel across the frame.`
- **affondo** (3 s): `He lunges forward with one long step and thrusts the sword point straight ahead at chest height with both arms fully extended, then steps back to his low guard, ending where he started.`
- **pesante** (3 s): `He slowly heaves the sword high above his head with both hands, holds it there for a moment, then brings it down in one tremendous vertical overhead blow that ends low in front of him, then recovers to his low guard. Both feet stay planted.`
- **spallata** (3 s): `He takes one short powerful step forward and rams ahead with his armored shoulder and body, the sword held low at his side, then steps back to his low guard.`
- **parata** (3 s): `In the first second he raises the sword in front of him with both hands, the blade held diagonally across in front of his head and chest to block a blow from above, braces, and then holds that block steadily until the end. Both feet stay planted.`
- **schivata** (3 s): `He quickly hops backward one long step out of reach, lands balanced in a low guard, and holds the guard until the end.`
- **colpito** (3 s): `He is struck hard in the chest by an invisible blow: torso and head jerk backward in pain, he staggers half a step back, then recovers to his low guard.`
- **esecuzione** (3 s): `He steps up and, with both hands, swings the sword in one tremendous horizontal blow at waist height, at the neck of an enemy kneeling just in front of him who is not shown, follows through, then stands still in his guard.`
- **vittoria** (3 s): `He raises the sword high above his head with his right arm in triumph, the left fist clenched, chest out, and holds that pose steadily until the end.`
- **ferito** (5 s): `He is badly wounded: he staggers, then drops heavily to both knees and stays kneeling, the sword point resting on the ground beside him, head bowed, swaying and breathing heavily until the end. The sword stays in his hand.`

### Rifacimenti (il primo tentativo si girava verso di noi, di schiena, o aveva sangue sullo sfondo)

- **schivata_b**: `Strict side view in profile ... facing right the whole time, he never turns toward the camera. ... springs backward to the left with one long low hop ... lands balanced ... low guard ...`
- **vittoria_b**: `... he never turns his back and never turns toward the camera. He thrusts the long sword straight up above his head with both hands in triumph ...`
- **colpito_b**: `... He flinches as if shoved hard in the chest ... staggers one short step back to the left ... no blood, no red mist, no spray, no particles ...`
  (testi completi nelle note di generazione Kling; FINE come sopra)
- **crollo** (4 s, 24 crediti): `first_image` = `inginocchio_16x9.png`, l'ultimo fotogramma di `ferito.mp4`.
  `... Exhausted and dying, he sways once, then goes limp: his body slumps forward and topples over onto his side, sliding down to lie flat on the ground ..., and he lies completely still until the end.`

Spallata e' uscita piu' affondo che spallata; rifatta (`spallata_b`, sotto).

- **spallata_b** (3 s, 18 crediti): `... He performs a SHOULDER BASH, not a sword attack: first he pulls the sword back and down beside his right hip, the blade pointing backward behind him and down toward the ground, both hands on the hilt tucked tight against his right hip and both elbows pressed tight against his ribs, arms bent and kept close to his body the whole time, the arms never reach forward and the sword never points forward. He hunches, tucks his chin and drops his lowered left shoulder forward like a battering ram, turning his armored left shoulder and upper back toward the enemy. Then he drives one short heavy step forward and slams his left shoulder ahead into an invisible enemy with his whole body weight, a brutal pushing shove, his body leaning in behind the shoulder, the sword still held back low behind him. He holds the shove for a moment, then straightens and steps back to his starting pose ...` (INIZIO e FINE come sopra).
  Esito: spalla avanti, busto chino, braccia strette; la spada resta bassa di traverso davanti alle gambe (non dietro), ma non tesa: si legge come spinta.

### Camminata rifatta in piedi (18 crediti)

La camminata di prova era a ginocchia piegate e busto chino: fermandosi in guardia la posa saltava.
- **camminata_b** (3 s): `... always facing right in strict profile ... He keeps exactly the upright upper body of the reference image the whole time: torso straight and vertical, chest up, head level, both hands on the hilt at his waist, the blade angled forward and down in front of him, steady. He does not crouch, does not lean forward, does not hunch, the knees bend only as much as a normal upright walking step needs. From the very first moment he walks in place as if on a treadmill ... the cloak hangs down behind him and only swings slightly ... the head stays at the same height. Seamless walking loop. ...` (FINE della camminata di prova).
  Ciclo trovato confrontando le sagome (29 fotogrammi a 24 fps); il piede a terra scorre di ~13 px video per
  fotogramma, il corpo avanza di 44 px a giro: stride (375+44) x 0,486 = 204.

### Guardia e parata rifatte (18 crediti l'una)

La vecchia guardia era accucciata, le clip d'attacco partono in piedi: a ogni colpo la posa saltava. La
guardia nuova resta nella posa di `inizio_16x9.png`, quindi ogni clip parte dalla posa della guardia.
La parata nuova tiene la spada orizzontale davanti all'elmo (colpo dall'alto); il busto si gira un po'
verso di noi.

- **guardia_b** (3 s): `... He stays in exactly the pose of the reference image the whole time: standing upright, legs as they are, both hands on the hilt at his waist, the blade angled forward and down in front of him. He does not crouch, does not bend the knees, does not raise or lower the sword. He only breathes heavily and stays watchful ... Seamless idle loop: the last frame is the same pose as the first. Both feet stay planted in the same place.`
- **parata_b** (3 s): `... In the first half second he quickly raises the sword to block a heavy blow coming from above: he lifts it above his head and holds the blade perfectly horizontal in front of and just above his helmet's visor, edge up, the right hand on the hilt and the left hand pressing flat on the blade near its middle, arms bent and braced, the blade parallel to the ground and pointing forward. Then he holds that high horizontal block steadily until the end ... He keeps standing upright, his feet planted in the same place.`

(INIZIO e FINE come sopra.)

## Esportazione nel gioco

Tutte con `--place 602,669,0.486 --clean-edge` (stesso fotogramma di partenza: stessa scala e stessi piedi),
poi `lino.py` (la tunica torna avorio e prende il colore del giocatore):

| clip | sorgente | opzioni |
|---|---|---|
| guardia | guardia_b.mp4 | `--fps 12 --start 0 --end 2.95 --hit 13 --pingpong` (ciclo avanti e indietro) |
| camminata | camminata_b.mp4 | `--fps 24 --start 1.7083 --end 2.9157 --advance 44,0 --stride 204 --steps 7,21 --steel 580` (ciclo di 29 fotogrammi, 41-69) |
| fendente | fendente.mp4 | `--fps 12 --start 0.3333 --end 2.17 --hit 12` |
| rovescio | rovescio.mp4 | `--fps 12 --start 0.4167 --end 2.34 --hit 12` |
| affondo | affondo.mp4 | `--fps 12 --start 0.5833 --end 2.34 --hit 6` |
| pesante | pesante.mp4 | `--fps 12 --start 0.75 --end 2.84 --hit 15 --hold 8` |
| spallata | spallata_b.mp4 | `--fps 12 --start 0.5 --end 2.5 --hit 10 --steel 520` (lo stivale alzato e mosso viene rosa); `lino.py` con `40,205` (chinato: il pennacchio scende) |
| parata | parata_b.mp4 | `--fps 12 --start 0 --end 2.5 --hit 9 --loop-from 9` |
| schivata | schivata_b.mp4 | `--fps 12 --start 0.5 --end 1.75 --hit 6` |
| colpito | colpito_b.mp4 | `--fps 12 --start 1.0 --end 2.42 --hit 4` |
| esecuzione | esecuzione.mp4 | `--fps 24 --start 0.5 --end 2.0 --hit 20` (era 12 con `--hit 10`) |
| vittoria | vittoria_b.mp4 | `--fps 12 --start 0.25 --end 2.5 --hit 9 --loop-from 9` |
| ferito | ferito.mp4 | `--fps 10 --start 1.0 --end 4.95 --hit 10 --loop-from 14` |
| crollo | crollo.mp4 | `--fps 24 --start 1.6667 --end 3.99 --hit 18` (era 12 con `--hit 9`) |

`python3 -I -B lino.py <site> <esportata> <cartella> <anteprima.png>` (soglie misurate dai piedi).
`crollo_decapitato`: `python3 -I -B decapita_24.py <site> .` (gli stessi poligoni di `decapita.py`, sui fotogrammi
raddoppiati: il crollo è a 24 fotogrammi al secondo, come i finish dei mostri) (la testa e' segnata a mano su alcuni fotogrammi:
`tools/behead_frames.py` la perde quando si gira a faccia in giu').
`BODY_RADIUS` resta 36: le spalle del Robusto sono larghe come prima, e le distanze dei finish non cambiano.

## Finish dei mostri e cavallo

- Fotogrammi di partenza dei finish: `finish_inizio.py` (Robusto in ginocchio, tunica dipinta blu per il colore
  del giocatore) -> `art_src/mostri/melmoide/divora_robusto_inizio_16x9.png` e
  `art_src/mostri/annegato/campana_robusto_inizio_16x9.png`; film e ricette nei `clip.prompt.md` dei due mostri.
- Mappa: `art_src/map/cavaliere_robusto_a_cavallo.png` (OpenAI, modifica del vecchio cavallo, voce
  `cavaliere_robusto_a_cavallo` in `tools/art_manifest.json`) e `cavaliere_robusto_a_cavallo_passo.mp4`
  (18 crediti, prompt di `docs/art/clip-cavallo.md` col cavaliere nuovo). Esportazione:
  `--out assets/map --name cavaliere_a_cavallo --fps 8 --start 0.5 --end 2.07 --height 400`, poi in `anim.json`
  l'ancora x a 0,524 della larghezza (il centro del cavallo, come prima).

Crediti Kling per il set: 396 (12 clip 228, 3 rifacimenti 54, crollo 24, due finish 72, cavallo 18).

## Camminata in città (piazze dei villaggi e cortile del castello)

- `citta_inizio_16x9.png`: `inizio_16x9.png` modificata con Kling `image_to_image` (`gemini-3-pro-image`,
  16:9, 2k): spada nel fodero di cuoio al fianco, mani vuote, stesso cavaliere di profilo verso destra. La
  lama vecchia rimasta a galleggiare a destra è stata ridipinta di verde a mano; ridotta a 1280x720.
  (Un primo tentativo con `kling-image-o1` lo girava a sinistra e lasciava la spada sguainata in mano.)
- `camminata_citta.mp4`: `image_to_video`, `kling-video-v4_0_flash`, 6 s, 720p, `first_image` =
  `citta_inizio_16x9.png`. Prompt: `Side view of the same robust armored knight from the reference image,
  always facing right in strict profile, never turning toward the camera. His sword stays sheathed in the
  scabbard at his hip the whole time, his left hand resting loosely on the hilt. From the very first moment
  he walks in place as if on a treadmill with a calm, relaxed, unhurried stroll through a peaceful town, at
  an easy slow pace: upright posture, chin level, shoulders loose, the free right arm swinging gently ...
  Seamless walking loop. ... the sword never leaves the scabbard and no bare blade ever appears. ...` (FINE
  come le altre, passi calmi).
- Esportazione: ciclo di 33 fotogrammi (99-131 a 24 fps), il corpo resta sul posto, il piede a terra scorre
  di ~14 px video per fotogramma:
  `tools/video_to_sprites.py camminata_citta.mp4 --name camminata_citta --fps 24 --start 4.125 --end 5.499
  --place 610,673,0.486 --stride 229 --steps 2,19 --clean-edge`, poi `lino.py`.
  Da fermo: `--name fermo_citta --fps 24 --start 0 --end 0.04 --place 515,673,0.486 --clean-edge`, poi `lino.py`.
- Nel gioco (`scripts/village.gd`): passo = stride / fotogrammi, 90 px/s nella piazza.
- Crediti: 45 (due immagini di partenza e la clip).

## Camminata di fronte e di schiena (piazze e mappa, spada nel fodero)

- `citta_fronte_16x9.png`, `citta_schiena_16x9.png`: da `citta_inizio_16x9.png` con `image_to_image`
  (`gemini-3-pro-image`, 16:9, 2k), cavaliere girato verso la camera e di schiena, mani libere, spada nel
  fodero. La schiena è uscita col telo blu (il prompt lo chiedeva per errore): ricolorato color lino a mano,
  poi ribaltata in orizzontale perché la spada stia alla sua destra come nelle altre viste.
- `camminata_fronte.mp4`, `camminata_schiena.mp4`: `image_to_video`, `kling-video-v4_0_flash`, 6 s, 720p;
  cammina sul posto verso la camera / allontanandosi, passo calmo, spada sempre nel fodero.
- Esportazione (giro trovato confrontando le sagome dei fotogrammi):
  `--name camminata_fronte --fps 24 --start 3.375 --end 4.541 --stride 136 --clean-edge` (28 fotogrammi),
  `--name camminata_schiena --fps 24 --start 1.8333 --end 3.332 --stride 175 --clean-edge` (36), poi `lino.py`.
  Stride = quello di lato per fotogramma x 0,7 (in verticale il terreno visto a 3/4 si accorcia).
- Nel gioco: muovendosi soprattutto in su o in giù si vede di schiena o di fronte, mai ribaltato
  (`village.gd` e `world_view.gd`, `Village.load_walk`); fermo resta sul primo fotogramma di quella vista.
- Crediti: 132 (tre immagini da 20, due clip da 36).

## Sguaina (mappa: estrae la spada quando parte uno scontro, tana o duello)

- Kling `kling-video-v4_0`, 3 s, 720p: primo fotogramma `citta_inizio_16x9.png`, ultimo `inizio_16x9.png`
  (dalla posa di città alla guardia). Crediti: 30.
- `tools/video_to_sprites.py sguaina.mp4 --name sguaina --out assets/characters/knight_sprites --fps 24 --start 1.0
  --place 602,669,0.486 --clean-edge` (il primo secondo è fermo), poi `lino.py` sulla cartella esportata.
- Nel gioco (`scripts/world_view.gd`, `_pose_armed`): 49 fotogrammi in `DRAW_TIME` (1,3 s), sul posto, girato
  verso la tana o l'avversario, poi guardia; il server apre l'arena dopo (`world.gd`, `_drawing`). Caricata a metà
  dimensione (`CLIP_LOD`). I combattimenti non la caricano (`SpriteKnightView.MAP_CLIPS`).

## Spettri: preso dagli spettri del cavaliere caduto (18 crediti)

`first_image` = `spettri_inizio_16x9.png`: `inizio_16x9.png` con tre spettri in volo (`assets/characters/monsters/spettro/volo/000.png`,
larghi 420 px) montati sopra: alle gambe e alla testa davanti a lui verso sinistra, al busto dietro di lui verso destra.

`Side view of the same robust armored knight from the reference image, always facing right, gripping the long sword with both hands, with the same three long pale grey ghostly wraiths around him. The three wraiths keep circling around his body without stopping, each at its own height, one around his legs, one around his chest, one around his head: they fly head first, passing in front of him and behind him, their ragged shroud tails streaming. The knight stays on the same spot and struggles in panic trying to drive them off: he swings the sword wildly left and right at them, twists his body, ducks his head, swats with his free hand, stumbles but does not fall. Seamless loop, ending in the starting pose. The wraiths keep the same shape, size and pale grey colour, fully opaque, never turning into smoke. No other characters, no blood, no mist, no particles, no glow. Static camera, whole bodies always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds: hollow wailing, armor clanking, the knight's panting, no music.`

Esito: lui si dimena bene; gli spettri Kling li rimpicciolisce e li stacca da lui, tenuti così.
Esportazione: `tools/video_to_sprites.py art_src/knight/robusto/spettri.mp4 --name spettri --fps 12 --start 0 --end 2.625
--place 515,671,0.4854 --clean-edge` (32 fotogrammi in ciclo: a 2,67 s torna vicino al primo; `--place` = punto tra i
piedi di `inizio_16x9.png` e 300 px / 618 di altezza, perché gli spettri sul primo fotogramma falserebbero la misura).
Solo la spada a due mani: gli altri set si dimenano coi loro colpi e gli spettri disegnati intorno.

### Spettri con le armi a una mano (18 crediti l'una)

`first_image` = `art_src/armi/<spada_scudo|ascia|mazza>/spettri_inizio_16x9.png`: `<arma>.png` (2:3) portata a 1280×720 col
cavaliere alto 618 px e il punto tra i piedi a (515, 671), come `inizio_16x9.png`, e gli stessi tre spettri sopra. Stesso
prompt della spada a due mani, con l'arma della clip (`holding an arming sword | a battle axe | a flanged iron mace in the
right hand and a heater shield painted plain off-white (blank, no emblem) strapped on the left arm`) e `he swings the
<sword|axe|mace> wildly left and right at them and shoves at them with the shield`. Clip `art_src/armi/<arma>/spettri.mp4`.

Esportazione: `video_to_sprites.py art_src/armi/<arma>/spettri.mp4 --name spettri --out assets/characters/knight_<spada|ascia|mazza>
--fps 12 --start 0 --end 2.92 --place 515,671,0.4854 --clean-edge` (36 fotogrammi; a 3 s il video torna al primo), poi in
`anim.json` `"flail_from"` e `"flail_to"`: il tratto in cui si dimena, senza la guardia ferma all'inizio e alla fine
(spada a due mani 10-31, spada 6-28, ascia 8-26, mazza 5-32: dove il cavaliere si muove più di 10 nella differenza tra
fotogrammi). Nel gioco quel tratto fa due giri esatti nel tempo in cui gli spettri lo tengono (3,5 s), rallentato o accelerato quanto serve, senza specchiarlo. Nell'ascia Kling lascia qualche scia rossa sui colpi.

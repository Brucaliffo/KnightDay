# Mantide dei giunchi (Palude liv.1, al posto della Strega): le 7 clip Kling

Immagine: `proposte/A_quattro_zampe.png` (gpt-image-2.6-sunburst, scelta tra due in `proposte/confronto.png`),
scontornata e messa su verde in `inizio_16x9.png` (1280x720, alta 340 px).

`image_to_video`, `kling-video-v4_0`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png`;
`tail_image` = lo stesso `inizio_16x9.png` per guardia, camminata, attacco e colpito (i cicli tornano esatti),
nessun frame finale per attacco_forte, difesa e morte.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same giant reed mantis from the reference image, always facing right, standing on its four thin reed legs, with its two serrated black chitin scythe forelegs.`

FINE: `The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no drips, no puddle, no smoke, no particles. Static camera, whole body and both scythes always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur.`

- **guardia**: `It stands in place in its predatory stance, swaying slightly from side to side like a reed in the wind: the small head tilts in quick jerky insect movements, the antennae twitch, the folded scythes stay raised and ready, the dead weed on its back hangs and sways. Seamless idle loop, ending in the starting pose. All four feet stay planted in the same place.`
- **camminata**: `It walks in place as if on a treadmill with a creeping insect gait, lifting its four thin legs one after another, the body bobbing gently, the scythes held raised in front; the body does not move across the frame. Seamless walking loop, ending in the starting pose.`
- **attacco**: `It draws both scythes back toward its head, then lashes them forward in one fast vicious slash at the height of a man's chest, then folds them back to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly rears up high on its hind legs, spreading both scythes wide open above its head, holds that pose for a moment, then slams both scythes down in front of it to the ground, then settles back to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: the head and the raised front of the body snap backward in pain, the scythes jerk open, the antennae flick, all feet stay planted, then it returns to the starting stance.`
- **difesa**: `In the first second it springs quickly backward with one short hop out of reach, the scythes folded up in front of its head, then holds that evasive pose steadily until the end.`
- **morte**: `Its strength fails: the thin legs buckle one after another, the long body collapses sideways onto the ground on the spot, the scythes curl in, and it lies completely still until the end.`

## Esportazione

`python3 -P tools/video_to_sprites.py art_src/mostri/mantide/<clip>.mp4 --name <clip> --out assets/characters/monsters/mantide --feet 0.1 --ref-first` più:

- **guardia**: `--start 0 --end 2.96`
- **camminata**: `--start 0 --end 2.96 --steps 4,13,22,31 --stride 900`
- **attacco**: `--start 0.5 --end 2.6 --drop 9-17 --hit 8` (Kling ha fatto due falciate: resta la prima, poi il ritorno)
- **attacco_forte**: `--start 0.25 --end 2.84 --drop 12-16 --hit 15 --hold 10`
- **colpito**: `--start 0.33 --end 2.0 --drop 6-12 --hit 1` (tolta la lunga posa impennata)
- **difesa**: `--start 0.75 --end 1.84 --pin` (il balzo indietro lo fa già il gioco)
- **morte**: `--start 1.25 --end 2.34`

Suoni: `python3 tools/suoni_scontri.py art_src/suoni/scontri_scaricati . mantide` (ricetta `R["mantide"]`).
Ritratto: `python3 -P tools/ritratti.py`. Misure in `scripts/monsters.gd` con `tests/measure_body.gd` e `tests/measure_reach.gd`.

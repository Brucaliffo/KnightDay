# Scheletro (Rovine liv.1) rifatto: le 7 clip Kling

Prima era fatto da GIF Sora a 16 pose (si muoveva a scatti), con i suoni del cavaliere caduto.
Immagine nuova: `proposte/A_maglia.png` (gpt-image-2.6-sunburst, scelta tra due in `proposte/confronto.png`),
scontornata e messa su verde in `inizio_16x9.png` (1280x720, alta 400 px).

`image_to_video`, `kling-video-v4_0`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png`;
`tail_image` = lo stesso `inizio_16x9.png` per guardia, camminata, attacco e colpito,
nessun frame finale per attacco_forte, difesa e morte.

INIZIO: `Side view of the same skeleton warrior from the reference image, always facing right, with the dented rusty helmet, the torn chainmail and faded red tabard, the notched sword in its right hand and the cracked round shield on its left arm.`

FINE: `The skeleton is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no smoke, no particles, no glow in the eyes. Static camera, whole body, sword and shield always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur.`

- **guardia**: `It stands in place in its fighting stance, shield forward and sword ready: small jerky movements of the skull, the jaw clacks once, the ribcage and the loose chainmail rattle slightly, the weight shifts from one leg to the other. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks forward in place at a steady fighting pace, as if on a treadmill, shield forward and sword ready, the bones and chainmail swaying; the body does not move across the frame. Seamless walking loop, ending in the starting pose.`
- **attacco**: `It raises the rusty sword and makes one fast downward diagonal slash forward, then returns to its fighting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `A shield charge: it lowers its sword, pulls the round shield back to its shoulder and crouches, holds that pose for a moment, then lunges forward and rams the shield into the empty space in front of it with its whole body weight; the sword stays low and does not swing. Then it recovers to its fighting stance.`
- **colpito**: `It suddenly flinches by itself: the skull and ribcage jerk backward, the jaw drops open, the shield arm swings wide, both feet stay planted, then it returns to its fighting stance.`
- **difesa**: `It raises the round shield high in front of its skull in a defensive guard, sword pulled back, and holds that pose steadily until the end, both feet planted.`
- **morte**: `It staggers and falls apart into a pile of loose bones on the ground on the spot, the helmet rolling, the sword and the shield dropping beside it, and everything lies completely still until the end.`

## Esportazione

`python3 -P tools/video_to_sprites.py art_src/mostri/scheletro/<clip>.mp4 --name <clip> --out assets/characters/monsters/scheletro --feet 0.1 --ref-first` più:

- **guardia**: `--start 0 --end 2.96`
- **camminata**: `--start 0 --end 2.96 --steps 3,12,21,30 --stride 900`
- **attacco**: `--start 0.33 --end 2.3 --drop 10-14 --hit 8`
- **attacco_forte**: `--start 0.33 --end 1.6 --hold 8 --hit 14 --pingpong` (dal fotogramma 21 la clip si gira di spalle:
  si tiene la carica fino alla spinta di scudo e si torna indietro all'inverso)
- **colpito**: `--start 0.5 --end 2.66 --drop 6-16 --hit 2`
- **difesa**: `--start 0.25 --end 0.92`
- **morte**: `--start 0.83 --end 2.0`

Suoni: quelli di `tools/suoni_scontri.py` (vedi `suoni.md`).

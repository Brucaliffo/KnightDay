# Spinoso: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `spinoso.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same thorny bramble creature from the reference image, a hunched humanoid body of twisted dark thorny branches with long thorn-tipped claws, always facing right.`

FINE: `It has two clawed hands only, its body keeps the same shape and size. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no leaves flying, no smoke, no particles. Static camera, whole body always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, creaking wood and rustling thorns, no music.`

- **guardia**: `It stands in place in its hunched fighting stance, claws ready: the thorny branches of its body creak and quiver, it breathes and sways slightly. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with jerky creaking steps as if on a treadmill, lifting one foot and then the other, claws held ready; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It draws one clawed hand back and rakes it once forward in a fast swiping slash at chest height, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly draws both clawed hands far back, holds the pose for a moment with its thorns bristling, then lunges its upper body forward and drives both claws forward in one tremendous thrust, then returns to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a creaking shriek, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `It quickly hops backward to dodge, then steps back to its starting place and stance.`
- **morte**: `Its strength fails: its branches crack and snap, it sags and collapses down on the spot into a heap of dry broken thorny branches on the ground, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/spinoso --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 0.0833 --end 2.75 --steps 7,15,23,31 --stride 512`
- **attacco**: `--start 0.4167 --end 2.25 --hit 9`
- **attacco_forte**: `--start 0.4167 --end 2.98 --hit 21 --hold 11`
- **colpito**: `--start 0.8333 --end 2.5 --hit 3`
- **difesa**: `--start 0.4167 --end 2.75`
- **morte**: `--start 0.8333 --end 2.98`

Suoni: `python3 -I -B tools/video_to_sounds.py spinoso` (tagli in `suoni.json`).

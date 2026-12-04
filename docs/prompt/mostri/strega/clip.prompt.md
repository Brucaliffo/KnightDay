# Strega (Mummia di Torba): le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same gaunt bog-mummy witch from the reference image, always facing right, holding the bronze sickle, with the long red braid and the noose around her neck.`

FINE: `Her eyes stay stitched shut; she keeps one sickle only. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no drips, no puddle, no smoke, no particles. Static camera, whole body and weapon always in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, no music.`

- **guardia**: `She stands in place in her crooked fighting stance, breathing in dry rasps: the ribs rise and fall, the head twitches slightly as if sniffing, the free claw flexes, braid and noose sway gently. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `She walks in place with quick, crooked, limping steps as if on a treadmill, lifting one foot and then the other, back bent, braid and rags swaying; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `She draws the sickle back beside her shoulder and makes one fast vicious horizontal slash forward at chest height, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `She arches her spine backward and slowly raises the sickle high above her head with both hands, holds it for a moment, then hacks it straight down in front of her to the ground, then straightens to the starting stance. Feet stay planted.`
- **colpito**: `She suddenly flinches by herself: head and torso snap backward in pain with a shriek, braid whipping, both feet stay planted, then she returns to the starting stance.`
- **difesa**: `In the first second she snaps her torso far backward out of reach, spine bent unnaturally, the sickle held up in front of her face, then holds that evasive pose steadily until the end. Both feet stay planted.`
- **morte**: `Her strength fails: the knees buckle, the dry body folds and collapses on the spot onto the ground, the sickle beside her, and she lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/strega --feet 0.1 --ref-first` piu':

- **guardia**: `--start 0.0000 --end 2.9800`
- **camminata**: `--start 0.0833 --end 2.9800 --steps 7,16,25,34 --stride 927`
- **attacco**: `--start 0.4167 --end 2.3967 --drop 10-11 --hit 10`
- **attacco_forte**: `--start 0.5000 --end 2.4800 --hit 17 --hold 13`
- **colpito**: `--start 0.5000 --end 1.8133 --hit 3`
- **difesa**: `--start 0.3333 --end 0.8133`
- **morte**: `--start 1.1667 --end 2.3967`

Suoni: `python3 -I -B tools/video_to_sounds.py strega` (tagli in `suoni.json`).
Tolti: il lampo sul falcetto (fotogrammi 15-16 del colpo). La difesa si ferma sul salto indietro: poi nel video si ributtava in avanti.

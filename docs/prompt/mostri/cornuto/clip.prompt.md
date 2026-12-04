# Cornuto: le 7 clip Kling

`image_to_video`, `kling-video-v4_0_flash`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png` (18 crediti l'una).
`inizio_16x9.png` è `cornuto.png` scontornato, alto 480 px, piedi a y 676, centrato a x 570.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same tall gaunt forest creature from the reference image, a body of twisted bark and hanging moss, a pale deer skull for a head crowned with huge branching antlers, long root-like clawed hands, always facing right.`

FINE: `Its antlers stay rigid and always the same size, its body keeps the same shape and size. The creature is completely alone: nothing enters the frame, nothing touches it, no blood, no dust, no leaves flying, no smoke, no particles. Static camera, whole body always in frame with space above the head, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous motion, crisp, little motion blur. Sounds of the creature only, deep creaking wood and low groans, no music.`

- **guardia**: `It stands in place in its fighting stance, long arms ready: the bark creaks, the moss sways, it breathes slowly and the antlered head turns slightly. Seamless idle loop, ending in the starting pose. Both feet stay planted in the same place.`
- **camminata**: `It walks in place with slow heavy creaking steps as if on a treadmill, lifting one root-like foot and then the other, arms swinging; the body does not move across the frame. Seamless walking loop.`
- **attacco**: `It draws one long arm back and swings it once forward in a heavy sweeping blow at chest height, then returns to the starting stance. Feet stay planted, the body does not travel across the frame.`
- **attacco_forte**: `It slowly rears back raising its antlered head high, holds the pose for a moment, then lowers its head and rams the huge antlers forward in one tremendous butt, then lifts its head back to the starting stance. Feet stay planted.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain with a deep groan, both feet stay planted, then it returns to the starting stance.`
- **difesa**: `In the first second it raises both long arms and crosses them in front of its head and chest as a shield of bark, then holds that pose steadily until the end. Both feet stay planted.`
- **morte**: `Its strength fails: its bark cracks loudly, it sways and topples forward on the spot like a falling tree, crashing to the ground, and lies completely still until the end.`

## Esportazione

`tools/video_to_sprites.py <clip>.mp4 --name <clip> --out assets/characters/monsters/cornuto --feet 0.1 --ref-first --px 480` piu':

- **guardia**: `--start 0 --end 2.98`
- **camminata**: `--start 0.0833 --end 1.8333 --steps 9,20 --advance 66,0 --stride 400` (un passo per piede)
- **attacco**: `--start 0.4167 --end 2.1667 --hit 9`
- **attacco_forte**: `--start 0.4167 --end 2.75 --hit 19 --hold 9`
- **colpito**: `--start 0.5 --end 2.25 --hit 3`
- **difesa**: `--start 0.25 --end 1.5 --loop-from 8` (para con le braccia tese in avanti, non incrociate)
- **morte**: `--start 0.6667 --end 2.98`

Suoni: `python3 -I -B tools/video_to_sounds.py cornuto` (tagli in `suoni.json`).

## Esecuzione: "il sepolto"

Le radici stritolano il cavaliere in ginocchio in un bozzolo e lo trascinano sotto terra; non resta niente,
solo un cumulo di terra smossa col sangue. Due filmati con la stessa coreografia (vedi
`docs/art/mostri-e-arene.md`, *Finish dei mostri*): `sepolto.mp4` col cavaliere dello spadone (`esecuzione`) e
`finish_1mano.mp4` col cavaliere a mani vuote delle armi a una mano (`esecuzione_1mano`).

`image_to_video`, `kling-video-v4_0_flash`, 6 secondi, 720p, 36 crediti l'uno. `first_image`: `finish_inizio.png`
(spadone) e `finish_1mano_inizio_16x9.png` (una mano), entrambi con `--place 461.9,650,0.6173`.
Prompt: `sepolto.prompt.txt` (spadone) e la voce `cornuto` di `tools/arte/armi/clip/finish_1mano_prompts.json`; id dei
lavori in `tools/arte/armi/clip/jobs_finish_1mano.txt`. Il prompt insiste che il cornuto non tocca il cavaliere e che
lui non viene mai sollevato: al primo tentativo (`finish_1mano_sepolto.mp4`) Kling lo sollevava in aria e lo
sbatteva giù; la seconda ripresa (`finish_1mano_sepolto_b.mp4` = `finish_1mano.mp4`) sprofonda davvero. Nella
ripresa dello spadone si rialza nel bozzolo e crolla di colpo nel sangue, con la spada piantata un attimo: tenuta così.
Il cumulo resta sulla linea dei piedi: niente pavimento da cancellare.

Esportazione (24 fotogrammi al secondo, `--px 480` come le altre clip del cornuto):

- spadone: `video_to_sprites.py art_src/mostri/cornuto/sepolto.mp4 --name esecuzione --out assets/characters/monsters/cornuto
  --fps 24 --start 0 --end 5.99 --steel 652 --clean-edge --hit 104 --place 461.9,650,0.6173 --px 480 --sharpen 70 --specks 0.002`
  (sparisce nello spruzzo di sangue a 4,33 s: `exec_hit`);
- una mano: `tools/arte/armi/clip/finish_1mano.sh cornuto` (sparisce sotto terra a 5,29 s: `exec_1mano` in `scripts/monsters.gd`).

Dati in `anim.json`: niente `blood` né `gush` (il sangue è nel filmato), `prey` sul cavaliere, `remains` il cumulo
(misurato sull'ultimo fotogramma), `soundtrack` l'audio del filmato: `sepolto` (spadone) e `fatality` (una mano),
da `tools/suoni_scontri.py`.

I vecchi filmati "le radici" restano come `radici.mp4` e `finish_1mano_radici.mp4`: il bozzolo spariva di colpo e il
cavaliere cadeva disteso a terra.

## Pulizia dell'attacco

Dopo l'esportazione di `attacco.mp4`: `python3 -I -B attacco_pulizia.py <site> assets/characters/monsters/cornuto/attacco`.
Kling stacca pezzi durante il colpo (una foglia nel fotogramma 9, un pezzo di legno nell'11, che nel gioco sembrava
lanciato) e nel 10 la mano diventa una macchia rossa: 9, 11 e 12 tengono solo il corpo, il 10 diventa una copia dell'11.

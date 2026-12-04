# Clip: cavaliere a cavallo che cammina (mappa)

Serve per far muovere davvero le zampe del cavallo sulla mappa. Finché la clip non c'è, il gioco
fa "trottare" l'immagine ferma (su e giù e un leggero dondolio).

## Riferimento

Carica nel generatore video questa immagine come riferimento (prima immagine / image-to-video):

`art_src/map/cavaliere_a_cavallo.png` (1024×1024, sfondo verde pieno)

## [x] Clip "passo" (16:9 o 1:1, mp4, 24–30 fps, 3–4 secondi)

```
Side view of the same mounted knight from the reference image: a brown horse with a red and gold caparison, ridden by a knight in steel armour with a pale cream cloak, facing right. The horse walks forward in place at a calm, steady walk, as if on a treadmill: the body does not move across the frame, only the legs, the head and the tail move. Natural four-beat horse walk, each leg clearly lifting and stepping, the head nodding gently with each step, the cloak swaying slightly. The rider sits upright and still. Seamless loop. Static camera, horse and rider always fully in frame with space above the helmet and below the hooves, flat solid pure green background (#00FF00), no ground, no shadows, no dust, no camera movement. Smooth continuous motion, video at 24 frames per second, 3 to 4 seconds long.
```

Se il generatore fa muovere il cavallo attraverso l'inquadratura, aggiungi in fondo:
`The horse stays in the centre of the frame the whole time.`

## Come consegnarla

Mettila in `art_src/map/cavaliere_a_cavallo_passo.mp4` (o mandamela in chat). Poi:

```
python3 -P tools/video_to_sprites.py art_src/map/cavaliere_a_cavallo_passo.mp4 --preview /tmp/passo.png
python3 -P tools/video_to_sprites.py art_src/map/cavaliere_a_cavallo_passo.mp4 --out assets/map --name cavaliere_a_cavallo --start <inizio passo> --end <fine passo> --height 400
```

Scegli `--start`/`--end` sul foglio di anteprima in modo che l'ultimo fotogramma si ricolleghi al
primo (un ciclo completo delle quattro zampe). Il gioco li prende da `assets/map/cavaliere_a_cavallo/`
da solo: fotogramma 0 da fermo, il ciclo mentre cammina; il mantello resta del colore del giocatore.

## Di schiena e di fronte (in su e in giù sulla mappa)

Come la camminata a piedi di fronte e di schiena: muovendosi soprattutto in su o in giù il cavaliere a cavallo
si vede di schiena o di fronte, mai ribaltato (`world_view.gd`, `_rides`). Senza la cartella resta di profilo.

- Fotogrammi di partenza (OpenAI, voci `cavaliere_a_cavallo_schiena` e `cavaliere_a_cavallo_fronte` in
  `tools/art_manifest.json`, riferimento `cavaliere_robusto_a_cavallo.png`):
  `art_src/map/cavaliere_a_cavallo_schiena.png`, `art_src/map/cavaliere_a_cavallo_fronte.png`.
- Clip: `image_to_video`, `kling-video-v4_0_flash`, 3 s, 720p, 1:1, `first_image` = il fotogramma di partenza
  (18 crediti). In `art_src/map/cavaliere_a_cavallo_schiena.mp4` e `..._fronte.mp4`.
- Esportazione: un ciclo delle quattro zampe, `--out assets/map --name cavaliere_a_cavallo_schiena` (o `_fronte`)
  `--fps 12 --height 400`; il passo sulla mappa è quello di lato x 0,7 diviso per i fotogrammi del ciclo.
  Schiena: `--start 1.0 --end 1.999` (ciclo di 24 fotogrammi a 24 fps trovato confrontando le sagome),
  poi in `anim.json` l'ancora x a 82 (tra gli zoccoli; lo strumento ne prende uno).
  Fronte: `--start 0.5833 --end 1.5823` (ciclo di 24 fotogrammi, dal 14 al 38), ancora x a 93.

Prompt di schiena:

```
The same mounted knight from the reference image, seen from directly behind, riding straight away from the camera. The horse walks forward in place at a calm, steady walk, as if on a treadmill: the horse and rider stay in the same place and the same size in the frame, they never move away, never shrink, never turn. Natural four-beat horse walk, each leg clearly lifting and stepping, the hindquarters swaying gently with each step, the tail swinging, the head nodding a little beyond the rider. The rider sits upright and still, the red cloak and the ivory tabard swaying slightly. Seamless walking loop. He keeps exactly the same armor, helmet, crest and colors, the horse the same caparison. Static camera, horse and rider always fully in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows, no dust, no particles, no text. Smooth continuous motion, crisp, little motion blur. Sounds of hooves only, no music.
```

Prompt di fronte (fatto):

```
The same mounted knight from the reference image, seen from directly in front, riding straight toward the camera. The horse walks forward in place at a calm, steady walk, as if on a treadmill: the horse and rider stay in the same place and the same size in the frame, they never come closer, never grow, never turn. Natural four-beat horse walk, each foreleg clearly lifting and stepping toward us, the head nodding gently with each step, the caparison swaying. The rider sits upright and still, the red cloak and the ivory tabard swaying slightly. Seamless walking loop. He keeps exactly the same armor, helmet, crest and colors, the horse the same caparison. Static camera, horse and rider always fully in frame, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows, no dust, no particles, no text. Smooth continuous motion, crisp, little motion blur. Sounds of hooves only, no music.
```

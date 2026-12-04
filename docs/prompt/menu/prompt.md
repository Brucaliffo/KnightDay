# Menu: sfondo del titolo, pulsanti, cornice, logo

Disegnati con GPT (ChatGPT, generazione immagini) il 2026-11-23, dai prompt qui sotto. Gli originali
sono in questa cartella; i pezzi usati dal gioco sono in `assets/ui/menu/`.

## Lavorazione

- `sfondo.png`: `sfondo_titolo.png` così com'è (1672×941), allargato dal gioco a tutto schermo.
- `pulsante_normale|sopra|premuto.png`: le tre targhe di `pulsanti.png` ritagliate e ridotte a 400 px di
  larghezza. Il gioco le allunga solo al centro (32 px fermi ai lati, 16 sopra e sotto: `menus.gd`, `_plate`).
- `cornice.png`: `cornice.png` ridotta a 0,42; coperte con un pezzo di legno vicino le quattro borchie a
  metà dei lati, che allungando il pannello si deformerebbero. Angoli fermi: 88 px (`_frame`).
- `logo.png`: ritagliato e ridotto a 900 px di larghezza.

## Prompt

Sfondo del titolo:
> Painted dark-fantasy illustration, 16:9, for a video game title screen. A lone knight in worn plate armour with a linen tabard and a long cloak stands on a rocky hill at dusk, seen from behind three-quarters, a sword at his right hip and a tattered banner on a pole planted beside him. Below, a wide valley with marsh mist, a ruined road and distant forests; far away on a hill a tall stone observatory tower with a faint golden light at its top. Warm low sun on the left, cold blue shadows. The right third of the picture is calmer and darker (dark sky and soft hills, no important details), to leave room for a menu. Rich painterly brushwork, muted earthy palette with gold and deep red accents, cinematic lighting. No text, no logo, no frame, no UI.

Pulsanti:
> Game UI asset sheet, transparent background. Three identical horizontal button plates stacked vertically with even spacing, each 600x110 pixels, front view, perfectly flat and symmetrical. Each plate is dark weathered oak with a thin hammered-iron rim and small iron rivets at the ends, slightly rounded corners. Top plate: normal, unlit. Middle plate: the same plate glowing with a warm candle-like golden light along the rim (hover). Bottom plate: the same plate slightly darker and pressed in, with a red-ember glow (pressed). The centre of every plate is plain and empty, with no text, no symbols and no engravings in the middle. Painterly dark-fantasy style matching a hand-painted medieval game. No text.

Cornice:
> Game UI asset, transparent background, 1024x1024, front view, perfectly flat and symmetrical. A rectangular panel frame for menus: aged parchment centre, framed by a border of dark oak with hammered-iron corner pieces and rivets. The parchment centre is plain and even, with no drawings, no text and no stains in the middle, so it can be stretched. All four sides are identical in thickness. Painterly dark-fantasy style, warm light from the top left. No text.

Logo:
> Game logo, transparent background: the word "KnightDay" in bold medieval engraved lettering, forged iron letters with a warm gold edge highlight, slightly weathered, a small sword crossing behind the letters. Front view, centered, no other text, no background.

## Sfondo animato

- `anima_titolo.mp4`: `image_to_video`, `kling-video-v4_0_flash`, 6 s, 720p, `first_image` = `sfondo.png`
  (36 crediti, 2026-11-23). Prompt:
  > Static locked-off camera, no camera movement, no zoom, no pan. A living painting: the knight stands still on the rock, only breathing gently; his long red cloak and the tattered banner on the pole flutter slowly in a steady evening wind. Low mist drifts slowly through the valley and over the marsh, clouds move slowly across the sky, the setting sun glows and shimmers softly, the golden light at the top of the distant observatory tower pulses gently, dry grass sways on the rocks. Calm, slow, atmospheric motion. Keep the composition, the knight and every building exactly in place. No new objects, no people appearing, no text.
- In gioco: `assets/ui/menu/anima.ogv` (ciclo avanti e indietro) e `anima_maschera.png`, fatti con
  ```bash
  python3 -I -B tools/arte/village/animazioni/anima.py <site-packages> . titolo art_src/menu/anima_titolo.mp4 --dest assets/ui/menu --still assets/ui/menu/sfondo.png --thr 0.0035 --add 688,135,52,70 --add 390,250,560,310 --pingpong --frames 121
  ```
  Ciclo avanti e indietro (10 s) invece della sfumatura fine-inizio, che sdoppiava il mantello; solo i
  primi 121 fotogrammi, perché al 121 la clip di Kling ha uno scatto.
  Soglia più bassa delle piazze, la cima della torre e la valle (la nebbia) aggiunte a mano. Il dipinto
  resta fermo ad alta risoluzione; il video si vede solo nella maschera (cavaliere, mantello, stendardo,
  erba, torre, valle). Il terzo destro, dietro i pulsanti, resta fermo.

## In 4K (2026-11-24)

Il menu era sgranato: il dipinto era 1672×941 e il video 720p copriva il 40% dello schermo.

- `sfondo_titolo_4k.png` (5440×3072): `image_to_image`, `kling-image-v4_0`, `img_resolution` 4k, da
  `sfondo_titolo.png` (6 crediti). Prompt: ingrandire lo stesso dipinto senza aggiungere, togliere o
  spostare nulla. Kling ha rifatto il quadro un po' più stretto sul cavaliere, ma tutto il resto è uguale.
- `anima_titolo_4k.mp4` (3832×2164, 10 s): `image_to_video`, `kling-video-v4_0`, 4k, `first_image` e
  `tail_image` = lo stesso dipinto ridotto a 3584×2024 (350 crediti). Primo e ultimo fotogramma uguali:
  il ciclo si chiude da solo. Prompt come sopra, più "Seamless looping living painting: the video must
  end exactly as it begins, the last frame identical to the first" e "settle back to their starting shape".
- In gioco, a 3840×2160: la maschera si calcola a 1280×720 con `anima.py` (nuove opzioni `--size`, `--q`),
  poi `anima_4k.py` ingrandisce maschera e dipinto e codifica il video, togliendo l'ultimo fotogramma
  (ripete il primo) e sfumando gli ultimi 8 nei primi:
  ```bash
  ffmpeg -i art_src/menu/anima_titolo_4k.mp4 -vf scale=1280:720 -c:v libx264 -crf 12 -an /tmp/clip720.mp4
  python3 -I -B tools/arte/village/animazioni/anima.py <site-packages> . titolo /tmp/clip720.mp4 --dest /tmp/m --still art_src/menu/sfondo_titolo_4k.png --thr 0.0035 --add 688,135,52,70 --add 390,250,560,310 --frames 240 --fade 0.33
  python3 -I -B tools/arte/menu/anima_4k.py <site-packages> /tmp/m/anima_maschera.png
  ```

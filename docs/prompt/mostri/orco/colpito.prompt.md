# Orco, clip `colpito` (prova da plugin Kling)

- Strumento: `image_to_video`, modello `kling-video-v4_0_flash` (lo stesso delle altre cinque clip)
- Parametri: `duration` 3, `resolution` 720p, `imageCount` 1, niente `aspect_ratio` (segue l'immagine)
- `first_image`: `inizio_16x9.png`
- Consumo reale: da misurare (saldo prima e dopo)

## Prompt

```text
Side view of the same creature from the reference image, facing right. It is struck by a heavy blow from the front: it recoils backward, staggers, then recovers to its fighting stance. Both hands keep hold of the club. Static camera, full body always in frame with space above the head, flat solid green background, no shadows, no camera movement. Smooth continuous motion, video at 24 frames per second, 3 seconds long. Landscape 16:9 video. Flat solid saturated bright green #00FF00 background. Camera zoomed out: the whole creature and its entire weapon always fully inside the frame with wide empty green margins on every side, especially above and in front of it. No breath vapor, no smoke, no particles.
```

## Esito della prova (22/11/2026)

- Consumo: 18 crediti (6 al secondo).
- Difetto: "struck by a heavy blow" ha fatto inventare a Kling un proiettile che arriva in faccia e lascia una nuvoletta.
- Recupero: `colpito_pulito.mp4` contiene i fotogrammi 0, 9, 10, 11, 12, 12, 11, 10, 0 di `colpito.mp4` (contati da 0),
  con la nuvoletta coperta di verde. Taglio: `--name colpito --feet 0.12 --fps 12 --hit 1`.
- Per i prossimi mostri descrivere solo la reazione del corpo, senza nominare il colpo.

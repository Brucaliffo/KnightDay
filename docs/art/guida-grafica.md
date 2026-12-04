# Guida grafica — sfondi dipinti con AI

Obiettivo: arene **dipinte a mano**, cupe e atmosferiche, dove i cavalieri si muovono
anche in profondità (avanti/indietro) su un pavimento in prospettiva.

Si parte da **un solo sfondo** (`foresta`). Quando quello funziona nel gioco, si fanno gli altri
con lo stesso stile, usando il primo come riferimento.

## 1. Regole tecniche (importanti, altrimenti i piedi non poggiano sul terreno)

| Cosa | Valore |
|---|---|
| Formato | **panoramico 32:15** (es. 3072×1440). Minimo accettabile: 2:1 |
| Altezza minima | 1080 px (meglio 1440) |
| Inquadratura | laterale, camera ad altezza d'uomo, sguardo dritto |
| Orizzonte | a circa **metà altezza** (55% dall'alto) |
| **Terzo inferiore** | **pavimento piatto e vuoto** in leggera prospettiva: terra, erba, pietra. Niente rocce, alberi, personaggi o oggetti: i cavalieri camminano lì sopra |
| Bordi | niente cornici, testo, loghi, firme |
| File | PNG, nome `full.png` |

Dove metterlo:

```
assets/backgrounds/foresta/full.png
```

Poi avvia il gioco: in console compare `arena 'foresta': painted art`.
Se l'immagine è troppo stretta compare un avviso e il pavimento non coincide.

**Quale strumento**: va bene qualunque generatore che permetta formati panoramici
(Midjourney `--ar 32:15`, Leonardo, Ideogram, Firefly...). ChatGPT genera al massimo 3:2:
in quel caso allarga poi i lati con un "espandi immagine" (Photoshop *Espansione generativa*,
Photopea, o lo stesso strumento AI) fino a 32:15.

## 2. Stile (da incollare all'inizio di ogni prompt)

Lascio i prompt in inglese: i generatori rendono meglio.

```text
Hand-painted 2D video game background, side view, painterly gouache and oil illustration with
visible brush strokes, dark medieval fantasy, gritty and moody, rich atmospheric perspective with
haze between planes, warm golden key light from the upper left, cool blue-violet shadows, muted
earthy palette with a few saturated accents, crisp detail in the midground, soft simplified shapes
in the far distance. Camera at human eye level looking straight ahead, horizon at about 55% of the
image height. The bottom third of the image is flat, open, walkable ground seen in gentle
perspective, completely empty: no rocks, plants, objects, characters or animals on it.
Wide panoramic composition, aspect ratio 32:15.
No people, no characters, no creatures, no text, no letters, no logo, no UI, no frame, no border,
no signature, no watermark.
```

Midjourney: aggiungi in fondo `--ar 32:15 --style raw`.
Per gli sfondi successivi aggiungi lo sfondo approvato come **riferimento di stile**
(Midjourney `--sref <url>`, oppure "use the attached image as style reference").

## 3. Le arene

Incolla il blocco di stile + la riga del luogo.

| Cartella | Prompt del luogo |
|---|---|
| `foresta` *(prima da fare)* | `SCENE: a clearing in an ancient oak forest at late afternoon, huge gnarled trunks framing the left and right edges, shafts of golden light through the canopy, distant misty trees fading to blue, the ground is packed earth with sparse short grass and fallen leaves.` |
| `palude` | `SCENE: a misty swamp at dusk, dead twisted trees and hanging moss in the background, still dark water with reflections in the distance, low fog, the ground is a raised strip of muddy earth and flattened reeds.` |
| `rovine` | `SCENE: ruins of an old stone temple overgrown with ivy, broken columns and a collapsed arch in the midground, cloudy sky with a break of warm light, the ground is cracked flagstones with moss in the gaps.` |
| `villaggio` | `SCENE: the muddy square of a fortified medieval village at night, timber-framed houses with warm lit windows, a palisade and a watchtower behind, torches, smoke rising, the ground is trampled mud with straw.` |
| `caverna` | `SCENE: a vast underground cavern, glowing pale blue crystals in the rock walls, stalactites in the dark upper area, a faint shaft of light from a crack above, the ground is smooth dark stone.` |
| `osservatorio` | `SCENE: the summit of a windswept hill at night under a huge pale moon, the ruined dome of an ancient stone observatory behind, stormy clouds lit by moonlight, the ground is worn stone paving with grass.` |

Genera 4 varianti, scegli quella dove il terzo inferiore è più pulito e piatto.

## 4. Controllo prima di consegnarlo

- [ ] Proporzioni almeno 2:1 (ideale 32:15), altezza ≥ 1080 px.
- [ ] Il terzo inferiore è pavimento vuoto, senza oggetti piantati sopra.
- [ ] Nessun testo, finta firma o cornice.
- [ ] Guardalo nel gioco: i piedi poggiano credibilmente sul terreno? Il fondale disturba la lettura dei cavalieri?

## 4b. Ripassata a pennello

Gli sfondi delle arene non vanno in gioco così come escono dal generatore: `tools/dipingi_sfondi.py`
li ripassa (pennellate al posto del dettaglio nitido, ombre più profonde nelle grotte, luci e muschio
meno accesi, trama di tela) da `art_src/sfondi/<luogo>_<n>.png`, che resta l'originale, a `assets/backgrounds/<luogo>/<n>/full.png`
(all'aperto le ombre e il cielo si scuriscono meno). Dopo aver cambiato o aggiunto uno sfondo:

```
python3 -P tools/dipingi_sfondi.py tana_foresta_1
```

Per provarlo in arena: `UI_ARENA=tana_foresta/1` forza quello sfondo in ogni scontro.

### Anche i personaggi

Cavalieri e mostri in arena ricevono la stessa ripassata, ma nel gioco e non sui file: `scripts/knight_tint.gdshader`
(`paint`, `paint_radius`) li dipinge mentre li disegna (pennellate Kuwahara, luci compresse, colori più calmi, ombre più
profonde), così i fotogrammi in `assets/characters/` restano gli originali. La forza è `PAINT` in
`scripts/sprite_knight_view.gd`; per confrontare prima e dopo: `UI_PAINT=0` (com'erano) o `UI_PAINT=1`.

```
UI_PAINT=0 godot --path . -s tests/arena_shot.gd -- prima.png tana_monti/1 troll knight troll
```

## 5. Livello avanzato (dopo): parallasse

Per avere la profondità che scorre quando la camera si sposta, lo stesso dipinto si separa in
livelli **della stessa dimensione**, trasparenti dove non c'è niente:

```
sky.png   far.png   mid.png   floor.png   front.png (opzionale, passa DAVANTI ai cavalieri)
```

Si fa partendo da `full.png` e ritagliando i piani in Photopea/Photoshop (cielo, colline lontane,
alberi intermedi, pavimento), riempiendo con l'AI i buchi lasciati dietro. Il gioco usa i livelli
automaticamente se `full.png` non c'è.

## 6. E i personaggi?

Per ora i cavalieri restano disegnati dal codice. Dopo il primo sfondo valutiamo come farli in
stile coerente: animare un personaggio richiede pezzi separati (testa, busto, braccia, spada,
scudo) o molte pose identiche, ed è la parte dove i generatori AI sono meno affidabili.

## 7. Provenienza

Per ogni immagine che entra nel gioco annota in `assets/manifest.json` lo strumento usato e la
data. Serve per le licenze e per la dichiarazione AI richiesta da Steam.

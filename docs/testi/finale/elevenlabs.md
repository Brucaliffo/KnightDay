# Finale — cosa generare con ElevenLabs

Mettere i file scaricati in `art_src/finale/suoni/` (effetti) e `art_src/finale/voce/` (voce), coi nomi indicati.
Li converto e li collego io (eco della cupola sulla voce, volumi, loop).

## Effetti sonori (Sound Effects)

Impostazioni: durata come indicata; "prompt influence" alta (~0.6–0.7). Generare 2–3 varianti e tenere la migliore.
Dove c'è scritto *loop*: attivare l'opzione loop se c'è.

| File | Durata | Prompt (in inglese) | Dove |
|------|--------|---------------------|------|
| `vento.mp3` | 30 s, loop | Cold wind moaning softly through a vast empty stone dome high above, distant and hollow, slow gusts, a faint whistle through a round opening in the roof, no rain, no birds | Sotto tutta la scena (sostituisce il vento sintetico) |
| `porta_chiusa.mp3` | 4 s | A colossal thick bronze and iron door closing far behind, slow heavy grinding of hinges, then a deep booming thud that echoes through a huge stone hall, dust falling | Fine del filmato d'ingresso, se quello di Kling non basta |
| `anelli.mp3` | 8 s | Giant ancient stone and bronze rings slowly starting to turn overhead, deep grinding rumble of stone on stone, metallic creaks and low clicks of a huge astronomical mechanism waking after centuries, echoing in a dome | L'occhio: gli anelli che girano (sostituisce `macina`) |
| `occhio.mp3` | 6 s | A deep otherworldly presence awakening, low resonant hum swelling slowly, like a vast eye opening, subtle choir-like overtones, eerie and sacred, no voices, no words | L'occhio: quando la pupilla si stringe |
| `sigillo_posa.mp3` | 2 s | A small heavy stone coin set into a stone socket, a precise click of stone and metal, close and intimate, small echo in a large hall | Altare: ogni Sigillo posato (4 volte, varianti) |
| `sigillo_acqua.mp3` | 3 s | A magical seal lighting up with the power of water, a soft liquid shimmer and a bright clear chime, gentle bubbling resonance | Altare: Sigillo verde-acqua (palude) |
| `sigillo_oro.mp3` | 3 s | A magical seal lighting up with ancient golden power, a warm metallic ring like an old bell struck softly, dust trembling | Altare: Sigillo d'oro (rovine) |
| `sigillo_foglia.mp3` | 3 s | A magical seal lighting up with the power of living forest, rustling leaves and a soft wooden resonant chime, a breath of wind | Altare: Sigillo verde (foresta) |
| `sigillo_ghiaccio.mp3` | 3 s | A magical seal lighting up with the power of ice and mountains, crystalline crackle of frost and a cold high glassy chime | Altare: Sigillo azzurro (monti) |
| `incisioni.mp3` | 4 s | Lines of light running through ancient stone engravings, rising magical energy hum spreading outward in circles, crackling softly, building up | Altare: le incisioni che si accendono |
| `buio.mp3` | 3 s | A deep low whoosh as all light is suddenly drawn away, the air going still, a soft sub-bass drop into silence | Altare: la colonna di luce che si spegne |

## Voce del Custode

Stessa voce e impostazioni delle righe già fatte, **un file per riga**. I testi, coi nomi dei file, sono nelle cartelle
dove vanno messi i file:

- `docs/testi/finale/voce/testi.md` — righe comuni (all'altare e chiusura): nella cartella padre, accanto a `0..7.mp3`.
- `docs/testi/finale/voce/eternita/testi.md`, `vita/testi.md`, `memoria/testi.md`, `dominio/testi.md` — per ogni finale
  la risposta del Custode alla scelta (`risposta_1..3`) e le righe sulle immagini (`fine_1..4`).

I sottotitoli italiani sono nella lore (sezione 12 e 12-bis): li metto io nel gioco.

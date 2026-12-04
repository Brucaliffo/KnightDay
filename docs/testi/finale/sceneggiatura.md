# Finale — Scena 1: ingresso nella sala e collocazione dei Sigilli

Riferimento canonico: `docs/KnightDay_Lore.md` sezioni 8, 9, 10, 12 (Scena 1).
Regole: sui quadri racconta la voce del Custode (inglese, sottotitoli nella lingua del giocatore), all'altare si rivolge al cavaliere; vento dalla cupola; il Custode non si vede mai;
Aldobrando non compare (solo nei quadri). Si parte subito dopo la vittoria sul Testimone.

## Struttura (circa 50 s, tutto saltabile)

| # | Pezzo | Mezzo | Durata | Crediti Kling |
|---|-------|-------|--------|---------------|
| A | Entrata nella sala | Kling | 10 s | ~100 |
| B | I sette quadri | Motore di gioco (immagini) | ~28 s | 0 |
| C | I Sigilli sull'altare | Kling | 8 s | ~80 |
| D | Attesa della voce | Motore (ultimo fotogramma di C fermo/animato) | — | 0 |

Totale Kling: ~180 crediti, solo dopo aver approvato tutti i fotogrammi qui sotto.

## A — Entrata (Kling, 10 s, un'unica inquadratura continua)

Fotogramma iniziale **A0 `soglia_aperta`**: inquadratura bassa come il filmato d'arrivo, la porta colossale
spalancata, dentro buio con una lama di luce dorata lontana; resti di nebbia sui gradini; a terra, sui gradini, il
Testimone sconfitto: un mucchio di stracci neri e il suo bastone. Il cavaliere, di spalle, in cima ai gradini sulla soglia, spada abbassata.

Fotogramma chiave/finale **A1 `sala_ingresso`**: l'interno visto da dietro il cavaliere, appena entrato:
sala circolare enorme, cupola emisferica con l'apertura in cima, colonna di luce dorata che cade sull'altare
rotondo al centro (quattro incavi vuoti), pareti curve con sette grandi quadri incorniciati **in penombra,
non leggibili** (i quadri veri li mostriamo nel pezzo B), torce, pavimento a cerchi concentrici.
Questo fotogramma serve anche da sfondo per i pezzi B e C.

Azione:
- 0–2 s: il cavaliere, in cima ai gradini e già rivolto verso la porta spalancata, si gira appena a guardare oltre
  la spalla il Testimone sconfitto sui gradini in primo piano: un mucchio di stracci neri e il bastone con la sfera
  armillare.
- 2–3 s: torna a guardare la porta e varca la soglia; la camera lo segue alle spalle.
- 3–8 s: la camera sale lentamente (gru) e rivela la cupola, l'apertura, la colonna di luce sull'altare.
- 8–10 s: la luce che entrava dalla porta alle sue spalle si stringe fino a sparire (la porta si richiude
  fuori campo: l'ombra del cavaliere sul pavimento si accorcia e svanisce). Silenzio, vento.

Il tonfo della porta lo aggiungiamo noi in gioco se Kling non lo fa bene.

## B — I sette quadri (motore di gioco, ~4 s l'uno)

Dalla stessa sala (A1 sfocato e scurito come fondo), un quadro alla volta a schermo: cornice dorata antica su
parete di pietra curva, luce di torcia che tremola, zoom lento. Nessuna scritta, nessuna voce: solo vento.
Su ogni quadro il Custode dice una riga (`scripts/finale_testi.gd`); il quadro resta finché ha finito.
Avanti col tasto, salto di tutto il pezzo con Esc.

| Ordine | Quadro (lore §9) | Sorgente |
|--------|------------------|----------|
| 1 | Il cavaliere senza corona | `assets/prologo/racconto/cavaliere.png` |
| 2 | Il Primo Patto | `patto.png` |
| 3 | L'incoronazione | `incoronazione.png` |
| 4 | Il re che non invecchia | `eterno.png` |
| 5 | La congiura | `congiura.png` |
| 6 | La richiesta | `richiesta.png` |
| 7 | La Notte Senza Aurora, il re nel terrore | `art_src/finale/quadri/7.png` (nuovo) |

Il settimo resta a schermo più a lungo (~6 s), con uno zoom lento sul volto terrorizzato del re.

Verifica dei quadri del prologo:
- 1, 2, 3, 5, 6 corrispondono.
- 4 (`eterno`): c'è il re col medaglione stretto al petto e figure dietro, ma i figli invecchiati non si leggono
  bene. Va bene così, oppure si ritocca.
- 7 (`notte`): sole nero e Sigilli che volano via, ma **Aldobrando non c'è**.
  Rifatto (`art_src/finale/quadri/7.png`): il re impotente sotto il sole nero, il volto stravolto dal terrore.
- I quadri 2 e 6 mostrano già l'interno dell'Osservatorio (sala a cupola, colonna di luce, altare): A1 va
  disegnato coerente con quelli.

## C — Altare (Kling, 8 s)

Fotogramma iniziale **C0 `altare_inizio`**: inquadratura media dell'altare rotondo nella colonna di luce, i
quattro incavi vuoti; la mano destra guantata del cavaliere (stesso guanto del filmato d'arrivo) entra da
destra coi quattro Sigilli.

Fotogramma finale **C1 `altare_fine`**: i quattro Sigilli incastonati e accesi (acqua, oro, verde, ghiaccio),
le incisioni dell'altare illuminate, la luce dorata dall'alto più fioca.

Azione:
- 0–5 s: posa i Sigilli uno alla volta negli incavi; ognuno si accende.
- 5–7 s: le incisioni del pavimento e dell'altare si illuminano partendo dai Sigilli, a cerchi.
- 7–8 s: la colonna di luce dorata si spegne per un istante. Buio, solo i Sigilli accesi.

## D — La voce (motore di gioco)

Sul fotogramma C1, appena la luce torna, parte la voce del Custode (Scena 2 del lore), con sottotitoli.
Qui finisce la Scena 1; il dialogo, la scelta e i finali sono i passi successivi.

## Da preparare prima di Kling (immagini, nessun credito Kling)

1. A1 `sala_ingresso` — prima di tutte: fissa l'aspetto della sala.
2. A0 `soglia_aperta`
3. C0 `altare_inizio`, C1 `altare_fine`
4. ~~Il settimo quadro~~ fatto.

## Decisioni prese

- Testimone sconfitto: mucchio di stracci neri, bastone sui gradini. Fotogramma A0 scelto: `art_src/finale/soglia/soglia.png`
  (porta gigante, battenti di bronzo aperti all'interno, cavaliere di spalle verso la porta).
- I quadri si fanno **prima** di A1, perché nella sala si intravedono già.
- Quadro 4: rifatto, senza il sigillo stretto in mano a quel modo. Quadro 7: rifatto, il re col volto di terrore (non più graffiato: negli altri quadri il volto è intatto).
- I Sigilli sono piccoli come monete (stavano tutti in una mano): anche all'altare e nei quadri.
- Voce del Custode: ElevenLabs.
- Altare: i quattro incavi grandi che si vedono da lontano restano; dentro ciascuno c'è un incavo piccolo, della
  misura di un Sigillo (una moneta), dove il cavaliere lo posa. Si vede nel primo piano dell'altare (C0/C1).
- Porta che si richiude: luce e ombra (scelto dopo le prove). Kling per A: first_image `soglia/soglia.png`,
  keyframe_1 `porta_prove/luce_aperta.png` (dentro la sala, lama di luna dalla porta e ombra lunga),
  tail_image `porta_prove/luce_chiusa.png` (porta chiusa: niente lama, niente ombra, polvere). 10 s, 720p.
- Quadri a schermo intero, ma si deve vedere che sono appesi al muro (cornice, parete di pietra, luce di torcia).

## Decisioni aperte (superate)

- Il Testimone sconfitto: nessuna traccia (si è dissolto) o il suo bastone a terra sui gradini?
- La porta che si richiude: solo luce/ombra (come sopra) o un controcampo dall'interno?
- I quadri: in sequenza a schermo intero (proposta) o carrellata continua lungo la parete curva?

## Stato

- A fatto: `assets/filmati/finale_entrata.ogv` (10 s, 60 fps interpolati da 24), sorgente `art_src/finale/filmati/entrata.mp4`
  (non committata). Non ancora collegato al gioco.
- B fatto: `scripts/teatro_finale.gd` (prova da solo con `TEATRO=finale`): prima il filmato A, poi i sette quadri
  (`assets/finale/quadri/1..7.png`, 2560x1440), spinta lenta, torcia che tremola, polvere; il settimo si avvicina al volto
  del re. Un tasto passa al quadro dopo, Esc salta. Vento provvisorio sintetico (`assets/audio/finale/vento.ogg`):
  da rifare con ElevenLabs insieme alla voce.
- Voce narrante sui quadri (deciso 29/11/2026): il Custode, una riga per quadro. Voce **sempre in inglese**
  (ElevenLabs), sottotitoli nella lingua scelta dal giocatore. Testi: `scripts/finale_testi.gd`
  (EN = copione da registrare). File attesi: `assets/audio/finale/voce/1..7.ogg`; finché mancano si vede solo
  il sottotitolo. La musica si abbassa sotto la voce. Prova coi sottotitoli inglesi: `TEATRO=finale_en`.
- Voce registrata (ElevenLabs, voce progettata: anziana, profonda, roca). Sorgenti `art_src/finale/voce/1..7.mp3`
  (non committate); lavorate con `tools/voce_cupola.py`: nessun taglio dentro le righe (le pause vanno messe nella registrazione,
  `<break time="0.8s" />`), 10% più lente (stesso tono),
  riverbero della cupola (~3 s) più un'eco distinta a 0,35 s, volume a -16 LUFS. In gioco: `assets/audio/finale/voce/1..7.ogg`.
- L'occhio del Vegliante (tra A e B): la porta si è chiusa, la camera guarda in alto nella cupola
  (`assets/finale/cupola.png`, da `art_src/finale/sala/cupola_anelli.png`). La luce cala, i tre anelli incisi attorno
  all'apertura girano ognuno per conto suo (suono `assets/audio/finale/macina.ogg`, sintetico, da rifare), l'apertura
  si stringe in una fessura verticale di luce e gli anelli si accendono: un occhio che guarda giù. Shader
  `scripts/occhio.gdshader`. Il Custode dice la prima riga (`INTRO` in `scripts/finale_testi.gd`, voce `voce/0.ogg`
  da registrare): "Another one stands where he once stood. Look, and remember what he was."
- C fatto: `assets/filmati/finale_altare.ogv` (8 s, 60 fps interpolati), sorgente Kling `art_src/finale/filmati/altare_dl/altare.mp4`
  (non committata), da C0 `sala/altare_inizio.png` a C1 `sala/altare_fine.png`. In scena dopo il settimo quadro;
  l'ultimo fotogramma resta fermo (`ALTAR_HOLD`) dove andrà la voce del Custode (D). Audio di Kling tenuto basso.
- Filmato comune fatto: `assets/filmati/finale_comune.ogv` (10 s, 60 fps), sorgente Kling `art_src/finale/filmati/comune_dl/comune.mp4`
  (non committata): dall'altare acceso (`sala/altare_fine.png`) al fascio nella cupola (`sala/comune_fascio.png`) a Valdombra
  dall'alto con l'onda di luce (`sala/comune_valdombra.png`). Neutro bianco e oro: in gioco va tinto col colore del finale.

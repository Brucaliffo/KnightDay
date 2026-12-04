# Gli attacchi a distanza dei mostri di livello 3

Stato: **il cornuto è fatto** (le radici, nel codice e provato); gli altri sono ancora una proposta. Riguarda i quattro mostri soli delle tane di livello 3
(`melmoide`, `cavaliere_caduto`, `cornuto`, `guardiano`) e il Testimone dell'Osservatorio.

## Il problema

I mostri di livello 3 sono lenti: camminano tra il 41% (melmoide) e il 90% (cavaliere caduto) del passo
di un cavaliere, e caricano i colpi da 1,5 a 1,9 volte più piano. Chi indietreggia scappa
sempre, e allora basta uno schema fisso: stoccata, due schivate indietro, aspettare, ripetere. Contro il
troll come contro il cornuto si vince sempre allo stesso modo, senza mai scambiare colpi.

| Mostro | Passo (×cavaliere) | Carica (×cavaliere) | Lo raggiungi scappando? |
|---|---|---|---|
| Melmoide | 0,41 | 1,7 | mai |
| Guardiano | 0,60 | 1,9 | mai |
| Cornuto | 0,70 | 1,7 | mai |
| Cavaliere caduto | 0,90 | 1,5 | quasi mai |
| Testimone | 1,00 | 1,1 | alla pari |

## L'idea

Se il cavaliere si stacca, il mostro **si ferma anche lui** e, da lontano, **lo riporta da sé o gli
impedisce di andarsene**. Il colpo a distanza non serve tanto a fare danno: serve a togliere la fuga e
riportare lo scontro corpo a corpo, dove il mostro lento è forte. Chi resta lì e combatte se la vede col
mostro di sempre, chi scappa finisce comunque davanti a lui, e spesso nel momento peggiore.

Regole comuni:

- **Quando lo fa.** Quando il cavaliere resta fuori dalla sua portata (più di ~120 oltre il suo colpo)
  per più di ~1,5 s, oppure subito dopo averlo colpito, se si allontana (il colpo e fuga). Mai mentre il
  cavaliere gli sta addosso: da vicino combatte come adesso.
- **Ogni quanto.** Una volta ogni 5–8 s (Facile 9–12 s, Difficile 4–6 s). Sotto metà vita (la sua
  "rabbia", come il Testimone e il drago) un po' più spesso.
- **Si vede arrivare.** Ogni colpo ha una posa di carica e un suono riconoscibili. È difficile, ma mai a
  sorpresa: si muore per un errore, non per sfortuna.
- **Si evita con una schivata al momento giusto** (quando il colpo arriva: radici, artiglio, spettri).
  La guardia non lo ferma. Schivare troppo presto non serve.
- **Costa fiato al mostro** (come il colpo forte): chi l'ha evitato ha qualche istante per avvicinarsi lui,
  alle sue condizioni.

## I cinque colpi

### Cornuto: le radici

Fa il gesto di far crescere qualcosa dalla terra (lo stesso della sua finish) e **sotto i piedi del
cavaliere spuntano radici** che lo avvolgono.

- Preso: **immobile fino a 3 secondi**. Non cammina, non schiva, non para, non colpisce. Il cornuto
  intanto avanza verso di lui.
- Le radici lo lasciano **dopo il colpo del cornuto** (o dopo 3 s): se il cornuto arriva da lui in
  tempo, il colpo se lo prende, senza parata né schivata. Un colpo che il cornuto ha già cominciato
  lo tiene preso anche oltre i 3 s, finché arriva; se va a vuoto, le radici lo lasciano.
- Si evita: schivando nel momento in cui le radici spuntano (la terra si muove 0,4 s prima).
  Colpirlo durante il gesto non lo ferma: incassa il colpo e va avanti.
- Cosa insegna: il tempo giusto della schivata, non la distanza.

Com'è nel codice: il gesto dura 1,5 s, le braccia tornano giù in 0,6 s, costa 30 di fiato
(`scripts/monsters.gd` "ranged", `FighterSim` "radici" e stato `ROOTED`, `ArenaSim._resolve_roots`,
`BotBrain._ranged`). Lo usa quando il cavaliere resta oltre 120 dalla sua portata per 1,5 s, oppure entro
3 s dall'averlo colpito se si è allontanato; mai nei primi 3 s dello scontro. Le radici prendono tutti i
cavalieri davanti a lui, a qualunque distanza e profondità.

Perché 3 s e non 2: con `tests/schema_fuga.gd` (stoccata, due schivate indietro, attesa) con 2 s il
cornuto non arrivava mai in tempo a colpire (0 volte su 8 scontri): è lento e prima deve abbassare le
braccia. Con 3 s arriva. Da quando le radici lo lasciano solo dopo il colpo, ogni volta che lo
prendono il colpo arriva (Facile 4 su 4, Medio 1 su 1, Difficile 7 su 7 in 8 scontri; prima 0).

### Melmoide: l'artiglio

Allunga di colpo un artiglio di melma lungo la corsia (la profondità) del cavaliere: se lo prende **lo
aggancia e lo tira fino davanti a sé**, già a portata del suo colpo.

- Preso: piccolo danno, trascinato fino al melmoide, un attimo stordito all'arrivo. Il melmoide carica il
  colpo mentre lo tira: chi arriva deve parare o schivare subito.
- Si evita: cambiando corsia (in profondità) prima che parta, oppure schivandolo quando arriva. Parare non
  serve: l'artiglio prende anche chi ha la guardia alzata.
- Cosa insegna: muoversi in profondità, la terza dimensione che oggi quasi non si usa.

### Guardiano di pietra: da decidere

Il muro di massi alle spalle è tolto (troppo lavoro per quello che dà). Resta da scegliere cosa fa.

### Cavaliere caduto: gli spettri

Pianta la spada a terra e chiama: **spettri** escono dal suolo intorno al cavaliere, **lo sollevano e lo
portano vicino a lui**, e lo lasciano cadere davanti alla sua spada.

- Preso: piccolo danno, sollevato e portato (fuori dal combattimento per tutto il volo, come le ali del
  drago), si rialza davanti al cavaliere caduto.
- Si evita: solo schivando quando gli spettri sbucano. Parare non serve.
- Cosa insegna: guardare il mostro anche da lontano: la posa della spada piantata è l'avviso.

### Testimone: il passo dietro di te

Si dissolve e **ricompare dietro il cavaliere** in ~1 s, già con il colpo caricato.

- Prima di sparire lascia un segno: il suono e **un'ombra che si allarga dietro le spalle del cavaliere**.
  Dove compare l'ombra, compare lui.
- Si evita: **girandosi e parando** (il suo colpo da dietro si para normalmente, anche perfetto) oppure con
  una schivata in avanti, lontano dall'ombra, nel momento in cui ricompare.
- Non serve solo contro chi scappa: lo usa anche contro chi lo tiene a distanza con le stoccate.
- Cosa insegna: guardare dietro di sé; è il boss finale, deve chiedere tutto quello imparato prima.

## Perché funziona contro lo schema

| Schema di oggi | Cosa succede adesso |
|---|---|
| Stoccata e via, indietro | dopo il colpo e fuga il mostro ti riprende subito |
| Restare lontani ad aspettare | dopo 1,5 s fuori portata arriva il colpo a distanza |
| Scappare | le radici ti fermano; artiglio, spettri e Testimone ti riportano da lui |
| Parare tutto | la guardia non ferma nessuno dei cinque |

E la parata perfetta a schema (già fatta) punisce chi ripete la stessa apertura da vicino: da lontano e
da vicino, uno schema fisso ora non basta più.

## Cosa serve per farlo

### Codice (una volta per tutti)

Fanno una di due cose al cavaliere: **lo tengono fermo** (radici) o **lo spostano** verso il
mostro (artiglio, spettri; il Testimone invece si sposta lui). Il
motore comune è quindi piccolo:

- **Un colpo nuovo** per i mostri (`"distanza"`), come oggi il fuoco e le ali del drago: dati in
  `scripts/monsters.gd` (`"ranged"`: tipo, quando, carica, durata, effetto).
- **Stati del cavaliere**: legato (non cammina né schiva), trascinato o portato (si muove verso un punto,
  fuori dal combattimento come lo sbalzato).
- **Le radici** come cosa a terra nell'arena (`scripts/arena_sim.gd`), con posizione e durata,
  nello snapshot, così vanno anche in multigiocatore.
- **Il cervello** (`scripts/bot_brain.gd`): quando il cavaliere si stacca o fa colpo e fuga, il mostro si
  ferma e tira; la difficoltà ne cambia la frequenza.
- **Test**: ognuno dei cinque si evita con la sua risposta e prende chi scappa; il banco
  `tests/schema_giocatore.gd` con un giocatore che fa stoccata e fuga deve smettere di vincere sempre.

### Grafica e suoni

| Mostro | Il mostro | L'effetto | Da dove |
|---|---|---|---|
| Cornuto | il gesto di far crescere | radici che spuntano e lo avvolgono | **fatto**, zero crediti: il gesto è `assets/characters/monsters/cornuto/distanza` (93 fotogrammi, dai 0-92 della finish a una mano, ritagliati con `tools/cornuto_gesto.py`; si carica all'inizio dello scontro); il cavaliere avvolto è una clip Kling (`radici`, solo fotogramma di partenza, 30 crediti l'una): `art_src/knight/robusto/radici.mp4` per la spada a due mani e `art_src/armi/spada_scudo/radici.mp4` per i cavalieri con lo scudo (ascia e mazza usano questa, come il bruciato); le radici si avvolgono una volta e poi lui si dibatte in ciclo, le punte sul terreno sfumate con `tools/radici_bordi.py`; si carica all'inizio di uno scontro col cornuto. Quando lo lasciano, schegge di radice disegnate (`SpriteKnightView._draw_root_splinters`); senza clip (un set nuovo) le radici sono disegnate (`_draw_roots`) |
| Melmoide | allunga l'artiglio | l'artiglio teso e l'aggancio | clip nuova |
| Cavaliere caduto | spada piantata, richiamo | spettri che sollevano il cavaliere | clip nuova; gli spettri possono riusare i disegni dello `spettro` (è già trasparente); il volo del cavaliere si fa come lo sbalzato |
| Testimone | si dissolve e ricompare | ombra dietro il cavaliere | un effetto sui suoi disegni, senza clip nuova |

Le clip si fanno come le altre (Kling, poi `tools/video_to_sprites.py`); come sempre, prima si scelgono
insieme i fotogrammi di partenza e di arrivo.

### Ordine proposto

1. **Il motore comune più il cornuto**: le radici sono il caso più semplice (il cavaliere sta fermo) e
   non costano crediti; si prova subito se tolgono davvero la fuga.
2. Melmoide (trascinato).
3. Cavaliere caduto (portato: riusa lo sbalzato e gli spettri).
4. Testimone (il più delicato: deve essere difficile ma giusto).
5. La grafica vera, mostro per mostro.

## Domande aperte

- I nomi dei colpi e gli avvisi a schermo li scrivi tu.
- Anche i mostri di livello 2 veloci (lupo mannaro, spettro) devono avere qualcosa, o la fuga contro di
  loro va già bene così?
- Il drago resta com'è: è fermo, il suo fuoco è già il suo attacco a distanza.

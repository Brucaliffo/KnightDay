# Gli attacchi a distanza dei mostri di livello 3

Stato: **il cornuto è fatto** (le radici, nel codice e provato); **il melmoide è fatto** (la zolla di
fango); **il cavaliere caduto è fatto** (gli spettri); **il guardiano è fatto** (lo sguardo di
pietra); **il Testimone è fatto** (il passo dietro di te). Riguarda i quattro mostri soli delle tane di livello 3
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
- **Si evita con una schivata al momento giusto** (quando il colpo arriva: radici, zolla, spettri).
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

### Melmoide: la zolla di fango

(Deciso il 4 dicembre 2026 al posto dell'artiglio che trascinava, che non agganciava bene.) Lancia una
zolla di fango dove sta il cavaliere: **se lo prende scivola e cade**, e il fango resta a terra.

- Preso: un po' di danno, scivola e resta a terra un momento; il melmoide intanto gli va incontro.
- Mancato o preso, **la zolla lascia una pozza per 20 secondi**: chi ci mette piede scivola (senza
  danno). I mostri ci camminano sopra.
- Si evita: spostandosi dal punto mirato dopo l'avviso, oppure schivando quando atterra. Parare non serve.
- Cosa insegna: guardare dove si mettono i piedi; l'arena si riempie di fango e scappare diventa più
  difficile.

Com'è nel codice (`scripts/monsters.gd` "ranged" "zolla", `FighterSim` "zolla" e stato `SLIPPED`,
`ArenaSim._throw_mud`, `_fly_mud` e `_slip_knights`, `BotBrain._ranged`). Lo usa con le stesse regole
delle radici. Il gesto dura 0,65 s, poi 0,7 s per tornare in guardia, e costa 30 di fiato. 0,3 s prima del
lancio prende la mira: il punto dove sta in quel momento il cavaliere più vicino davanti a lui (evento
`mud_aim`, a terra si vede l'ombra della pozza). La zolla vola 0,4 s, fino a 1100 di distanza. Prende chi
è a meno di 75 lungo il pavimento e 30 in profondità dal punto mirato e non sta schivando: 10 di danno,
anche con la guardia alzata, e 1,6 s a terra (`SLIP_TIME`). Lascia la pozza lì, grande quanto il punto
che colpisce, per 20 s (`MUD_LIFE`). Chi entra in una pozza scivola nella direzione in cui andava; chi ci
sta già dentro (dopo esserci caduto) non scivola di nuovo finché non ne esce. Il cervello, quando il
cavaliere è a terra, gli va incontro per colpirlo mentre si rialza.

Grafica: il gesto del melmoide è la clip Kling `art_src/mostri/melmoide/distanza.mp4` (Flash, 3 s, 18
crediti), fotogrammi 0-2,58 s a 12 al secondo, colpo al fotogramma 15, il fango spruzzato sfumato al bordo
e tolto dal pavimento con `tools/melmoide_distanza_bordi.py`. La zolla è uno spruzzo di 18 grumi che
volano ad arco e piovono sul punto mirato: sono pezzi del fango del suo stesso corpo, ritagliati dal
fotogramma di partenza con `tools/melmoide_grumi.py` (`assets/characters/monsters/melmoide/grumi`); la
pozza è dipinta (quattro chiazze con ossa, teschi ed elmi delle vittime affondati, `chiazze_melma`), presa
dalla luce del pavimento sotto (`scripts/arena_mud.gd`). Il cavaliere che scivola usa la sua clip `sbalzato` da dove ricade.

Con `tests/schema_fuga.gd` (stoccata, due schivate indietro, attesa; 8 scontri, Medio) quel giocatore
cade 62 volte (zolle e pozze), il melmoide lo colpisce 30 volte (senza zolla 0) e i suoi colpi a segno
scendono da 88 a 72. Il giocatore del banco non guarda dove mette i piedi: ci passa sopra di continuo.

#### Attraverso le pozze (5 dicembre 2026)

Era il più scarso dei livello 3: meno danno, nessuna catena di colpi, il passo più lento, e la zolla non
riportava a sé chi scappava (cade 1,6 s, ma a passo 0,41 il melmoide da lontano non arrivava mai in
tempo). Ora:

- **Numeri:** danno 5 (era 4), stamina 4 (era 5: 150 invece di 175), combo 1 (due colpi di fila).
- **Le pozze sono sue.** Se il cavaliere si tiene lontano e una pozza gli è vicina (entro 330 da lui e
  almeno 200 più vicina a lui che al melmoide), il melmoide **si scioglie nel fango** dove sta (la sua clip
  di crollo, 0,5 s) e sparisce, lasciando lì una pozza nuova. Appena è sparito **la pozza vicina al
  cavaliere ribolle** (bolle, cerchi, schizzi: l'avviso, 0,4 s), poi **risale dal bordo di quella pozza
  verso di lui**: il mucchio di fango si rialza (la clip di crollo al contrario, 0,3 s) e il suo fendente
  parte già a metà carica. Chi è ancora dentro quella pozza scivola e se lo prende a terra. La pozza da cui è uscito
  sparisce (si è ripreso il suo fango). Mentre è sotto, niente lo tocca.
- Si evita: schivando fuori dalla pozza che ribolle (camminando dal centro non si fa in tempo), o parando
  e schivando il colpo quando è risalito.
- Cosa insegna: le pozze non sono solo terreno scivoloso, sono le sue porte. Più ne lancia, meno posti
  sicuri restano nell'arena.

Com'è nel codice: `monsters.gd` "ranged_alt" "pozza", `FighterSim` "pozza" (`POOL_SINK`, `POOL_NEAR`,
`POOL_GAIN`, `POOL_RISE`, `pool_ready`, `pool_press`), `ArenaSim._pool_scan`, `_pool_through`,
`_pool_rise`; il cervello (`BotBrain._through_pool`) lo usa con una pausa sua (0,8 di quella dei colpi a
distanza), solo col cavaliere in piedi e lontano da almeno 0,6 s, e non prima di 1,2 s da quando era a
terra nel suo fango (allora gli va incontro a colpirlo); la zolla resta col suo ritmo.
Grafica: `sprite_knight_view.gd` (scioglimento e risalita con la clip `morte`), `arena_mud.gd` (la pozza
che ribolle, quella che si svuota). Per registrarlo: `BOT_LONTANO=1` fa stare il cavaliere del bot a
450-650 dal mostro senza mai attaccare.

Tempi accorciati lo stesso giorno (troppo facile allontanarsi): zolla 0,65 s di gesto, mira 0,3 s, volo
0,4 s (dall'ombra a terra all'impatto 0,7 s invece di 1,05); pozza 0,9 s in tutto.

Con `tests/schema_fuga.gd` (Medio, 8 scontri): il giocatore che si tiene lontano (`LONTANO=1`, mai a
meno di 500) prima non veniva mai colpito, ora 32 volte (non guarda le bolle: è il massimo); quello della
stoccata e due schivate viene colpito 32 volte (prima 28) e ne mette a segno 51 (prima 72). Da vicino, con
`tests/schema_giocatore.gd`, i colpi subiti con la spada salgono da 28 a 41.

### Guardiano di pietra: lo sguardo di pietra

(Il muro di massi alle spalle è tolto: troppo lavoro per quello che dà.) Si ferma e si raddrizza, le rune
gli si accendono dai pugni agli occhi, e fissa davanti a sé: **dagli occhi parte un raggio arancione verso
ogni cavaliere davanti a lui**, a qualunque distanza.

- Il gesto: carica 1,8 s, costa 30 di fiato; gli occhi si accendono 0,5 s prima del raggio (l'avviso).
- Preso: la pietra gli sale dai piedi in 1 s, poi è una statua (non cammina, non para, non colpisce, non
  schiva) per 3 s, con un leggero tremito. Lo sguardo non toglie vita.
- Si evita: solo schivando quando parte il raggio. Parare non serve.
- Il primo colpo che lo raggiunge da statua rompe la pietra e fa **1,5 volte** il danno; se nessuno lo
  colpisce, dopo 3 s la pietra si sbriciola e lui è libero.

### Cavaliere caduto: gli spettri

(Cambiato il 4 dicembre 2026: gli spettri non lo portano più da lui, gli girano attorno.) Pianta la spada
a terra e chiama: **gli spettri escono dalla spada, volano fino al cavaliere e gli girano attorno al
corpo**; lui si dimena cercando di scacciarli e intanto il cavaliere caduto gli si avvicina.

- Preso: resta sul posto a dimenarsi (non cammina, non para, non colpisce, non schiva) e gli spettri gli
  tolgono vita ogni secondo, finché il colpo del caduto non lo raggiunge o il tempo non finisce.
- Si evita: solo schivando quando gli spettri arrivano. Parare non serve.
- Cosa insegna: guardare il mostro anche da lontano: la spada piantata e gli spettri in volo sono l'avviso.

Com'è nel codice (`scripts/monsters.gd` "ranged" "spettri", `FighterSim` "spettri" e stato `HAUNTED`,
`ArenaSim._resolve_roots`, `_haunt_knights` e `_release_roots`, come le radici). Il gesto dura 1,7 s, poi
0,7 s, e costa 30 di fiato. 0,8 s prima della fine del gesto, appena la spada tocca terra, gli spettri escono dalla spada (evento
`haunt_warn`) e volano verso ogni cavaliere davanti a lui, a qualsiasi distanza; chi in quel momento
schiva li evita (gli passano oltre e svaniscono). Preso: 4 vita al secondo (`HAUNT_DPS`) per al massimo
3,5 s; un colpo del caduto partito mentre è preso lo tiene lì finché non arriva. Gli spettri sono i
spettri in volo, lunghi e senza armi (`spettro/volo`, clip Kling dall'immagine dell'utente), lunghi 2/3 del cavaliere, tre che girano attorno al suo corpo ad altezze diverse (gambe, busto, testa); ai suoi fianchi svaniscono e si girano senza farsi vedere (di taglio si vedrebbe che sono piatti)
passandogli davanti e dietro (`scripts/arena_spirits.gd`). Lui si dimena con i suoi fendenti e rovesci,
girandosi a volte verso quelli alle spalle (`SpriteKnightView`, `HAUNT_SWING`).

Con `tests/schema_fuga.gd` il caduto non li usa mai: è veloce (0,9), lo riprende sempre prima che stia
abbastanza lontano. Va provato in gioco contro chi scappa davvero.

### Testimone: il passo dietro di te

Si dissolve e **ricompare dietro il cavaliere** in ~1 s, già con il colpo caricato.

- Prima di sparire lascia un segno: il suono e **un'ombra che si allarga dietro le spalle del cavaliere**.
  Dove compare l'ombra, compare lui.
- Si evita: **girandosi e parando** (il suo colpo da dietro si para normalmente, anche perfetto) oppure con
  una schivata in avanti, lontano dall'ombra, nel momento in cui ricompare.
- Non serve solo contro chi scappa: lo usa anche contro chi lo tiene a distanza con le stoccate.
- Cosa insegna: guardare dietro di sé; è il boss finale, deve chiedere tutto quello imparato prima.

Com'è nel codice (`scripts/monsters.gd` "ranged" "passo", `FighterSim` "passo", `vanished()` e
`begin_blow`, `ArenaSim._step_through` e `_step_appear`). Parte con le stesse regole degli altri colpi a
distanza e va verso il cavaliere più vicino. Il gesto dura 1 s e costa 30 di fiato: in 0,4 s
(`STEP_VANISH`) svanisce in fumo scuro e da lì non si può colpire né spingere. Intanto un'ombra si allarga
per terra dietro il cavaliere (evento `step_warn`) e lo segue fino a 0,3 s dalla fine (`STEP_LOCK`), poi
si ferma (`step_lock`). Lui ricompare sull'ombra, girato verso il cavaliere (`step_appear`), e parte subito
un fendente normale (0,42 s di carica). Il cavaliere si gira da solo verso di lui: il colpo si para, si
schiva, o si evita allontanandosi dall'ombra. L'ombra sta a 248 px dal cavaliere (la portata del fendente
meno 40, `STEP_SHORT`); se dietro non c'è spazio nell'arena compare davanti. Nessuna clip nuova: usa la
`guardia` mentre svanisce. L'ombra e il fumo sono disegnati (`scripts/arena_step.gd`), la dissolvenza è
`SpriteKnightView._gone`.

### Testimone in rabbia: il fulmine e il fumo nero

Sotto metà vita il Testimone non diventa rosso come gli altri mostri in rabbia: gli esce **fumo nero** dietro,
che si trascina all'indietro (`monsters.gd` "rage_look" "spettrale", `SpriteKnightView._spectral_smoke`).
E prende un secondo colpo a distanza, **il fulmine**, che alterna al passo (il primo dopo la rabbia è il
fulmine; `monsters.gd` "rage" "ranged", `FighterSim.ranged_alt` e `next_ranged`):

- Carica 0,6 s: la mano scheletrica libera crepita di scintille (evento `zap_warn`).
- Poi per 1,2 s una scarica continua dalla mano al cavaliere più vicino davanti a lui, entro 900 px
  (`ArenaSim._zap`, `zap_start` / `zap_end`). Colpito, resta fermo e trema (tenuto in HIT) e perde 6 di
  vita al secondo (`ZAP_DPS`, 7 in tutto).
- In guardia girato verso di lui: perde 18 di fiato al secondo invece della vita (`ZAP_GUARD`,
  `zap_guard`); finito il fiato la guardia cade e la scarica passa.
- Schivando quando parte, lo evita del tutto.

Nessuna clip nuova: usa la `guardia`, dove tiene la mano tesa. Dove sia la mano in ogni fotogramma
(guardia, camminata, difesa, colpito) lo scrive `tools/mano_mostro.py` in `anim.json` ("hand"). La scarica
e le scintille sono disegnate (`scripts/arena_zap.gd`).

## Perché funziona contro lo schema

| Schema di oggi | Cosa succede adesso |
|---|---|
| Stoccata e via, indietro | dopo il colpo e fuga il mostro ti riprende subito |
| Restare lontani ad aspettare | dopo 1,5 s fuori portata arriva il colpo a distanza |
| Scappare | le radici e gli spettri ti fermano, lo sguardo ti fa statua, il fango ti fa cadere; il Testimone ti raggiunge |
| Parare tutto | la guardia non ferma nessuno dei cinque |

E la parata perfetta a schema (già fatta) punisce chi ripete la stessa apertura da vicino: da lontano e
da vicino, uno schema fisso ora non basta più.

## Cosa serve per farlo

### Codice (una volta per tutti)

Fanno una di due cose al cavaliere: **lo tengono fermo** (radici) o **lo spostano** verso il
mostro (spettri; il Testimone invece si sposta lui); il fango del melmoide lo fa cadere. Il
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
| Melmoide | lancia la zolla | la zolla in volo, la pozza, il cavaliere che scivola | **fatto**: il gesto è una clip Kling (`distanza`, 18 crediti); la zolla è uno spruzzo di grumi del suo fango, la pozza è disegnata (`scripts/arena_mud.gd`); la caduta è la clip `sbalzato` del cavaliere |
| Cavaliere caduto | spada piantata, richiamo | spettri che escono dalla spada e gli girano attorno; lui si dimena | gli spettri sono la clip `spettro/volo` (`scripts/arena_spirits.gd`, 18 crediti, vedi `docs/prompt/mostri/spettro/clip.prompt.md`), lui si dimena con i suoi colpi, in una clip Kling insieme agli spettri, una per arma (`spettri`: `art_src/knight/robusto/spettri.mp4` e `art_src/armi/<arma>/spettri.mp4`, 18 crediti l'una; gira nel tratto `flail_from`-`flail_to`, due giri esatti nei 3,5 s in cui lo tengono: lì il gioco non disegna i suoi spettri intorno a lui, solo il volo dalla spada e quello via quando lo lasciano); il gesto è una clip Kling (`distanza`, 18 crediti: `art_src/mostri/cavaliere_caduto/distanza.mp4`, 0-2,75 s, colpo al fotogramma 26) |
| Guardiano | le rune si accendono fino agli occhi, fissa | raggio dagli occhi, il cavaliere diventa pietra dai piedi in su | il raggio è disegnato (`scripts/arena_gaze.gd`), la pietra è nello shader del cavaliere (`knight_tint.gdshader`, `stone`) sul suo ultimo fotogramma, fermo; schegge di pietra quando si rompe o si sbriciola; il gesto è una clip Kling (`distanza`, 18 crediti: `art_src/mostri/guardiano/distanza.mp4`, a 24 al secondo, tolto il tratto 36-51 dello sguardo fisso, raggio al fotogramma 29; la polvere ai piedi lasciata) |
| Testimone | si dissolve e ricompare | ombra dietro il cavaliere | **fatto**, zero crediti: svanisce nel fumo (`SpriteKnightView._gone`), l'ombra e il fumo sono disegnati (`scripts/arena_step.gd`), nessuna clip nuova |

Le clip si fanno come le altre (Kling, poi `tools/video_to_sprites.py`); come sempre, prima si scelgono
insieme i fotogrammi di partenza e di arrivo.

### Ordine proposto

1. **Il motore comune più il cornuto**: le radici sono il caso più semplice (il cavaliere sta fermo) e
   non costano crediti; si prova subito se tolgono davvero la fuga.
2. Melmoide (la zolla di fango).
3. Cavaliere caduto (gli spettri che gli girano attorno).
4. Testimone (il più delicato: deve essere difficile ma giusto).
5. La grafica vera, mostro per mostro.

## Domande aperte

- I nomi dei colpi e gli avvisi a schermo li scrivi tu.
- Anche i mostri di livello 2 veloci (lupo mannaro, spettro) devono avere qualcosa, o la fuga contro di
  loro va già bene così?
- Il drago resta com'è: è fermo, il suo fuoco è già il suo attacco a distanza.

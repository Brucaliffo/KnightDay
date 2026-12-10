# Trailer "come si gioca": scaletta

Un trailer di gameplay che spiega il gioco un passo alla volta. Nasce dalle critiche al trailer Vigilans su Reddit
(dicembre 2026): testi riconosciuti come scritti dall'IA, "sembra una demo tecnica", arena vuota, animazioni che si
spezzano, niente da provare.

Durata prevista: 75–90 s, 1920x1080, 60 fps.

## Come lavoriamo sui testi

1. **Scrive Danilo.** Ogni casella "Testo" è vuota. La riempi con parole tue, anche in italiano, come lo
   spiegheresti a un amico che non ha mai visto il gioco. Va bene se è semplice.
2. **Claude traduce e corregge.** Traduzione quasi alla lettera e solo correzioni di grammatica. Dove l'inglese
   suona strano lo segnala, senza riscrivere al posto tuo.
3. **Rivediamo insieme**, cartello per cartello.
4. **Una persona madrelingua li legge** prima di pubblicare.

Regole per i testi:
- Al massimo due frasi per cartello, e si deve fare in tempo a leggerle due volte (circa 3–4 s).
- Niente lineette lunghe "—", niente liste di tre parole a effetto ("Fight. Loot. Win."), niente "not just X, it's Y".
- Niente parole da pubblicità: embark, unleash, forge your destiny, epic, immersive, journey.
- Fatti concreti e numeri veri: quante regioni, quante tane, quanti giocatori.
- Ogni cartello dice una cosa sola, e la ripresa sotto la deve far vedere.

## Due tipi di schermata

- **Cartello diviso (C)**: a sinistra il testo, a destra la ripresa che gira in un riquadro.
- **Etichetta (E)**: la ripresa a tutto schermo, con una freccia o un riquadro sottile che indica una cosa e una
  parola o due accanto. Serve per mostrare l'interfaccia e le mosse.

Fra un cartello e l'altro restano pezzi di gioco a tutto schermo senza scritte, per far respirare il ritmo.

## Scaletta

Il trailer è per la **demo su itch.io** (`scripts/demo.gd`): si gioca da soli, è aperta solo la regione delle
Rovine (partenza dal castello De' Ferrai) e le altre tre si vedono sulla mappa ma sono chiuse. Con il Sigillo delle
Rovine in tasca, nell'angolo vicino all'Osservatorio aspetta Ser Tancredi: battuto lui, la demo finisce. Ci sono il
prologo e i salvataggi.

Quindi si mostra solo quello che si trova nella demo: le Rovine, i loro mostri (scheletro, spettro, cavaliere
caduto), i loro villaggi (Pietrarsa, Colonne Mozze) e la tempesta di sabbia. Il resto del gioco compare solo in
un cartello, dichiarato come "nel gioco completo". Del prologo non si mostra nulla, per non rovinare il segreto.

I tempi sono indicativi (circa 1:40 in tutto): servono per chiedere a Suno una musica con le parti al posto giusto.
Il montaggio finale si fa poi sulla musica vera, spostando i tagli sui suoi colpi.

### 0. Apertura (0:00–0:06)
Combattimento subito, a tutto schermo, senza scritte: deve reggersi anche senza audio.
- Ripresa: parata e colpo pesante puliti contro un mostro delle Rovine, in un'arena ricca. Da girare
  (`--fight cavaliere_caduto`).

### 1. Lo scopo della demo (C, 0:06–0:12)
Cosa si deve fare nella demo: trovare il Sigillo delle Rovine e affrontare il cavaliere che aspetta chi lo porta.
- Ripresa: mappa delle Rovine con la luce dell'Osservatorio sullo sfondo (`riprese/osservatorio_demo.mp4`, girata
  con `--demo`).
- Testo:

### 2. La mappa (C, 0:12–0:18)
Le Rovine si girano liberamente; castello e avamposti sono al sicuro, il resto no. Le altre tre regioni si vedono
ma sono chiuse.
- Ripresa: `riprese/mappa_demo.mp4` (47 s, `--demo`): partenza dal castello De' Ferrai, tane con nomi e livelli,
  Colonne Mozze e Pietrarsa, il confine innevato con "The other lands open in the full game". La luce
  dell'Osservatorio è in `riprese/osservatorio_demo.mp4` (10 s: il raggio da lontano, poi la torre da vicino).
- Testo:

### 3. Le tane e le ondate (C + E, 0:18–0:30)
Dieci tane nelle Rovine, ognuna con il suo bottino; il Sigillo è in una sola e nessuno sa quale. I mostri arrivano
a ondate dai lati dell'arena, e il livello della tana dice come (`WorldSim.SWARM`):
- livello 1: tanti mostri deboli (6–10), fino a tre in piedi insieme;
- livello 2: meno mostri (3–7) ma più forti, due alla volta;
- livello 3: un mostro solo, molto più forte (da 1 a 3, uno alla volta).

Tre tagli, uno per livello, con un'etichetta che dice il livello. Poi il bottino con il Sigillo.
- Riprese: `riprese/tana_liv1_difficile.mp4` (tre scheletri insieme), `riprese/tana_liv2_vittoria.mp4` (spettri,
  giocata in Difficile), `riprese/tana_liv3_vittoria.mp4` (cavaliere caduto da solo, giocata in Facile).
- Bottino con il Sigillo: `riprese/bottino_sigillo.mp4` (scheletro battuto, il Sigillo delle Rovine preso dal bottino).
- Testo:
- Etichetta livello 1:
- Etichetta livello 2:
- Etichetta livello 3:

### 4. Il combattimento (E, 0:30–0:42)
Le mosse, una per taglio. Ogni etichetta indica la mossa sullo schermo.
- Riprese: `riprese/combattimento_mosse.mp4` (38 s, mazza e scudo contro uno scheletro, arena con gli obelischi e il
  cielo in tempesta), e da questa una clip per mossa: `mossa_parata.mp4` (3,5 s, "Parried!"), `mossa_schivata.mp4`
  (3,5 s, "Dodge!"), `mossa_spallata.mp4` (4,5 s, "Guard broken!" e "Off balance!"), `mossa_colpo_pesante.mp4`
  (5,5 s, il colpo caricato che lo abbatte). La vecchia `mosse_1.mp4` (contro il troll) non serve più.
- Etichetta parata:
- Etichetta schivata:
- Etichetta spallata / guardia rotta:
- Etichetta colpo pesante:
- Cartello (C) facoltativo sulla lezione del Castellano, che insegna le mosse a inizio partita:
- Testo:

### 5. La difficoltà (C, 0:42–0:52)
Quattro livelli (Facile, Medio, Difficile, Hardcore; `scripts/difficulty.gd`). Cosa cambia:
- quanti mostri arrivano e quanti stanno in piedi insieme (in Facile una tana di livello 1 ne manda 3–5, in
  Difficile 6–10, fino a quattro insieme);
- quanto sono forti e quanto pressano;
- i mostri imparano: se apri sempre con lo stesso colpo, dopo qualche volta lo parano o lo schivano (in Facile dopo
  5, in Difficile dopo 2);
- in Hardcore hai 5 vite, poi la partita è finita.

Lo schermo diviso è il modo più chiaro: a sinistra la stessa tana in Facile, a destra in Difficile.
- Riprese: `riprese/tana_liv1_facile.mp4` e `riprese/tana_liv1_difficile.mp4` (stessa tana, Facile e Difficile).
- Il mostro che para il colpo ripetuto: `riprese/parata_caduto_1.mp4` ("Parried!" due volte, obelischi) e
  `riprese/parata_caduto_2.mp4` (scintille della parata, catacomba).
- Nel montaggio evitare i fotogrammi in cui il cavaliere appare doppio e semitrasparente (scia di movimento).
- Testo:
- Etichetta facoltativa sul mostro che "ha imparato":

### 6. I finisher (tutto schermo, un cartello, 0:52–1:00)
Lo spettro e il cavaliere caduto hanno la loro esecuzione (lo scheletro no). Finisher interi, solo quelli in cui
l'animazione non si spezza.
- Riprese: `riprese/fin_caduto_vivo_6.mp4` (scelta: giocata dal vivo, sala con il fuoco), `riprese/fin_spettro.mp4`.
- Testo:

### 7. Il villaggio (C + E, 1:00–1:08)
Armaiolo, maniscalco e cavallo, pozioni, taverna con la stanza, i dadi e le voci sul Sigillo.
- Riprese (`--demo --riprese`, quindi il cavaliere ha già tutto: in bottega si legge "you're wearing it"):
  `riprese/villaggio_piazza_castello.mp4` (8 s), `villaggio_armaiolo.mp4` (15 s), `villaggio_maniscalco.mp4` (7 s,
  cavallo e ferri da ghiaccio), `villaggio_pozioni.mp4` (18 s, compra forza, cura, vigore), `villaggio_taverna.mp4`
  (12 s, voce sul Sigillo e stanza), `villaggio_dadi.mp4` (46 s, regole e partita vinta), `villaggio_piazza_pietrarsa.mp4`
  (9 s). La vecchia `villaggio.mp4` non serve più.
  Acquisti veri (partita nuova con `--oro 1500`): `villaggio_armaiolo_acquisto.mp4` (12 s, compra cotta di maglia,
  mazza e scudo di ferro) e `villaggio_maniscalco_acquisto.mp4` (7,5 s, compra cavallo e ferri). Meglio di quelle sopra.
- Testo:
- Etichette facoltative (una per bottega):

### 8. Lo zaino (E, 1:08–1:13)
La griglia in cui ogni oggetto ha la sua forma, il diario degli indizi.
- Ripresa: `riprese/zaino_indossa.mp4` (10 s: indossa mazza e scudo appena comprati, vende sul banco scudo di legno e spada) o `riprese/zaino_armaiolo.mp4` (9 s).
- Diario: `riprese/diario.mp4` (12 s: zaino, poi il diario con le voci di ogni regione).
- Il percorso del Sigillo, in ordine, tutto da una sola partita (`--demo --riprese`):
  `taverna_voce_sigillo.mp4` (4 s, l'oste vende la voce: "You've marked it on the map"), `diario.mp4`,
  `mappa_tana_segnata.mp4` (16 s, a cavallo fino alla tana segnata), `tana_spettri_sigillo.mp4` (29,5 s, tre spettri,
  vittoria, Sigillo nel bottino), `sigillo_trovato.mp4` (10 s, "Lair raided", il Sigillo nello zaino). Il diario è da girare.
- Testo:

### 9. La tempesta di sabbia (C, facoltativo, 1:13–1:18)
Ogni tanto sulle Rovine arriva la tempesta: si va più lenti e si è più deboli.
- Riprese (`CLIMA=rovine --demo --riprese`): `riprese/tempesta_arrivo.mp4` (15 s, il cielo cambia, "Sandstorm on
  the Ruins" con i malus, a cavallo nella sabbia), `tempesta_tana.mp4` (28 s, spettri in arena con la sabbia che
  soffia), `tempesta_mappa.mp4` (12 s, la mappa nella tempesta).
- Testo:

### 10. Ser Tancredi (C, 1:18–1:25)
Il cavaliere che aspetta nell'angolo. Si mostra solo l'avvicinamento e l'inizio del duello, non come finisce.
- Riprese (`--demo --riprese --arma spadone --sigillo --fight "spettro*1" --una`):
  `riprese/tancredi_avvicinamento.mp4` (8 s, a cavallo fino a lui sotto la luce dell'Osservatorio, "Attack"),
  `tancredi_avvicinamento_2.mp4` (8 s, un secondo arrivo), `tancredi_sconfitta.mp4` (35 s, duello perso con il
  finisher e "Defeated"), `tancredi_vittoria.mp4` (32 s, duello vinto), `tancredi_fine_demo.mp4` (16 s, il suo
  bottino e "End of the demo"). Per il trailer bastano l'avvicinamento e i primi colpi del duello.
- Testo:

### 11. Nel gioco completo (C, 1:25–1:31)
Una sola schermata su quello che non è nella demo: le altre tre regioni, i quattro Sigilli e l'Osservatorio, fino a
quattro giocatori online e i duelli fra cavalieri.
- Ripresa: la mappa intera con le quattro regioni, o `riprese/duello.mp4`.
- Testo:

### 12. Chiusura (C, 1:31–1:40)
Logo e dove scaricare la demo: **erbrucaliffo.itch.io/knightday**, scritto per intero e ben leggibile, perché su
YouTube e Reddit il video spesso gira senza il link sotto. Gratis, per Windows, macOS e Linux, con i salvataggi che
passano al gioco completo. La pagina Steam non c'è ancora.
- Ripresa: `art_src/menu/anima_titolo.mp4`.
- Testo sotto il logo (oltre all'indirizzo):

## Musica

Una musica nuova fatta con Suno apposta per questo trailer, con le parti al posto delle sezioni qui sopra. La
scheda da copiare in Suno è in `docs/musiche_suno.md`, "Trailer della demo". Va dichiarata come fatta con l'IA,
come il resto.

## Riprese

- Tutte girate con `--demo` (o il gioco come lo scarica chi va su itch), così si vede esattamente quello che trova
  il giocatore.
- Riguardare ogni ripresa prima di usarla: niente salti fra una clip e l'altra, niente armi che cambiano forma,
  niente scie di movimento evidenti.
- Le arene nella versione più ricca (sfondi a strati, se il lavoro è finito).
- Interfaccia visibile: fa parte di quello che spieghiamo.

## Da decidere

- **La dichiarazione sull'IA**: va nella descrizione di YouTube e nel post, scritta da Danilo, non nel trailer.

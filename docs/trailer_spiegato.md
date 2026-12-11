# Trailer "come si gioca": scaletta

Un trailer di gameplay che spiega il gioco un passo alla volta. Nasce dalle critiche al trailer Vigilans su Reddit
(dicembre 2026): testi riconosciuti come scritti dall'IA, "sembra una demo tecnica", arena vuota, animazioni che si
spezzano, niente da provare.

Durata: 2:38, sulla musica intera (`Demo Trailer (1).wav`), 1920x1080, 60 fps.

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

I tempi nei titoli delle sezioni sono quelli vecchi: valgono quelli della tabella "Montaggio sulla musica", dopo l'ultima sezione.
Il montaggio finale si fa poi sulla musica vera, spostando i tagli sui suoi colpi.

### 0. Apertura (0:00–0:06)
Combattimento subito, a tutto schermo, senza scritte: deve reggersi anche senza audio.
- Ripresa: parata e colpo pesante puliti contro un mostro delle Rovine, in un'arena ricca. Da girare
  (`--fight cavaliere_caduto`).

### 1. Lo scopo della demo (C, 0:06–0:12)
Cosa si deve fare nella demo: trovare il Sigillo delle Rovine e affrontare il cavaliere che aspetta chi lo porta.
- Ripresa: mappa delle Rovine con la luce dell'Osservatorio sullo sfondo (`riprese/osservatorio_demo.mp4`, girata
  con `--demo`).
- Testo (Danilo): Al centro delle quattro terre brucia la luce dell'Osservatorio, e sul suo altare ci sono quattro
  incavi vuoti. Uno dei Sigilli è sepolto da qualche parte tra le Rovine, la tua terra. Ma ricorda... non sei l'unico
  a caccia.
- English: At the centre of the four lands burns the light of the Observatory, and its altar holds four empty
  sockets. One of the Seals lies buried somewhere in the Ruins, your homeland. But remember... you are not the only
  one hunting.
- Note: tre frasi (circa 6–7 s a schermo); "burns the light" con l'inversione è voluto, da far confermare al
  madrelingua.

### 2. La mappa (C, 0:12–0:18)
Le Rovine si girano liberamente; castello e avamposti sono al sicuro, il resto no. Le altre tre regioni si vedono
ma sono chiuse.
- Ripresa: `riprese/mappa_demo.mp4` (47 s, `--demo`): partenza dal castello De' Ferrai, tane con nomi e livelli,
  Colonne Mozze e Pietrarsa, il confine innevato con "The other lands open in the full game". La luce
  dell'Osservatorio è in `riprese/osservatorio_demo.mp4` (10 s: il raggio da lontano, poi la torre da vicino).
- Testo (Danilo): Le Rovine hanno seppellito molti coraggiosi cavalieri, nessuno si può considerare al sicuro fuori
  dalle mura dei castelli. In lontananza vedi terre precluse, un giorno le esplorerai.
- English: The Ruins have claimed many brave knights, and no one is safe beyond the castle walls. In the distance
  lie lands still closed to you. One day you will explore them.
- Note: "have claimed", "beyond", "lie lands" dalla revisione di Gemini, scelti da Danilo.

### 3. Le tane e le ondate (C + E, 0:18–0:30)
Sedici tane nelle Rovine (`LAIRS_PER_ZONE`), ognuna con il suo bottino; il Sigillo è in una sola e nessuno sa quale. I mostri arrivano
a ondate dai lati dell'arena, e il livello della tana dice come (`WorldSim.SWARM`):
- livello 1: tanti mostri deboli (6–10), fino a tre in piedi insieme;
- livello 2: meno mostri (3–7) ma più forti, due alla volta;
- livello 3: un mostro solo, molto più forte (da 1 a 3, uno alla volta).

Tre tagli, uno per livello, con un'etichetta che dice il livello. Poi il bottino con il Sigillo.
- Riprese: `riprese/tana_liv1_difficile.mp4` (tre scheletri insieme), `riprese/tana_liv2_vittoria.mp4` (spettri,
  giocata in Difficile), `riprese/tana_liv3_vittoria.mp4` (cavaliere caduto da solo, giocata in Facile).
- Bottino con il Sigillo: `riprese/bottino_sigillo.mp4` (scheletro battuto, il Sigillo delle Rovine preso dal bottino).
- Testo (Danilo): I morti non riposano tra le Rovine, attendono coloro che osano addentrarsi nei loro tumuli, solo
  uno custodisce il Sigillo che cerchi.
- English: The dead do not rest in the Ruins. They wait for those who dare to enter their barrows, and only one
  barrow holds the Seal you seek.
- Note: "solo uno" letto come uno dei tumuli; se è uno dei morti: "only one of them guards the Seal".
- Etichetta livello 1 (Danilo): Arrivano in branco, non lasciarti soverchiare.
  English: They come in packs. Don't let them overwhelm you.
- Etichetta livello 2 (Danilo): Uno dopo l'altro, senza tregua.
  English: One after another, no time to breathe.
- Etichetta livello 3 (Danilo): Uno solo. Ne sarai grato.
  English: Only one. You'll be grateful for that.
- Note: sopra ogni etichetta, piccolo, "Lair level 1/2/3". Alternative: "relentless" (liv. 2), "Only one. Be thankful." (liv. 3).

### 4. Il combattimento (E, 0:30–0:42)
Le mosse, una per taglio. Ogni etichetta indica la mossa sullo schermo.
- Riprese: `riprese/combattimento_mosse.mp4` (38 s, mazza e scudo contro uno scheletro, arena con gli obelischi e il
  cielo in tempesta), e da questa una clip per mossa: `mossa_parata.mp4` (3,5 s, "Parried!"), `mossa_schivata.mp4`
  (3,5 s, "Dodge!"), `mossa_spallata.mp4` (4,5 s, "Guard broken!" e "Off balance!"), `mossa_colpo_pesante.mp4`
  (5,5 s, il colpo caricato che lo abbatte). La vecchia `mosse_1.mp4` (contro il troll) non serve più.
- Etichetta parata (Danilo): Una parata al momento giusto può salvarti la vita e sbilanciare l'avversario.
  English: A parry at the right moment can save your life and leave your enemy off balance.
- Etichetta schivata (Danilo): Non tutto si può parare, a volte la fuga è la scelta migliore.
  English: Not every blow can be parried. Sometimes getting out of the way is the better choice.
- Etichetta spallata (Danilo): Se il nemico si nasconde, usa la tua forza per rompere la sua guardia.
  English: If your enemy hides behind his shield, use your strength to break his guard.
- Etichetta colpo pesante (Danilo): Carica la tua potenza e poi scagliati sull'avversario.
  English: Gather your strength, then throw yourself at your enemy.
- Note: frasi di circa 3 s ciascuna, allungare le clip di parata e schivata (3,5 s).
- Cartello sul Castellano: no (deciso da Danilo).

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
- Testo (Danilo): I morti ricordano. Colpiscili sempre allo stesso modo, e impareranno a pararti; più alta è la
  difficoltà, prima succederà e più numerosi arriveranno.
- English: The dead remember. Use the same attack too often, and they will learn to parry it. The higher the
  difficulty, the sooner it happens and the more of them come.
- Note: alternativa per chiudere "the more of them come for you".
- Etichetta facoltativa sul mostro che "ha imparato":

### 6. I finisher (tutto schermo, un cartello, 0:52–1:00)
Lo spettro e il cavaliere caduto hanno la loro esecuzione (lo scheletro no). Finisher interi, solo quelli in cui
l'animazione non si spezza.
- Riprese: `riprese/fin_caduto_vivo_6.mp4` (scelta: giocata dal vivo, sala con il fuoco), `riprese/fin_spettro.mp4`.
- Testo (Danilo): Perdere ha un prezzo, e lo vedrai da vicino.
- English: Losing has a price, and you will see it up close.
- Note: alternativa "Defeat has a price..." (richiama la scritta DEFEAT del gioco). Il cartello va prima del
  finisher o in sovrimpressione quando il cavaliere cade in ginocchio.

### 7. Il villaggio (C + E, 1:00–1:08)
Armaiolo, maniscalco e cavallo, pozioni, taverna con la stanza, i dadi e le voci sul Sigillo.
- Riprese (`--demo --riprese`, quindi il cavaliere ha già tutto: in bottega si legge "you're wearing it"):
  `riprese/villaggio_piazza_castello.mp4` (8 s), `villaggio_armaiolo.mp4` (15 s), `villaggio_maniscalco.mp4` (7 s,
  cavallo e ferri da ghiaccio), `villaggio_pozioni.mp4` (18 s, compra forza, cura, vigore), `villaggio_taverna.mp4`
  (12 s, voce sul Sigillo e stanza), `villaggio_dadi.mp4` (46 s, regole e partita vinta), `villaggio_piazza_pietrarsa.mp4`
  (9 s). La vecchia `villaggio.mp4` non serve più.
  Acquisti veri (partita nuova con `--oro 1500`): `villaggio_armaiolo_acquisto.mp4` (12 s, compra cotta di maglia,
  mazza e scudo di ferro) e `villaggio_maniscalco_acquisto.mp4` (7,5 s, compra cavallo e ferri). Meglio di quelle sopra.
- Testo (Danilo): I castelli ti concederanno ristoro ed equipaggiamento. Potrai anche cercare informazioni e perchè
  no... farti portare via qualche moneta dall'oste giocando a dadi.
- English: Castles offer rest and fresh gear. You can also gather rumours, and maybe lose a few coins to the
  innkeeper at dice.
- Note: versione da GPT e Gemini, scelta da Danilo ("why not..." era un calco dall'italiano).
- Etichette facoltative (una per bottega):

### 8. Lo zaino (E, 1:08–1:13)
La griglia in cui ogni oggetto ha la sua forma, il diario degli indizi.
- Ripresa: `riprese/zaino_indossa.mp4` (10 s: indossa mazza e scudo appena comprati, vende sul banco scudo di legno e spada) o `riprese/zaino_armaiolo.mp4` (9 s).
- Diario: `riprese/diario.mp4` (12 s: zaino, poi il diario con le voci di ogni regione).
- Il percorso del Sigillo, in ordine, tutto da una sola partita (`--demo --riprese`):
  `taverna_voce_sigillo.mp4` (4 s, l'oste vende la voce: "You've marked it on the map"), `diario.mp4`,
  `mappa_tana_segnata.mp4` (16 s, a cavallo fino alla tana segnata), `tana_spettri_sigillo.mp4` (29,5 s, tre spettri,
  vittoria, Sigillo nel bottino), `sigillo_trovato.mp4` (10 s, "Lair raided", il Sigillo nello zaino). Il diario è da girare.
- Testo (Danilo): Lo zaino ha spazio per poco, e una spada lunga ne occupa più di quanto pensi. Ciò che non serve
  può essere venduto. Non fare il loot goblin.
- English: Pack space is tight, and a longsword takes up more room than you'd think. Sell what you don't need.
  Don't be a loot goblin.
- Note: "loot goblin" è gergo dei giocatori inglesi, tono scherzoso; il diario resta senza testo.

### 9. La tempesta di sabbia (C, facoltativo, 1:13–1:18)
Ogni tanto sulle Rovine arriva la tempesta (`WorldSim.WEATHERS`): ci si muove il 15% più lenti e i colpi partono il
20% più lenti; la forza non cambia. Dura 2,5–3,5 minuti e torna dopo 4–8.
- Riprese (`CLIMA=rovine --demo --riprese`): `riprese/tempesta_arrivo.mp4` (15 s, il cielo cambia, "Sandstorm on
  the Ruins" con i malus, a cavallo nella sabbia), `tempesta_tana.mp4` (28 s, spettri in arena con la sabbia che
  soffia), `tempesta_mappa.mp4` (12 s, la mappa nella tempesta).
- Testo (Danilo): Le Rovine sono flagellate da tempeste di sabbia. Sfida i morti in queste condizioni a tuo rischio
  e pericolo.
- English: The Ruins are lashed by sandstorms. Challenge the dead in the storm at your own peril.

### 10. Il cavaliere che aspetta (C, 1:18–1:25)
Il cavaliere che aspetta nell'angolo. Si mostra solo l'avvicinamento e l'inizio del duello, non come finisce.
- Riprese (`--demo --riprese --arma spadone --sigillo --fight "spettro*1" --una`):
  `riprese/tancredi_avvicinamento.mp4` (8 s, a cavallo fino a lui sotto la luce dell'Osservatorio, "Attack"),
  `tancredi_avvicinamento_2.mp4` (8 s, un secondo arrivo), `tancredi_sconfitta.mp4` (35 s, duello perso con il
  finisher e "Defeated"), `tancredi_vittoria.mp4` (32 s, duello vinto), `tancredi_fine_demo.mp4` (16 s, il suo
  bottino e "End of the demo"). Per il trailer bastano l'avvicinamento e i primi colpi del duello.
- Testo (Danilo): Spesso il nemico più pericoloso indossa un'armatura come la tua.
- English: The most dangerous enemy often wears armour just like yours.
- Note: non nominare Ser Tancredi (deciso da Danilo).

### 11. Nel gioco completo (C, 1:25–1:31)
Una sola schermata su quello che non è nella demo: le altre tre regioni, i quattro Sigilli e l'Osservatorio, fino a
quattro giocatori online e i duelli fra cavalieri.
- Ripresa: la mappa intera con le quattro regioni, o `riprese/duello.mp4`.
- Testo (Danilo): Nel gioco completo puoi cavalcare con tre amici, esplorando la Palude dei Malaspina, la Foresta dei
  Valdieri e i Monti dei Roccabruna. Potrete combattere fianco a fianco, sfidarvi o... tradirvi.
- English: In the full game, ride with up to three friends across the Malaspina Swamp, the Valdieri Forest and the
  Roccabruna Mountains. Fight side by side, duel one another... or stab each other in the back.
- Note: circa 7 s a schermo, valutare due schermate. "Malaspina Swamp" (Gemini) e "stab each other in the back" (GPT).

### 12. Chiusura (C, 1:31–1:40)
Logo e dove scaricare la demo: **erbrucaliffo.itch.io/knightday**, scritto per intero e ben leggibile, perché su
YouTube e Reddit il video spesso gira senza il link sotto. Gratis, per Windows, macOS e Linux. Non si dice che i
salvataggi passano al gioco completo (non è sicuro, e il gioco si rigioca da capo). La pagina Steam non c'è ancora.
- Ripresa: lo sfondo dipinto del menu (`assets/ui/menu/sfondo.png` con `anima.ogv` dentro la maschera), come lo mostra il gioco; non la vecchia `art_src/menu/anima_titolo.mp4`.
- Testo (Danilo): Il primo Sigillo ti aspetta nelle Rovine. La demo è gratuita.
- English: The first Seal awaits you in the Ruins. Play the demo for free.
- Sotto: erbrucaliffo.itch.io/knightday, e in piccolo "Windows · macOS · Linux".

## Struttura a blocchi (dicembre 2026)

Dopo il parere del fratello di Danilo (giocatore esperto: serve un aggancio, che tipo di gioco è, il mondo, come si
cresce, chi sono gli altri cavalieri) il trailer è diviso in un aggancio e quattro blocchi. Ogni blocco si apre con
una scritta d'oro in Cinzel: su nero, o grande sopra il gioco. Le frasi sono di Danilo; l'inglese è tradotto e
corretto. Le sezioni numerate sopra restano come storia; valgono questi testi e la tabella del montaggio qui sotto.
Nel montaggio la didascalia sta sempre in basso, sopra il gioco nitido.

| Blocco | Scritta (Danilo) | English |
|---|---|---|
| Aggancio | Morirai. / Morirai ancora. / Ma prima o poi imparerai a sopravvivere. | You will die. / You will die again. / But sooner or later, you will learn to survive. |
| Che gioco è (su nero) | Un action RPG anni '90 con dinamiche moderne. | A '90s-style action RPG, with modern mechanics. |
| **THE RUINS** (grande, sulla cavalcata) | | |
| | Quattro Sigilli. Uno è sepolto nelle Rovine. | Four Seals. One lies buried in the Ruins. |
| | Paga l'oste, ti saprà dare informazioni sui Sigilli. | Pay the innkeeper, and he will tell you about the Seals. |
| | Solo una tana custodisce il Sigillo. | Only one lair holds the Seal. |
| | Nella tempesta, combatti a tuo rischio. | In the storm, fight at your own peril. |
| Combattimento (su nero) | Leggi il nemico. Para, schiva, colpisci. | Read your enemy. / Parry, dodge, strike. |
| | (mosse: solo il nome) | PARRY · DODGE · SHOULDER BASH · HEAVY ATTACK |
| | (livelli delle tane) | They come in packs. Don't let them overwhelm you. / One after another, no time to breathe. / Only one. You'll be grateful for that. |
| | I morti imparano i tuoi colpi. | The dead learn your moves. |
| | (schermo diviso) | EASY / HARD |
| **GROW STRONGER** (su nero) | | |
| | Combatti per il bottino, diventa più forte. | Fight for the loot. Grow stronger. |
| | Riposa, equipaggiati e gioca a dadi. | Rest, gear up and play dice. |
| | (botteghe: solo il nome) | ARMOURER · FARRIER · POTION SELLER · INNKEEPER'S DICE |
| | Vendi quello che non serve. | Sell what you don't need. |
| **PvPvE** (su nero) | | |
| | Spesso il nemico più pericoloso indossa un'armatura come la tua. | The most dangerous enemy often wears armour just like yours. |
| | Nella demo il rivale è un bot. Nel gioco completo potrai giocare con o contro i tuoi amici. | In the demo, your rival is a bot. / In the full game, you can play with or against your friends. |
| | Quattro terre. Fino a quattro giocatori. | Four lands. Up to four players. |
| | Alleati... finché conviene. | Allies... for as long as it suits you. |
| Chiusura | Il primo Sigillo ti aspetta nelle Rovine. La demo è gratuita. | The first Seal awaits you in the Ruins. Play the demo for free. |

Tolti: "Losing has a price..." e l'esecuzione del Caduto (c'è già nell'aggancio), lo Spettro che strappa l'anima
(idem), "Don't be a loot goblin" (non si capiva), "In the demo, you play in the Ruins" (lo dice già il titolo).
Moonstone (1991), da cui nasce il gioco, non si nomina nel trailer: va sulla pagina itch e nel post.

## Montaggio sulla musica (2:38)

Musica: `Demo Trailer (1).wav` da Suno, 2:38, usata intera (scelta di Danilo). Il montaggio lo fa `python3 tools/trailer_demo.py`
(esce in `riprese/montaggio/trailer_demo.mp4`; `--da X --a Y` per montare solo un pezzo): i tempi e i punti d'inizio delle
riprese sono nella lista `SEQ` dello script, i tempi con "~" si spostano da soli sul colpo più vicino.

| Tempo | Musica | Blocco |
|---|---|---|
| 0:00–0:11 | colpi a 0:01 e 0:07 | Aggancio: tre frasi su nero, fra l'una e l'altra l'esecuzione del Caduto, lo Spettro, la vittoria sul Caduto |
| 0:11–0:14 | rada | Che gioco è, su nero |
| 0:14–0:44 | rada, sale a 0:21 | THE RUINS: cavalcata col titolo, l'Osservatorio, oste → diario → tana segnata (una frase sola sulle tre), la tana, il Sigillo nel bottino, la tempesta |
| 0:44–1:25 | piena da 0:47 | Combattimento: frase su nero, le quattro mosse (la prima sull'attacco della parte piena), i tre livelli delle tane, i morti che imparano, EASY/HARD |
| 1:25–1:57 | Break 1:26–1:32, poi riparte | GROW STRONGER: titolo su nero nella pausa, bottino di una tana e zaino, la piazza, armaiolo, maniscalco, pozioni, dadi ("You win 50"), vendita al banco |
| 1:57–2:12 | sale | PvPvE: titolo su nero, Ser Tancredi si avvicina, il duello |
| 2:12–2:27 | calo 2:12–2:17, poi la parte più forte 2:18–2:26 | due cartelli nel calo, poi la Melmoide e una raffica di dieci arene delle altre terre, una per battito (`riprese/arene_auto/`) |
| 2:26–2:32 | si spegne, silenzio 2:31,6–2:32,4 | l'esecuzione con la mazza (duello nella foresta), poi nero |
| 2:32–2:38 | colpo finale a 2:32,4, risuona | Chiusura sullo sfondo dipinto del menu: logo e indirizzo sul colpo |

Da rigirare con la camera lontana (ora vicina): le quattro mosse, `tana_liv2_vittoria`, `tana_liv3_vittoria`,
`parata_caduto_1`, `fin_caduto_vivo_6`, `fin_spettro_nuovo`, `tancredi_vittoria`, `terre_duello_foresta`,
`tana_liv1_facile`/`tana_liv1_difficile` (EASY/HARD e livello 1).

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

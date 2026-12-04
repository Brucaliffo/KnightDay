# Piano: completare la lore con circa 8000 crediti Kling

Confronto fra `docs/KnightDay_Lore.md` e il gioco al 24 novembre 2026.

## Già nel gioco (nessun credito)

Le quattro regioni con villaggi, castelli e i dodici mostri (tutti con le loro clip e i finish), dieci tane per
regione con un Sigillo nascosto, scontri a due mostri, mercanti (Armaiolo, Maniscalco, Pozionista, Oste), stanza in
taverna come punto di rinascita, cavallo e ferri da ghiaccio, il 25% dell'oro trattenuto dai mostri, tane che si
riaprono dopo cinque minuti, rivali guidati dal computer. Alla vittoria oggi compare solo una scritta: portati
i quattro Sigilli all'Osservatorio, il gioco dice "hai vinto" e finisce. Mancano lo scontro finale e il finale.

## Manca: lo scontro finale (livello 4)

Chi arriva all'Osservatorio con i quattro Sigilli non vince subito: prima deve battere il **guardiano della
porta**, come se fosse una tana di livello 4. Solo dopo entra nella sala e si apre il finale. (Il Vegliante non
compare mai in forma fisica, sezione 2 della lore: chi combatte è un guardiano posto da lui all'ingresso, non lui.)

Da decidere:
- **Chi è: una creatura nuova** (deciso). Un set di clip intero come gli altri mostri: immagine di partenza,
  guardia, camminata, attacchi normale e forte, difesa, colpito, morte e il suo finish sul cavaliere, più i suoni.
  Circa 400 crediti Kling. **Il Testimone** (deciso il 28 novembre 2026): alto e scarno, tunica blu notte con
  costellazioni d'oro, cappuccio buio con due occhi rossi, bastone con una sfera armillare dagli anelli a lama;
  un servitore del Vegliante, non lui. Immagine e prompt delle clip in `art_src/mostri/guardiano_finale/`.
  Provata anche una Sfinge della Soglia (più bella, ma troppo grossa da gestire nell'arena).
- **Quanto è forte.** Più di un boss di livello 3: punti intorno a 24 invece di 18, più vita e danno di
  `LAIR3_HP`/`LAIR3_POWER`, una fase in più (sotto metà vita diventa più veloce o cambia attacchi). Su facile scalato
  come gli altri boss (`difficulty.gd`, `boss_hp`/`boss_power`).
- **L'arena.** La soglia dell'Osservatorio: gradini, portone, luce dorata dall'alto. Uno sfondo nuovo (OpenAI o
  Kling, circa 20 crediti) nello stile delle altre arene.
- **Musica.** C'è già `scontro_tana_profonda` ("Il Custode guarda"); in alternativa una traccia Suno apposta.
- **Se perde** (deciso): torna alla taverna come dopo ogni sconfitta e tiene i Sigilli. Gli altri cavalieri
  possono attaccarlo per toglierglieli: i Sigilli sono solo quattro, uno per regione, e non se ne trovano altri.
  Già oggi in duello chi vince saccheggia lo zaino dello sconfitto, ma con un bottino di 100 punti (150 col
  forziere) e un Sigillo che ne vale 100 se ne toglie uno per vittoria; ogni Sigillo rallenta del 7%, così chi li
  porta viene raggiunto. Se vince: entra nella sala e parte il finale.
- **In multiplayer.** Un solo cavaliere per volta: mentre combatte, l'Osservatorio è chiuso agli altri, come una
  tana occupata.

Senza tutti i Sigilli: oggi sulla mappa compare la targa "Il portone è sigillato" con quanti Sigilli hai
(`world_view.gd`). Idea per quando ci sono crediti: un breve filmato del portone dell'Osservatorio con i quattro
incavi vuoti (si accendono quelli dei Sigilli che porti), poi la scritta.

Codice (nessun credito): l'Osservatorio diventa una tana speciale in `world_sim.gd` (al posto dell'evento
`victory` diretto), la vittoria arriva dopo lo scontro; il mostro nuovo in `monsters.gd`; test in `test_world.gd`.

## Manca: il finale come teatro di sagome

Niente filmati Kling per il finale: ogni scena è un piccolo teatro in Godot. Uno sfondo dipinto, davanti più piani
di sagome scontornate (personaggi, colonne, altare, fumo) a profondità diverse; la telecamera scorre e avvicina
lentamente, i piani si muovono a velocità diverse e danno il finto 3D. Sopra: luci che cambiano colore, nebbia,
braci, polvere, musica, suoni e la voce del Custode. Le sagome si animano da sole (respiro, oscillazione, scivolare
in scena, dissolversi). Il cavaliere usa le animazioni che ha già (camminata, guardia, in ginocchio).

Costa immagini, non secondi di video: un'immagine 2K costa circa 20 crediti, 6 in 4K con Kling Image.

| # | Cosa | Immagini | Crediti stimati |
|---|---|---|---|
| 1 | **Il motore del teatro** (piani, telecamera, luci, particelle, testi, scelta del Sigillo) | nessuna: codice | 0 |
| 2 | **La sala dell'Osservatorio** a piani: fondo con cupola e pareti, colonne e torce davanti, altare con i quattro incavi, portone, raggio di luce | 6-8 | 150-300 |
| 3 | **I sette quadri di Aldobrando** e il suo "modello" da riusare come riferimento | 8-10 | 200-400 |
| 4 | **I quattro finali**: per ognuno 3-4 scene, ciascuna con sfondo e 3-5 sagome | 50-70 in tutto | 800-1500 |
| 5 | **Stemmi dei casati** | 4 | 50-100 |
| 6 | **Dadi del Giudizio del Custode** | fatte | 0 |
| — | **Riserva** per rifacimenti e qualche breve ciclo Kling dove serve (fuoco, acqua) | | 500-1000 |

Totale indicativo: 1700-3300 crediti invece di 5000-8500, e ogni piano si può rifare da solo senza rigirare
una scena intera. Lo stile resta quello dipinto di KnightDay (lo stesso del menu e delle piazze): del teatro di
sagome prendiamo la tecnica, non l'aspetto di altri giochi.

### Le tecniche da riprodurre (dal video di riferimento in `art_src/riferimenti/`, fuori da git)

- **Telecamera lenta e continua**: ogni inquadratura dura 4-12 s e non sta mai ferma; si avvicina, si allontana o
  scorre di lato, sempre con un movimento morbido.
- **Piani a velocità diverse**: un primo piano scuro (rami, colonne, una sagoma) attraversa lo schermo in pochi
  secondi ed esce dal quadro, mentre lo sfondo quasi non si muove. È il trucco principale del finto 3D.
- **Avvicinamento con i piani che si allargano**: avanzando verso due figure, quella più vicina cresce più in
  fretta, finché esce dal quadro e si sfoca; lo sfondo resta quasi fermo. Sfocatura dei piani vicini = profondità.
- **Luce viva**: lanterne, candele e fuoco tremolano e si gonfiano di bagliore; scintille che salgono; una banda di
  luce calda all'orizzonte. Il resto è quasi nero, con una vignettatura forte ai bordi.
- **Grana e carta**: una trama di carta e grana su tutto, che tiene insieme immagini diverse.
- **Passaggi**: dissolvenza in nero fra le scene, oppure una dissolvenza incrociata in un lampo di luce; linee di
  una mappa che si accendono una dopo l'altra (un disegno che si "scrive" da solo).
- **Colpo di scena col colore**: la stessa inquadratura passa di colpo a una tinta rossa, con una sagoma enorme che
  appare in controluce. Per i nostri finali: la stessa sala che vira al verde malato, all'oro, all'argento, al ferro.
- **Poche figure animate**: i personaggi sono quasi fermi; vivono di respiro, di luce e del movimento della
  telecamera, più che di animazione.

## Fuori da Kling

- **La voce del Custode** (sezione 12): Kling non tiene la stessa voce fra una clip e l'altra. Serve una voce
  sintetica con un timbro fisso (ElevenLabs o simili) o un doppiatore; per la voce costano pochi euro.
- **Codice** (lo faccio io, nessun credito): il teatro e la sequenza finale (ingresso, quadri, altare, scelta del
  Sigillo, scene del finale, frase di chiusura, logo).

## Ordine proposto

1. ~~Legame di Sangue, casati e dadi nel codice~~ fatto: Legame di Sangue (+10% passo, vita e danno nelle terre del casato), castelli col nome del casato e il motto, Giudizio del Custode con tre dadi a simboli (`tools/slice_dice.py` ritaglia le tessere in `assets/ui/dadi`). I dadi dell'oste si vedono dal primo lancio; lui sceglie cosa tenere nello stesso momento, guardando solo i suoi.
2. **Lo scontro finale col guardiano (livello 4)** all'Osservatorio: il gioco non finisce più con una scritta.
3. Il motore del teatro in Godot, provato con quello che abbiamo già (sfondo dell'Osservatorio, cavaliere, luci,
   particelle): si vede subito se il finto 3D funziona, senza spendere crediti.
4. Modello di Aldobrando e sala dell'Osservatorio a piani: fissano lo stile del finale.
5. I sette quadri e la sequenza dell'altare con la scelta del Sigillo: il finale si può già giocare.
6. I quattro finali, uno alla volta, guardando ogni volta quanto resta.

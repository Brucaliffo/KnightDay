# Il clima delle quattro terre

Stato: fatto (prima versione). Codice: `scripts/world_sim.gd` (regole, `WEATHERS`), `scripts/world.gd`
(annunci), `scripts/world_view.gd` (cielo, particelle, avvisi), `scripts/map_mist.gdshader`, `scripts/screen_weather.gdshader`,
`scripts/arena_air.gd` (l'aria dell'arena), `scripts/weather_fx.gd` (vetro e fiato in arena e in piazza). Test in `tests/test_world.gd` (`_weather`).

## L'idea

Ogni tanto una delle quattro terre si guasta. Chi è di quella terra ci è nato e non se ne accorge;
tutti gli altri ne soffrono finché ci restano. È un motivo in più per tenersi vicini a casa (o per
andare a cercare un rivale proprio quando la sua terra gli dà una mano).

| Terra | Tempo | Sulla mappa | In combattimento |
|---|---|---|---|
| Palude | **Pioggia** | passo −20% (fango) | il fiato torna il 30% più piano (armatura fradicia) |
| Rovine | **Tempesta di sabbia** | passo −15% | colpi più lenti del 20% (sabbia negli occhi) |
| Foresta | **Nebbia** | passo −15% | danni −20% (colpi alla cieca) |
| Monti | **Neve** | passo −30% (a cavallo coi ferri da ghiaccio: niente) | fiato massimo −25% (gelo) |

- Il malus vale per chi **non è della casata di quella terra** e **sta in quella terra** (sulla mappa
  conta dove sei adesso; in un combattimento, dove è cominciato: resta per tutto lo scontro, come il
  Legame di Sangue). Vale nelle tane come nei duelli.
- Chi è di quella terra non perde niente e tiene il suo Legame di Sangue.
- Il malus si somma agli altri (Sigilli, cavallo, Legame...).

## Quando

- Un tempo alla volta, su una terra estratta a caso (mai la stessa due volte di fila).
- Il primo arriva tra 3 e 6 minuti dall'inizio, poi uno ogni 4–8 minuti dalla fine del precedente.
- Dura tra 2½ e 3½ minuti.
- 20 secondi prima tutti ricevono il **presagio** ("Nuvole nere sulla Palude..."): c'è tempo per uscirne
  o per non entrarci.
- Quando comincia, **annuncio grande** in alto sullo schermo di tutti (nome del tempo, terra, cosa fa
  e se a te fa qualcosa), più la riga nei messaggi. Quando finisce, una riga nei messaggi.
- Nella demo non c'è (una terra sola, quella del giocatore).
- I tempi si salvano con la partita.

## Cosa si vede

- Sotto la minimappa: il tempo in corso e quanto manca ("Neve sui Monti · 2:10"); se ti colpisce, in
  azzurro cosa ti toglie.
- Sulla mappa, sopra quella terra: velo grigio e gocce (pioggia), sabbia che corre e cielo ocra
  (tempesta), nebbia bianca densa (nebbia), neve fitta (neve). Entra e se ne va piano.
- **Sul vetro** (`scripts/screen_weather.gdshader`), mentre guardi la terra col brutto tempo: gocce ferme e gocce
  che colano (pioggia), sabbia appiccicata in basso e sui bordi con raffiche che passano (tempesta), brina che sale
  dai bordi e dagli angoli (neve), vetro appannato con goccioline (nebbia). Entra in 4 secondi; chi è di quella
  terra lo vede più leggero (`GLASS_SPARED`). `MAP_GLASS=0` lo spegne.
- **Si sente** (`scripts/weather_sound.gd`), mentre guardi quella terra sulla mappa, in arena e in piazza:
  temporale nella Palude (pioggia forte e tuoni ogni 6–14 s, metà vicini e metà lontani; quasi sempre un lampo: un solo
  bagliore morbido, mai uno sfarfallio, almeno 8 s tra un lampo e l'altro, all'aperto sulla mappa, in arena e in piazza), vento e sabbia che sbatte
  sulle Rovine, vento di bufera sui Monti; nella nebbia della Foresta ogni 7–18 s un gufo (quattro versi, mai lo stesso due volte di fila). Da dentro (tane, botteghe) si sente
  ovattato e più basso. Quando la brina comincia a salire sul vetro, il vetro che ghiaccia (una volta).
- **In arena** (`scripts/arena_air.gd`, `scripts/weather_fx.gd`), in un combattimento nella terra col brutto tempo:
  - all'aperto: la stessa aria della mappa (pioggia, sabbia, neve) e lo stesso vetro sopra lo schermo;
  - dentro le tane: niente di quello che cade dal cielo e niente vetro (lì sotto non piove), ma
    resta quello che sta nell'aria: il fiato, il calore, la nebbiolina;
  - **Monti**: il fiato si condensa in sbuffi dalla bocca dei cavalieri, degli orchi e dei troll
    (non del guardiano, che è di pietra); più spesso quando sono senza fiato, mai da morti o a terra;
  - **Rovine**: l'aria trema per il calore, più forte vicino al suolo;
  - **Foresta**: nebbiolina bassa sul terreno, dietro e davanti ai piedi.
  - Il malus resta in ogni caso.
- **Nella piazza del castello** (`scripts/village.gd`) di quella terra: stessa aria e stesso vetro della
  mappa (senza il calore). Dentro le botteghe dei mercanti no.

## Da tarare

Tutti i numeri sono in `WEATHERS` e `WEATHER_*` in `scripts/world_sim.gd`. I bot sulla mappa non
cercano di evitare il brutto tempo, e gli scontri tra soli bot (calcolati, non giocati) lo ignorano.

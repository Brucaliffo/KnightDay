# Trailer "Vigilans": sceneggiatura

Musica: `art_src/suoni/suno/trailer/Vigilans.wav` (Suno), 1:45,2, circa **144 BPM**: una battuta 1,67 s, i colpi
forti ogni 2 battute (3,35 s). Formato: 1920x1080, 60 fps (Steam accetta fino a 4K; 1080p basta).
Chiude il logo di KnightDay e "Prossimamente su Steam".

Regole:
- **Solo gameplay.** Ogni inquadratura è il gioco com'è, ripreso giocando: la sua telecamera, le sue arene, la
  mappa, i villaggi, i finisher. Niente scene messe in posa, niente primi piani che nel gioco non esistono, niente
  clip Kling o immagini fatte apposta. Sopra il gameplay vanno solo le scritte, il logo e la musica.
- **Gioco vero nei primi 10 secondi.** Su Steam molti guardano solo l'inizio, spesso senza audio, con l'anteprima
  automatica: le scritte devono reggersi da sole e il combattimento deve vedersi subito.
- **Ogni taglio cade su un colpo della musica** (tempi qui sotto, misurati sul file). Nelle parti veloci si taglia a
  ogni battuta (1,67 s), nel finale a ogni mezza battuta (0,83 s).
- **Scritte brevi e grandi**: al massimo 6 parole, entrano col colpo (scala da 115% a 100% in 0,15 s, un lampo di
  luce dorata, braci che si alzano) e restano 1,5–2,5 s. Stesso carattere del menu, avorio su nero con bagliore oro.
- **Niente di quello che non c'è ancora** (scontro finale, sala dell'Osservatorio, finali): al massimo un accenno
  di luce dietro un portone. E **niente che riveli il segreto del prologo**: il viandante del prologo non compare.

## Formato con cartelli (30 novembre 2026)

Le scritte non stanno più sopra il gameplay: stanno su **cartelli neri fra una ripresa e l'altra**, che sbattono sul
colpo della musica (avorio con bagliore oro, da 115% a 100%, lampo dorato), poi si torna al gioco. I nomi delle
regioni e i verbi del combattimento (THE MARSH, PARRY…) sono cartelli brevi, mezza battuta; le frasi una battuta.
"The Watcher is watching." è l'unico cartello lento, nella pausa. I tempi della sceneggiatura qui sotto restano
quelli dei colpi; l'ordine esatto cartello/ripresa è la `SEQUENZA` di `tools/trailer_montaggio.py`.

```
python3 tools/trailer_montaggio.py art_src/trailer/montaggio/vigilans_storyboard.mp4 --fps 30   # prova veloce
python3 tools/trailer_montaggio.py art_src/trailer/montaggio/vigilans.mp4                       # 60 fps, finale
```

Ogni ripresa che manca esce come segnaposto grigio con la sua descrizione, e lo script stampa l'elenco di quelle da
girare. Basta girarle con `tools/riprendi.sh <nome> …` (il file finisce in `riprese/<nome>.mp4`) e rilanciare: lo
script le trova da solo e le usa dall'inizio; poi in `RIPRESA` si sceglie il secondo giusto.

| Nome (`riprese/<nome>.mp4`) | Cosa | Opzioni per `tools/riprendi.sh <nome>` |
|---|---|---|
| mappa_luce, osservatorio | Mappa vicino all'Osservatorio; ingresso nel cerchio con i Sigilli | `--sigilli 4` |
| tana, zaino, castelli | Ingresso in una tana; a cavallo fra le zone, zaino e diario; i castelli | (nessuna: con `--riprese` il diario parte già scritto, una voce per Sigillo a livelli diversi, e una tana segnata sulla mappa) |
| villaggio | Mercanti, armaiolo, pozione, taverna e dadi | (nessuna) |
| bottino | Vittoria in una tana con un Sigillo nel bottino | `--sigillo --fight "strega*1"` |
| fendente, colpo_pesante, parata, schivata, spallata, a_terra | Mosse in arena (`riprese/mosse_1.mp4`) | `--fight troll` |
| esecuzione, testa | Esecuzione del Rivale con la testa che vola: si giustiziano solo i cavalieri, i mostri muoiono e basta | `--arma spadone --fight duello:spada:spadone`, poi `--arma mazza --fight duello:ascia:mazza` (esecuzioni più belle: spadone, mazza, ascia; spada la meno bella) |
| palude, rovine, foresta, monti | Il mostro più forte della regione che avanza | `--fight melmoide`, `cavaliere_caduto`, `cornuto`, `guardiano` |
| due_mostri | Scontro contro due mostri insieme | (in partita) |
| fin_melmoide, fin_cornuto, fin_troll, fin_caduto | Farsi uccidere (spada e scudo) | `--fight melmoide`, `cornuto`, `troll`, `cavaliere_caduto` |
| fin_annegato, fin_spettro | Farsi uccidere con **ascia** e scudo | `--arma ascia --fight annegato`, `--arma ascia --fight spettro` |
| fin_guardiano | Farsi uccidere con **mazza** e scudo | `--arma mazza --fight guardiano` |
| fin_lupo | Farsi uccidere con lo **spadone** (senza scudo) | `--arma spadone --fight lupo_mannaro` |
| duello, saccheggio | Duello contro il Rivale (bot) e il suo zaino col Sigillo | `--sigillo --arma spadone --fight duello:spada:spadone` |

`--sigillo` con `--fight`: nel bottino della tana c'è il Sigillo della regione (spostato dalla sua tana), oppure, con `--fight duello`, il rivale ne ha uno nello zaino da prendergli.

`--arma ascia|mazza|spadone` cambia l'arma del cavaliere (predefinita la spada; lo spadone è senza scudo), per variare le riprese.

`tools/riprendi.sh` gira sempre **in inglese** (`--lingua en`, solo per quella partita: le Opzioni restano come sono; `LINGUA=it tools/riprendi.sh …` per una ripresa in italiano).

I finisher si girano con **spada e scudo** (il kit di `--riprese`): sono i più belli. La vecchia `riprese/troll.mp4`
(con la riga dei comandi in basso) non si usa più: si rigira come `fin_troll` e `fendente`.

## Struttura della canzone (misurata)

| Tempo | Sezione | Colpi forti (s) |
|---|---|---|
| 0:00–0:10,5 | Introduzione rada | 3,55 · 6,94 |
| 0:10,5–0:21 | Crescita | 10,79 · 13,79 · 17,15 · 20,55 |
| 0:21–0:41,5 | Parte A | 22,25 · 25,63 · 29,86 · 30,70 · 33,24 · 34,07 |
| 0:41,5–0:57,5 | Parte B, più piena | 42,52 · 43,79 · 45,90 · 50,95 · 54,33 · 55,58 |
| 0:57,5–1:14,5 | Parte C, il primo picco | 57,28 · 58,12 · 62,75 · 66,12 · 69,48 · 72,85 |
| 1:14,5–1:27 | Salita, sempre più forte | 74,53 · 75,79 · 79,55 · 85,42 |
| 1:27–1:29,5 | **Pausa** (cala di 6 dB) | 87,09 |
| 1:29,5–1:42,5 | **Gran finale** | 89,58 · 90,42 · 91,67 · 92,50 · 94,59 · 96,27 · 98,76 · 99,59 · 101,26 · 102,09 |
| 1:42,5–1:45,2 | Coda, sfuma | |

## Sceneggiatura

### 1. Il richiamo (0:00–0:10,5)

| Tempo | Immagine | Scritta (IT / EN) |
|---|---|---|
| 0:00 | Dal nero, la mappa: il cavaliere fermo vicino all'Osservatorio, la sua luce dorata pulsa. | |
| 0:03,55 | **Colpo**: taglio secco su un fendente del cavaliere che si abbatte su un mostro in un'arena (scintille, sangue). | |
| 0:04–0:06,9 | Il cavaliere in guardia, ansima; dietro di lui due sagome di mostri avanzano dalla nebbia. | *Valdombra è caduta nell'ombra.* / *Valdombra has fallen into shadow.* |
| 0:06,94 | **Colpo**: colpo pesante del cavaliere, "Colpo pesante!", il mostro vola indietro. | |
| 0:07–0:10,5 | Il cavaliere a cavallo sulla mappa verso la luce, ripreso di schiena. | *Quattro Sigilli possono salvarla.* / *Four Seals can save it.* |

### 2. Le quattro terre (0:10,5–0:21)

Un colpo, una regione: il cavaliere a cavallo che entra nella regione sulla mappa, poi l'arena della regione con
il suo mostro più forte che avanza. Il nome della regione sbatte al centro.

| Tempo | Regione | Mostro | Scritta |
|---|---|---|---|
| 0:10,79 | Palude | Melmoide che emerge | **LA PALUDE** / **THE MARSH** |
| 0:13,79 | Rovine | Cavaliere caduto fra le colonne | **LE ROVINE** / **THE RUINS** |
| 0:17,15 | Foresta | Cornuto tra le radici | **LA FORESTA** / **THE FOREST** |
| 0:20,55 | Monti | Guardiano di pietra nella neve | **I MONTI** / **THE MOUNTAINS** |

### 3. La caccia ai Sigilli (0:21–0:41,5)

| Tempo | Immagine | Scritta |
|---|---|---|
| 0:22,25 | Il cavaliere entra in una tana ("Entra nella tana"), poi "Preparati al combattimento" nell'arena. | *Dodici mostri.* / *Twelve monsters.* |
| 0:25,63 | Due mostri insieme nell'arena (scontri a due): il cavaliere li tiene entrambi davanti. | *Due alla volta.* / *Two at a time.* |
| 0:29,86 / 30,70 | Doppio colpo: vittoria, la schermata del bottino si apre; nel mucchio brilla un Sigillo. | *In una tana c'è un Sigillo.* / *One lair hides a Seal.* |
| 0:33,24 / 34,07 | Il villaggio: mercanti, l'armaiolo, la pozione; poi la taverna, i dadi del Giudizio del Custode che rotolano. | *Armati. Bevi. Gioca.* / *Arm yourself. Drink. Gamble.* |
| 0:35–0:41,5 | Mappa: il cavaliere a cavallo fra le zone, poi lo zaino con il diario degli indizi aperto. | *Trova i quattro Sigilli.* / *Find all four Seals.* |

### 4. Il combattimento (0:41,5–0:57,5)

La parte più "di gioco": inquadrature d'arena pulite, ogni mossa è un taglio. La musica è piena: le scritte sono
verbi, una per colpo.

| Tempo | Mossa | Scritta |
|---|---|---|
| 0:42,52 | Parata perfetta: scintille, il mostro barcolla | **PARA** / **PARRY** |
| 0:43,79 | Schivata sotto un colpo pesante | **SCHIVA** / **DODGE** |
| 0:45,90 | Spallata che rompe la guardia ("Guardia rotta!") | **SPEZZA LA GUARDIA** / **BREAK THEIR GUARD** |
| 0:47–0:50,9 | Colpo pesante caricato, "Colpo pesante!", il mostro cade in ginocchio | |
| 0:50,95 | Il cavaliere sopra il mostro a terra: esecuzione, la testa vola | **FINISCILI** / **FINISH THEM** |
| 0:54,33 | Il rovescio della medaglia: il cavaliere a terra, un mostro gli torreggia sopra | |
| 0:55,58 | Nero di colpo | *Oppure saranno loro a finire te.* / *Or they will finish you.* |

### 5. I finisher dei mostri

**Rivisto il 30/11:** cinque finisher interi, due battute ciascuno e la morte vista fino in fondo (Cavaliere caduto, annegato, lupo mannaro, spettro, troll, con il cartello dopo il primo); cornuto, melmoide e guardiano a scatti nel gran finale (1:29,58). «Four houses.» e «One victor.» diventano un cartello solo a 1:15,79. I tempi esatti sono in `tools/trailer_montaggio.py`; la tabella qui sotto è la versione precedente. (0:57,5–1:14,5)

Il primo picco della canzone: i finisher, il pezzo più spettacolare che abbiamo. Spezzoni di 1–2 s, sempre
tagliati prima del momento più crudo (la morte non si vede: si sente). Un mostro per colpo.

| Tempo | Finisher |
|---|---|
| 0:57,28 | La melmoide che inghiotte il cavaliere |
| 0:58,12 | La campana a morto dell'annegato |
| 1:02,75 | Le radici del cornuto che lo avvolgono |
| 1:06,12 | Il martello del troll che cala |
| 1:09,48 | La pietrificazione del guardiano |
| 1:11,16 | Il Cavaliere caduto che finisce il cavaliere |
| 1:12–1:14,5 | Lo spettro che gli strappa l'anima, il lupo mannaro che ulula |

Scritta a metà (1:06,12, sopra il martello): *Ogni mostro ha il suo modo di ucciderti.* / *Every monster has its
own way to kill you.*

### 6. I rivali (1:14,5–1:27)

| Tempo | Immagine | Scritta |
|---|---|---|
| 1:14,53 | I quattro castelli sulla mappa, uno per colore. | *Quattro casati.* / *Four houses.* |
| 1:15,79 | I cavalieri rivali di colori diversi che si muovono sulla mappa verso le stesse tane. | *Un solo vincitore.* / *One victor.* |
| 1:17–1:19,5 | Un cavaliere carico di Sigilli rallenta sulla mappa; un rivale lo raggiunge alle spalle. | |
| 1:19,55 | Duello fra cavalieri: due colori, lame che si incrociano. | *I Sigilli si rubano.* / *Seals can be stolen.* |
| 1:21–1:25 | Il vincitore apre lo zaino dello sconfitto e prende il Sigillo. | *Gioca con gli amici, fino a quattro.* / *Play with friends, up to four.* |
| 1:25,42 | Il cavaliere col Sigillo strappato riparte al galoppo verso la luce. | |

### 7. La pausa (1:27–1:29,5)

Quasi silenzio. La mappa ferma sull'Osservatorio, la sua luce dorata che pulsa. Una scritta sola, lenta, che si
dissolve invece di sbattere:

*Il Vegliante osserva.* / *The Watcher is watching.*

(Se si fa la voce del Custode per il finale, qui sta la sua prima frase sussurrata.)

### 8. Il gran finale (1:29,5–1:38,7)

Tagli a ogni mezza battuta, tutto quello che c'è di più forte, in ordine crescente: un mostro che carica, una
parata, una testa che vola, il troll, il cavaliere che si rialza, una corsa a cavallo, la luce che si fa più forte
a ogni taglio. Due scritte soltanto:

| Tempo | Scritta |
|---|---|
| 1:31,67 | *Porta i Sigilli all'Osservatorio.* / *Bring the Seals to the Observatory.* |
| 1:34,59 | *Scegli il destino di Valdombra.* / *Choose the fate of Valdombra.* |

1:36,27–1:38,7: il cavaliere con i quattro Sigilli entra nel cerchio dell'Osservatorio sulla mappa; dissolvenza
in bianco oro (l'unico effetto di montaggio).

### 9. Logo e chiusura (1:38,76–1:45,2)

| Tempo | Immagine |
|---|---|
| 1:38,76 | **Colpo**: dal bianco esce il logo **KnightDay** (l'animazione del titolo del menu, `art_src/menu/anima_titolo.mp4`), braci che salgono. |
| 1:42,09 | Sotto il logo: **Prossimamente su Steam** / **Coming soon on Steam**, e più piccolo *Aggiungilo alla lista dei desideri* / *Wishlist now*. |
| 1:42,5–1:45,2 | La musica sfuma, logo e scritte restano, ultimo lampo di brace, nero. |

## Da dove vengono le immagini

Tutto è gameplay registrato, nulla di generato apposta:
- **Come si riprende**: giocando. Tu giochi (o giochiamo in due per i duelli) e il gioco si registra con
  `godot --write-movie` a 1920x1080, 60 fps, oppure con OBS. Conviene una partita "da riprese": difficoltà facile,
  tutto l'equipaggiamento, più Sigilli già in tasca dove serve, per arrivare in fretta alle scene giuste.
  Questo richiede solo un'opzione di avvio (nessun credito), che non cambia nulla del gioco.
- **Interfaccia**: si tiene, è parte del gameplay. Al massimo si nasconde la barra in alto nelle inquadrature
  d'arena, se distrae.
- **Il logo**: `art_src/menu/anima_titolo.mp4` / `anima_titolo_4k.mp4` (l'animazione del menu del gioco) e
  `art_src/menu/logo.png`.
- **Montaggio**: ffmpeg con un elenco di tagli generato da uno script (tempi della tabella), oppure DaVinci Resolve
  se preferisci rifinire a mano. Le scritte con lo stesso carattere del gioco.

### Avvio "da riprese"

`--riprese` apre una partita nuova con il cavaliere già pronto: armatura a piastre, spada e scudo di ferro, cavallo
con ferri da ghiaccio, 1500 d'oro, due pozioni di cura, una di forza e una di vigore. `--sigilli N` gli mette in
tasca anche N Sigilli (0–4: palude, rovine, foresta, monti, in quest'ordine), tolti dalle loro tane, così nel mondo
restano sempre quattro. La partita non viene salvata. Restano le barre della vita, ma spariscono la riga dei comandi in basso e i nomi sopra i combattenti. La difficoltà è quella delle Opzioni: per le riprese, facile.

I comandi hanno i percorsi completi: funzionano da qualunque cartella (con `--path .` vanno lanciati dalla cartella
del gioco, altrimenti Godot non trova KnightDay).

Giocando, registrato dal Mac (QuickTime o OBS, Cmd+Shift+5): il gioco va alla sua velocità normale.

```
godot --path /Users/danilomombrini/Progetti/knight-game --resolution 1920x1080 -- --host --riprese
```

Con quattro Sigilli, per le scene dell'Osservatorio e del cavaliere carico che viene inseguito:

```
godot --path /Users/danilomombrini/Progetti/knight-game --resolution 1920x1080 -- --host --riprese --sigilli 4
```

Direttamente in un'arena contro un mostro, per i combattimenti e i finisher (si può dare un elenco separato da
virgole, uno scontro dopo l'altro):

```
godot --path /Users/danilomombrini/Progetti/knight-game --resolution 1920x1080 -- --host --riprese --fight troll,cornuto,melmoide
```

Fotogrammi perfetti, senza scatti, a 1920x1080 vero: `tools/riprendi.sh` registra con il Movie Maker di Godot
a 60 fps (il gioco in quel momento può andare più lento da giocare ma il filmato esce fluido).
Godot sa scrivere solo .avi (MJPEG), che QuickTime non apre: lo script lo converte da solo in `riprese/<nome>.mp4`
(H.264, qualità alta) e cancella l'.avi. Il primo argomento è il nome del file in `riprese/`, poi le opzioni del gioco (`--host --riprese` le aggiunge lui):

```
/Users/danilomombrini/Progetti/knight-game/tools/riprendi.sh troll --fight troll
```

```
/Users/danilomombrini/Progetti/knight-game/tools/riprendi.sh osservatorio --sigilli 4
```

Perché lo script: il Movie Maker registra alla misura della finestra e ignora `--resolution`, quindi senza script
il video esce a 1280x720. Lo script crea per la durata della ripresa un `override.cfg` che porta la finestra a
1920x1080 e lo cancella all'uscita (è in `.gitignore`). La finestra è più grande dello schermo del portatile: si
gioca lo stesso, il filmato esce intero.

Lista delle riprese da fare (ognuna 5–15 s, poi se ne usa 1–3):
1. Combattimenti in un'arena per regione contro il mostro più forte (palude, rovine, foresta, monti).
2. Parata perfetta, schivata, spallata con "Guardia rotta!", colpo pesante, esecuzione con la testa che vola.
3. Uno scontro contro due mostri insieme.
4. Il cavaliere sconfitto e giustiziato da ogni mostro che ha un finisher (otto finisher).
5. Mappa: a piedi e a cavallo, ingresso in una tana, l'Osservatorio, i castelli.
6. Villaggio e castello: mercanti, acquisto, taverna e dadi.
7. Bottino con un Sigillo, zaino e diario.
8. Duello fra due cavalieri con il saccheggio dello zaino (in due giocatori).

## Deciso (28 novembre 2026)

- **Voci della canzone: cori epici in latino.** Non si capiscono parola per parola, quindi le scritte possono stare
  anche sopra il coro; non vanno però sui picchi del coro, dove si lascia parlare la musica.
- **Prima la versione inglese** (per Steam): le scritte inglesi della tabella sono quelle definitive, l'italiano
  verrà dopo con le stesse immagini.
- **Voce del Custode alla pausa (1:27): sì.** In inglese, una frase sola, sussurrata, calma e curiosa come nel
  canone della lore (sezione 12), per esempio *"Another one comes... bearing what was taken."* Va fatta con una voce
  sintetica dal timbro fisso (ElevenLabs o simili), la stessa che servirà per il finale.

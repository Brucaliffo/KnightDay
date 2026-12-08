# Multiplayer, menu e salvataggi

Si gioca tra amici di Steam. Uno dei giocatori ospita la partita (host) e la salva in automatico.
Il matchmaking con sconosciuti resta per dopo.

## Modalità

- **Solo**: tu da solo sulla mappa, senza rivali. Il gioco si ferma quando apri il menu.
- **Contro bot**: tu più 3 cavalieri rivali guidati dal computer.
- **Con amici**: da 2 a 4 giocatori. Nella sala d'attesa l'host sceglie quanti bot far entrare nei posti
  vuoti (anche nessuno: si parte in 2 o in 3). Non si avvia finché non c'è almeno un amico.

**Demo**: niente multiplayer. Si gioca solo in Solo; non si entra da Partecipa, dagli inviti o dalla lista
amici di Steam, né con `--join` o `--server`; Continua e Carica non mostrano le partite con amici.

## Posti e bot

- Contro bot ci sono sempre **4 cavalieri**. Con amici ci sono i giocatori più i bot scelti dall'host
  (`World.bots_max`); un castello senza cavaliere resta libero per un amico che entra dopo. Una partita
  salvata riprende con i cavalieri che aveva, senza bot nuovi.
- Se un giocatore esce, o una partita salvata riprende con meno giocatori, il suo cavaliere
  **diventa un bot** e continua a giocare.
- Se entra un amico nuovo e c'è un bot, l'amico **prende il posto del bot**: posizione, zaino, oro,
  Sigilli e **nome** del bot.
- Chi era già nella partita salvata ritrova il suo cavaliere, riconosciuto dal suo account Steam
  (senza Steam, da un codice salvato sul suo computer: vedi *Steam* sotto).
- I giocatori scelgono il nome all'inizio. I bot prendono un nome a caso da una lista.

### Scontri tra soli bot

Un bot in una tana, o due bot in duello: nessuno li guarda, quindi non si giocano nell'arena. Si
decidono con un calcolo (`MapBot.auto_fight` in `scripts/map_bot.gd`) nel tempo che durerebbe lo
scontro: conta la forza del bot (punti ferita dell'armatura per danno dell'arma) contro il livello della
tana, più le pozioni bevute. In un duello con un giocatore il bot combatte davvero nell'arena.
Motivo: nell'arena il cervello del bot regge un mostro alla volta, ma accerchiato da due perde quasi
sempre (`tests/bot_arena.gd` lo misura).

**Con amici i cavalieri bot sono scarsi**, qualunque sia la difficoltà (i mostri invece la seguono):
nell'arena combattono come in Facile (`Difficulty.FRIENDS_BOT_KNIGHT`), sulla mappa non danno la caccia
ai giocatori, e negli scontri tra soli bot vincono una tana con probabilità ridotta (`MapBot.WEAK_CHANCE`).
Misura (server di soli bot, 60 minuti di gioco con `KNIGHT_TIME_SCALE=20`, due mappe): tane di livello 3
vinte l'87% delle volte dai bot normali, il 57% da quelli scarsi; livello 2, 90% contro 67%.

Regolazione: `NEED` in `map_bot.gd` è la forza che vince metà delle volte a ogni livello. Con i valori
di oggi un bot da solo prende i quattro Sigilli e vince in circa 15 minuti di gioco.

## Il finale

Quando un cavaliere (giocatore o bot) porta i quattro Sigilli all'Osservatorio la partita è finita:
l'host ferma tutti gli scontri in corso e su ogni schermo si chiude tutto (arena, città, bottega,
zaino, menu) e parte subito il finale. Lo comanda chi ha vinto: quando va avanti o salta un pezzo,
il finale di tutti fa lo stesso (`finale_step`). Gli altri non saltano nulla: guardano, oppure
premono Esc e sopra il video, che continua, scelgono Continua a guardare, Esci al menu o Esci dal
gioco. Se ha vinto un bot nessuno salta. I primi 3 secondi ignorano i tasti (si stava giocando).
Alla scelta del Sigillo sceglie solo chi ha vinto; se è un bot, sceglie a caso dopo un po'.
Prove: `VITTORIA=host:12` (o `ospite`, `bot`) fa vincere quel cavaliere dopo 12 s; `FINALE_AVANTI=<s>`
fa saltare un pezzo al vincitore ogni s secondi; `FINALE_MENU=<png>` apre il menu di Esc di chi guarda.

## Salvataggio

- L'host salva tutto il mondo: tane, città, cavalli, tempo, e i 4 cavalieri con tutto quello che hanno.
- Si salva in automatico ogni 2 minuti, alla fine di ogni scontro e quando qualcuno esce. Ogni
  partita ha il suo file in `user://partite/`.
- Uno scontro in corso non si salva: se si chiude a metà, riprende con il cavaliere davanti alla tana.
- Si salva anche chiudendo la finestra. Le prove (`--quit-after`, `--fight`, `UI_TEST`, `MENU_TEST`) non salvano,
  a meno di `KNIGHT_SAVE=1`.
- Alla ripresa tutti i cavalieri tornano bot finché il loro giocatore non rientra. Per il primo minuto
  i cavalieri degli amici restano fermi ad aspettarli.
- Chi entra riprende il suo cavaliere. Se non ne ha uno, prende un posto libero o quello di un bot,
  prima uno che non è di nessuno. Se il cavaliere che gli spetta sta combattendo, entra quando esce
  dalla tana.
- Il giocatore si riconosce da un codice casuale in `user://profilo.cfg` (`scripts/profile.gd`); con
  Steam aperto l'id è `steam:<account>|<codice>`, e basta che una delle due parti coincida
  (`WorldSim.same_owner`): le partite salvate prima di Steam ritrovano il loro giocatore.
  `KNIGHT_PROFILE=<nome>` finge un altro giocatore sullo stesso computer.
- Per riprendere: `--host --continue` (l'ultima partita non finita) o `--host --load <id>`, oppure
  "Continua l'ultima partita" nel menu di prova.

## Menu

- **Schermata iniziale**: Continua (l'ultima partita), Nuova partita, Carica, Partecipa, Opzioni, Esci.
- **Nuova partita**: scegli la modalità e il nome del tuo cavaliere.
- **Sala d'attesa** (Con amici): 4 posti, inviti gli amici; l'host sceglie con − e + quanti bot entrano e
  avvia quando ci sono almeno 2 giocatori (`LOBBY_MIN_PLAYERS` in `main.gd`). All'avvio tutti i giocatori
  scelgono la casata insieme: chi ha scelto vede gli altri scegliere, una casata presa si spegne sulle
  schermate degli altri. Quando hanno scelto tutti la partita comincia e i bot prendono i castelli
  rimasti. Esc dell'host sulla scelta torna alla sala per tutti. Si può anche entrare a partita iniziata
  (castello libero o posto di un bot).
- **Difficoltà** (Con amici): l'host la sceglie nella sala d'attesa (parte da quella delle sue opzioni).
  All'avvio diventa della partita (`WorldSim.difficulty`, salvata con lei) e non si cambia più: nelle
  Opzioni in partita è grigia per tutti, host compreso. Una partita con amici salvata prima la prende
  dalle opzioni dell'host alla prima ripresa, poi resta quella. Solo e Contro bot seguono le opzioni.
- **Password** (facoltativa): una nuova partita ne ha già una a caso (due parole inglesi e un numero,
  `_random_password` in `main.gd`); l'host la cambia o la cancella nella sala d'attesa. Chi entra (dall'invito, dalla lista
  amici o con l'indirizzo, prima o dopo l'avvio) se la vede chiedere; se è sbagliata gliela richiede.
  Resta nel salvataggio (`meta.password`) e vale anche quando si riprende la partita.
- **Rientrare**: chi esce torna con «Partecipa» accanto al nome dell'host nella lista amici di Steam,
  dall'invito, oppure da *Partecipa* nel gioco, che con Steam elenca le partite in corso degli amici.
  Riprende il suo cavaliere, che nel frattempo era un bot.
- **Carica**: le partite salvate, con modalità, giocatori, Sigilli e data. Si possono cancellare.
  Continua e Carica mostrano solo le partite ospitate da questo giocatore (`meta.host`, `Saves.is_mine`);
  senza partite sue, Continua resta grigio. Chi era ospite rientra con Partecipa, quando l'host riprende.
- **Partecipa**: con l'indirizzo IP; con Steam, dagli inviti e dalla lista amici (vedi sotto).

## Steam

Plugin **GodotSteam GDExtension 4.24** (Steamworks SDK 1.65) in `addons/godotsteam/`, da
codeberg.org/godotsteam/godotsteam (release `v4.24-gde`): solo i binari di macOS, Windows e Linux x86_64.
Codice in `scripts/steam_link.gd`; Steam non vi è mai nominato direttamente, quindi senza plugin il
gioco parte lo stesso.

- **App ID**: `SteamLink.APP_ID`, oggi **480** (Spacewar, l'app di prova di Valve). Quando Valve dà a
  KnightDay il suo, si cambia lì e basta; con l'App ID vero una build esportata avviata fuori da Steam
  viene fatta ripartire da Steam (`restartAppIfNecessary`).
- **Quando c'è**: con il client Steam aperto, avviando il gioco dal menu. Non con `--server`, `--host`,
  `--join`, senza finestra (test) o con `KNIGHT_STEAM=0`: lì tutto va via IP come prima.
- **Con amici**: chi ospita apre una lobby Steam riservata agli amici e una `SteamMultiplayerPeer`
  (la rete passa dai relay di Steam: niente porte da aprire né indirizzi). Nella sala d'attesa c'è
  **Invita amici** (l'invito dell'overlay di Steam) e gli amici vedono **Partecipa** accanto al suo nome
  nella lista amici (rich presence `connect`). Chi accetta un invito, a gioco aperto o avviandolo
  dall'invito (`+connect_lobby <id>`), entra nella lobby e si collega a chi la ospita; da lì in poi
  sala d'attesa, bot e salvataggi sono quelli di sempre. Si entra anche a partita iniziata.
- **Nome**: la prima volta il nome del cavaliere è quello di Steam.
- **Solo** e **Contro bot** non usano Steam.
- **Da provare**: con due account Steam su due computer (l'overlay spesso non compare avviando il gioco
  dall'editor: provare l'invito da una build esportata). Achievement e matchmaking con sconosciuti: per dopo.
- **Opzioni**: volume (generale, musica, effetti), schermo intero o finestra, risoluzione, vsync, nome
  del giocatore. Comandi personalizzabili più avanti.
- **Menu in partita** (Esc): riprendi, opzioni, invita amici (l'host, con Steam; senza Steam mostra il
  suo indirizzo), salva ed esci.

## Fasi

1. **Posti e bot sulla mappa** (fatto; per provare: `--host --mode bot` o `--mode amici`): 4 posti
   fissi; un cavaliere bot che va per tane, compra al castello, chiede alle taverne dei Sigilli e li
   porta all'Osservatorio; bot e giocatori si scambiano i posti.
2. **Salvataggio** (fatto): mondo e cavalieri su file, salvataggio automatico, ripresa di una partita.
3. **Menu** (fatto: `scripts/menus.gd`, `scripts/settings.gd`; per fotografarli
   `MENU_TEST=nuova|carica|partecipa|opzioni|sala|pausa`): schermata iniziale, modalità, sala d'attesa,
   opzioni, menu in partita (Esc o Start; in Solo mette in pausa).
4. **Steam**: plugin GodotSteam (App ID di prova 480), sale d'attesa e inviti di Steam, connessione
   attraverso Steam al posto dell'indirizzo IP.

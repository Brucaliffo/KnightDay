# KnightDay

Gioco originale di cavalieri per 1–4 giocatori online: una **mappa condivisa in tempo reale**
piena di tane con mostri e tesori, e **duelli d'azione** in un'arena 2.5D disegnata a mano.

## La partita

- Tutti si muovono insieme sulla mappa (WASD). **Castelli e avamposti sono al sicuro**.
- Quattro zone (Palude, Rovine, Foresta, Monti), dieci tane per zona. In una tana di ogni zona c'è
  un **Sigillo**: nessuno sa quale. Chi porta i quattro Sigilli all'**Osservatorio** vince.
- **E** davanti a una tana: si apre l'arena contro il suo mostro. Due cavalieri che si toccano
  fuori dalle zone sicure si sfidano a duello. Durante un combattimento nessuno può intervenire.
- **Refurtiva a punti**: chi vince prende al massimo 100 punti di oggetti dello sconfitto
  (Sigillo 100, scrigno 50, pozione 25, moneta 1). Uno **scrigno** (se ne tiene uno solo)
  porta il limite a 150. Nessuno vede cosa portano gli altri.
- Una tana battuta resta sulla mappa come "depredata" e chiusa per 5 minuti (sulla mappa c'è il conto alla rovescia); poi i mostri tornano con un nuovo tesoro a caso (mai un Sigillo: resta solo quello che il vincitore ha lasciato) e si può combattere di nuovo.
  Se il mostro vince tiene un quarto del tuo oro e lo aggiunge al suo tesoro.
- Chi perde rinasce al proprio castello; dopo un combattimento o una rinascita si è
  intoccabili per 5 secondi.
- **Mercanti** ([docs/design/avamposti-e-mercanti.md](docs/design/avamposti-e-mercanti.md)): **E** in un
  avamposto o al castello ti porta nella sua piazza (`scripts/village.gd`): cammini fino alla porta di una bottega
  e con E entri nella scena del mercante, che sta dietro il banco con la merce esposta (←→ scegli, E/A compra, Esc/B esci;
  va tutto anche col pad). Le botteghe che mancano in quell'avamposto sono chiuse con le assi.
  Dipinti in `assets/village/<piazza_zona|cortile_castello>/full.png` (+ `hotspots.json` per spostare porte e cancello)
  e `assets/merchants/<id>.png`, merce in `assets/ui/negozio/<oggetto>.png`; senza, il gioco disegna dei segnaposto.
  - 8 avamposti, 2 per zona, ognuno con 2 mercanti su 4 estratti a inizio partita, merce che finisce e prezzi ±20%.
    Sotto il nome si vedono i simboli dei mercanti. Il castello ha tutti e quattro, a prezzo pieno e senza fine.
  - **Armaiolo**: armature di cuoio, maglia e piastre (+15/+30/+45 vita), armi (spada, ascia, mazza, spadone) e scudi
    (legno, ferro), ognuno con il suo effetto in arena. Quello che indossi non si ruba; lo zaino sì.
  - **Zaino** (tasto **I**): indossati (armatura, arma, scudo), i 4 Sigilli, scrigno / cavallo / oro, e una griglia 4×4
    dove ogni cosa ha la sua forma (armatura e scudo 2×2, armi 1×3, spadone 1×4, pozioni 1×1). Si trascina tutto.
    Regole in `docs/design/zaino-e-armi.md`.
  - **Maniscalco**: cavallo (×1,8 sulla mappa; chi ti vede sa che ce l'hai) e ferri da ghiaccio per il cavallo (i Sigilli non rallentano).
    Quando muori il cavallo resta sellato dove sei caduto: chi ci arriva per primo lo prende con E, ferri compresi.
  - **Pozionista**: cura (+40 vita), forza (+25% danni) e vigore (stamina ×2), che si bevono sulla mappa
    (dallo zaino o dal Pozionista) e valgono per il combattimento successivo. In arena non si beve.
  - **Taverna**: sempre aperta, per prendere una **stanza** (10 monete in un villaggio, 30 nel castello di un
    altro, gratis nel tuo): da lì in poi, se cadi in una tana, ti risvegli nella stanza e non al tuo castello.
    Dove l'oste è uno dei due mercanti del villaggio (e in tutti i castelli) gioca anche a dadi (il Giudizio del Custode,
    10, 25 o 50 monete) e vende voci sui Sigilli che non hai, sempre più precise: la metà della zona, poi il
    livello della tana, poi la tana, segnata sulla mappa.
  - **Il Castellano**: solo nel proprio castello, nel vicolo dietro l'arco in fondo al cortile (negli altri castelli l'arco non porta da nessuna parte) (`hotspots.json` "castellano").
    A una partita nuova ti viene incontro e ti offre una lezione; puoi rifiutare. La lezione (`scripts/lezione.gd`)
    è in arena (`assets/backgrounds/vicolo`) contro un cavaliere bianco che non fa male: colpo, combo, affondo,
    caricato, spallata, parata, parata perfetta, fiato, schivata, colpo alle spalle; ogni passo aspetta che tu lo
    faccia (dopo 40 s va avanti lo stesso). Poi spiega pozioni, bottino, vendita, cavallo e ferri, stanza e Sigilli.
    "Prova le armi" è un combattimento vero col cavaliere bianco alla difficoltà della partita. Nel vicolo non si
    vince né si perde niente e le pozioni bevute restano per il prossimo scontro (`WorldSim.start_training`).
    Battute in `scripts/castellano_testi.gd` (bozza), voci ElevenLabs solo in inglese in `assets/audio/castellano/en/` (in italiano restano i sottotitoli)
    (prese in `art_src/castellano/voci`, convertite con `tools/voci_prologo.py`).
    Nei finali tra cavalieri (un solo filmato con tutti e due) il bianco resta sul suo lato: dove comincia la vittima
    in ogni fotogramma è `victim_x` negli `anim.json` di `esecuzione_cavaliere_*`, scritto da `tools/vittima_esecuzioni.py`.

- **Clima** ([docs/design/clima.md](docs/design/clima.md)): ogni tanto una terra si guasta (pioggia sulla Palude,
  tempesta di sabbia sulle Rovine, nebbia nella Foresta, neve sui Monti), con un presagio 20 s prima e un annuncio per
  tutti. Chi non è della casata di quella terra, finché ci sta (o ci combatte), è più lento e più debole.
  `CLIMA=monti` (o `palude`, `rovine`, `foresta`) lo fa arrivare subito.

Regole in `scripts/world_sim.gd` (testate in `tests/test_world.gd`), rete in `scripts/world.gd`,
grafica della mappa in `scripts/world_view.gd`. Il terreno sono quattro texture ripetibili
(`assets/map/terreno_<zona>.png`) fuse lungo i confini da `scripts/terrain.gdshader`; le decorazioni
(`assets/map/decor/<zona>_<n>.png`) sono sparse con un seme fisso, lontano da strade, castelli,
città e tane. Castelli, città e Osservatorio sono immagini in `assets/map/markers/`; gli stendardi del
castello prendono il colore del giocatore. Ogni casata ha il castello della sua terra
(`castello_<zona>.png`, voci `castello_<zona>` di `tools/art_manifest.json`, dipinti con stendardi bianchi);
`python3 -P tools/stendardi.py` ne ricava la maschera grigia degli stendardi (`castello_<zona>_stendardo.png`).
Finestre che si accendono, bracieri, lanterne e fumo dei camini di castelli e avamposti sono in `PLACE_LIFE`
(`scripts/world_view.gd`, in pixel delle immagini).
Animali della mappa, solo da vedere (ognuno vede i suoi; `scripts/map_fauna.gd`): corvi nelle Rovine, aironi nella
Palude e uccellini nascosti nell'erba della Foresta che si alzano in volo quando un cavaliere si avvicina; cervi nella
Foresta e capre sui Monti che alzano la testa e poi scappano; un'aquila che gira sui Monti con la sua ombra. Pose in
`assets/map/fauna/` (voci `fauna_mappa` e `fauna_mappa_2` di `tools/art_manifest.json`). `FAUNA_TEST=1` (o un elenco:
`FAUNA_TEST=cervo,aquila`) li mette in mezzo allo schermo.
Per guardare un punto preciso: `MAP_CAM=4500,3000 godot --path . -- --host` (`MAP_CAM=tana` segue la tana dove si combatte).

Per provare i mostri: `godot --path . -- --host --fight mantide,annegato,melmoide,scheletro*2` ti porta in arena contro ciascuno, uno dopo l'altro (finito un combattimento e scelto il bottino, o dopo la rinascita, parte il successivo). Ogni tana segue le sue regole: livello 1 due mostri insieme dallo stesso lato, e quando cadono ne entrano altri due dal fondo; livello 2 tre mostri, uno alla volta (quando cade ne entra un altro dal fondo); livello 3 un mostro solo, molto più forte (vita ×2,5, danni ×1,25, stamina ×1,5: `LAIR3_*` in `world_sim.gd`). `scheletro*2` forza due mostri insieme (fino a 3). Per i duelli tra cavalieri (e i loro finisher): `--fight duello:mazza:ascia` ti mette contro un bot cavaliere con la mazza mentre tu hai l'ascia (armi: `spada`, `ascia`, `mazza`, `spadone`; senza la seconda tieni la tua). Finito un duello ne parte un altro.

Orco, Melmoide e Annegato hanno i suoni presi dalle loro clip (`tools/video_to_sounds.py`); la Mantide dei giunchi e lo Scheletro quelli di `tools/suoni_scontri.py`. Il Melmoide ha una
finish sua, un filmato unico: afferra il cavaliere, lo spinge tra le costole e lo divora. Anche l'Annegato: gli cala
la campana in testa tre volte e il corpo resta a terra senza testa. Note in `docs/art/mostri-e-arene.md`.

Interfaccia dipinta in `assets/ui/` (pannello, pulsante, cornice della minimappa, icone `icona_0..7`:
oro, pozione, scrigno, borsa, Sigilli di Palude/Rovine/Foresta/Monti); minimappa su
`assets/map/pergamena.png`. `UI_TEST=loot` apre una schermata del bottino d'esempio (con `UI_LOOT_PICK=0,3` alcuni pezzi già presi), `UI_TEST=zaino` lo zaino; `UI_TEST=shop` (con `UI_SHOP=<0..7>`) parte nella piazza di un avamposto,
`UI_TEST=castello` nel cortile del castello; `UI_CASTELLANO=offerta` (o `menu`, `pozioni`, `dopo_prova`...) apre il Castellano con quella battuta, `UI_CASTELLANO=lezione` (o `prova`) va subito nella sua arena (con `--bot` la lezione si gioca da sola); `UI_MERCHANT=taverna` (o armaiolo, maniscalco, pozionista) entra subito in bottega; `UI_TEST=cavallo` parte a cavallo vicino a un avamposto, con un cavallo sellato accanto. `UI_LAIR=open` (o `eyes`, `busy`) mostra le tane della mappa aperte, con gli occhi accesi o con uno scontro dentro (con `MAP_CAM=x,y` per guardarne una). `UI_LIGHT_TEST=1` accende una luce verde forte a sinistra in arena (per vedere che le luci colpiscono i personaggi e non il dipinto). `UI_TEST=tana` parte dietro una tana (per vedere che la copre); nelle piazze `UI_VILLAGE_POS=x,y` mette il cavaliere in un punto e `UI_VILLAGE_PLACE=piazza_monti` (o un'altra) cambia dipinto. Nei `hotspots.json` delle piazze, `floor` è il poligono dove si cammina e `front` i pezzi del dipinto che stanno davanti al cavaliere (mura, palizzate, pozzo).

Fogli di decorazioni 4x2 su verde: `python3 -P tools/cut_sheet.py foglio.webp assets/map/decor/foresta`.

Motore: **Godot 4.7.2** (`brew install --cask godot`).

## Giocare in locale (3 finestre)

Server dedicato + due giocatori, ognuno nel suo terminale:

```bash
godot --path . -- --server
```

```bash
godot --path . -- --join 127.0.0.1 --name Aldo
```

```bash
godot --path . -- --join 127.0.0.1 --name Berta --lag 120
```

Oppure senza argomenti si apre il menu: **Continua** (l'ultima partita salvata), **Nuova partita**
(Solo, Contro bot o Con amici, che apre la sala d'attesa), **Carica partita**, **Partecipa** (l'indirizzo di
chi ospita), **Opzioni**. In partita Esc apre il menu. Modalità, salvataggi e posti dei bot:
[docs/multiplayer.md](docs/multiplayer.md). Da riga di comando: `--host --mode bot`, `--host --continue`.

Con il client Steam aperto, le partite con amici passano da Steam (lobby, inviti, nessun indirizzo):
`scripts/steam_link.gd`, plugin GodotSteam in `addons/godotsteam/`, App ID di prova 480 finché Valve non dà
quello di KnightDay. Dettagli in [docs/multiplayer.md](docs/multiplayer.md#steam).

Dall'editor: *Debug > Customize Run Instances...* per avviare più istanze insieme.

## Comandi

| Azione | Tastiera | Controller (PS) |
|---|---|---|
| Muovi (anche in profondità) | WASD o frecce | stick sinistro, croce direzionale |
| Menu: scegli, conferma | frecce, Invio | croce direzionale o stick, ✕ |
| Mappa: entra in una tana o in un villaggio, prendi un cavallo | E o Invio | ✕ |
| Zaino (mappa) | I o Tab | ▲ |
| Botteghe: scegli, compra, esci | ←→, E, Esc | ←→, ✕, ● |
| Menu e pausa (in Solo) | Esc | Options |
| Colpo (ripeti: combo; tieni premuto: caricato) | J o Z | R1 |
| Affondo | avanti + J | R1 + ■ (anche ■ da solo) |
| Para (tieni premuto) | K o X | L1 |
| Spallata | K tenuto + J | ● |
| Schiva | L o Spazio | ✕ |

In combattimento non si beve: le pozioni (cura, forza, vigore) si bevono prima, dallo zaino o dal
Pozionista, e valgono per il combattimento successivo.

- **Profondità**: l'arena è un pavimento visto di lato; ti muovi avanti/indietro oltre che
  destra/sinistra. I corpi hanno uno spessore anche in profondità, più grande per i mostri grossi: un passetto
  su o giù non schiva, e chi sta addosso a un corpo è a portata anche sopra o sotto. Vale nei due sensi.
  Si esce dal colpo con uno spostamento largo e deciso, o con la rotolata. Mentre caricano, i mostri
  ti seguono un po' in profondità (`FighterSim.BODY_DEPTH`, `TOUCH`, `MONSTER_AIM`; mira dei bot: `BotBrain.AIM`).
- **Colpi** (tutti con una carica visibile: bagliore sulla punta):

  | Colpo | Come | Note |
  |---|---|---|
  | Fendente | J | dall'alto, medio |
  | Rovescio | J di nuovo mentre il fendente finisce | combo fino a 3 colpi alternati |
  | Affondo | avanti + J (pad: R1 + ■) | portata lunga con scatto, danno basso; a vuoto (o schivato) sbilancia per 0,9 s, senza parata né schivata |
  | Colpo caricato | tieni premuto J, poi rilascia | spada sopra la testa e bagliore rosso; 45 danni, **non si para** (rompe la guardia), si schiva |
  | Spallata | K tenuto + J | quasi niente danni ma **rompe la guardia** di chi para |

  Ogni colpo costa stamina (la pennellata ocra, sotto quella rossa della vita, accanto al sigillo della casata; sopra i mostri solo una barretta della vita, a ogni difficoltà; per provarle a un livello: `UI_PENNELLATE=0.4,0.2`). Numeri di bilanciamento in `FighterSim.ATTACKS`.
- **Parata**: se alzi lo scudo proprio mentre arriva il colpo (≈0,18 s prima) è una **parata perfetta**
  e l'avversario resta sbilanciato. Ogni colpo parato costa stamina; con lo scudo alzato si ricarica, ma
  a un terzo della velocità, quindi una parata tenuta troppo a lungo alla fine si rompe. Con lo scudo
  alzato il cavaliere si volta verso chi sta caricando un colpo (anche alle spalle); se due mostri
  colpiscono insieme da due lati, però, uno passa. Nelle tane di livello 1 i mostri partono tutti dallo
  stesso lato (poi possono girarti intorno: sta a te impedirlo). Premere parata mentre il tuo colpo
  si sta caricando (o finisce) lo annulla e alza la guardia: la stamina del colpo è persa. Quando il
  colpo è partito, no.
- **Schivata**: rotolata con invulnerabilità nei primi istanti.
- Il combattimento finisce quando resta in piedi un solo lato; si torna alla mappa.

## Opzioni da riga di comando (dopo `--`)

`--server`, `--host`, `--join <ip>`, `--name <nome>`, `--port <n>` (default 7777),
`--lag <ms>` (latenza simulata andata+ritorno su questo client), `--bot`,
`--location <nome>` (sfondo da `assets/backgrounds/<nome>/`, default `foresta`),
`--quit-after <s>`, `--screenshot <file.png>`.

## Grafica

**Immagini generate in automatico** (sfondi, piazze, mercanti, icone, segnalini, immagini ferme di mostri e armi;
le clip animate restano a mano): `tools/gen_images.py` chiama l'API immagini di OpenAI con i prompt di
`tools/art_manifest.json` (lo scrive `tools/make_prompts.py`), salva in `art_src/` e mette il risultato in `assets/`.
Chiave in `.env` (`OPENAI_API_KEY=...`, il file non va su git).

```bash
python3 -P tools/gen_images.py --list
python3 -P tools/gen_images.py piazze mercanti icone
python3 -P tools/gen_images.py piazza_monti --force --extra "the forge must be at the top left"
python3 -P tools/gen_images.py --sheet anteprime.png piazze
```

Gli sfondi dipinti si generano con AI seguendo [docs/art/guida-grafica.md](docs/art/guida-grafica.md)
e si mettono in `assets/backgrounds/<luogo>/full.png`. Senza file, il gioco usa un segnaposto.

**Profondità in arena.** Accanto a `full.png` possono esserci tre strati ritagliati dallo stesso dipinto:
`far.png` (il fondo), `mid.png` (gli alberi a metà distanza) e `floor.png` (il terreno e quello che ci sta
sopra in prima fila). Se ci sono, l'arena disegna loro al posto di `full.png` e ognuno scorre a una velocità
diversa quando la camera segue lo scontro (0,3 / 0,6 / 1); la luce si legge ancora da `full.png`. Li
fa `tools/strati_sfondo.py`, che stima la profondità con Depth Anything V2 (in locale) e riempie dietro
gli oggetti continuando la pennellata vicina. Gli servono torch e transformers, che al gioco non servono:

```bash
python3 -m venv /tmp/strati && /tmp/strati/bin/pip install torch transformers pillow scipy
/tmp/strati/bin/python tools/strati_sfondo.py foresta foresta/2 foresta/3 --preview strati.png
```

`--horizon` è dove comincia il terreno (frazione dell'altezza, 0,62 di default), `--cuts` le due soglie
di profondità. In `assets/backgrounds/<luogo>/primo_piano/` ci sono i pezzi sfocati davanti ai
combattenti (`scripts/arena_front.gd`): `alto_*.png` pendono dall'alto in un angolo, `basso_*.png` stanno
negli angoli in basso; scorrono più veloci del terreno e diventano quasi trasparenti quando un combattente
ci passa dietro. Si generano con `python3 -P tools/gen_images.py primo_piano_foresta` (un foglio 3x2 su
fondo trasparente; `primo_piano_<luogo>` per ogni zona e per le tane). Tutti i 26 dipinti hanno i loro strati.
Dentro gli strati vivono animali e insetti (`scripts/arena_fauna.gd`, specie e comportamenti in `ZONES` e
`SPECIES` in cima al file): in foresta un cervo che bruca e scappa, passeri e farfalle; in palude un airone,
libellule e rane; tra le rovine corvi e farfalle; in montagna un'aquila e uno stambecco; all'osservatorio corvi
e pipistrelli; nelle tane pipistrelli e topi. Cervo e airone usano i dipinti della mappa, gli altri sono in
`assets/backgrounds/<zona>/fauna/` (le tane in `_tane/fauna/`), fatti con `python3 -P tools/gen_images.py
fauna_arena_<zona>`. Nei luoghi bui (le tane, e i dipinti con luce media sotto `DARK` in `arena_view.gd`)
negli angoli più scuri si accendono ogni tanto coppie di occhietti rossi, gialli o arancio che sbattono le
palpebre e poi spariscono. Sul pavimento crescono ciuffi d'erba, felci, canne, fiori o funghi (`scripts/arena_ground.gd`, immagini in
`assets/backgrounds/<zona>/erba/`, le tane in `_tane/erba/`, fatte con `python3 -P tools/gen_images.py
erba_arena_<zona>`): ondeggiano al vento, si piegano quando un combattente passa loro accanto alla stessa profondità, si schiacciano sotto lo stivale e
poi si rialzano oscillando; la base sfuma nel terreno con un'ombra morbida e sono disegnati sfocati come il dipinto; stanno tra i combattenti ordinati per profondità, quindi chi è più avanti ci cammina davanti.
Ogni tanto una foglia secca (`foglia_*.png`) rotola sul pavimento. Dove crescono lo decide `erba.json` accanto al `full.png` del dipinto, se c'è
(`{"foglie": false, "ciuffi": [{"pezzo": "fungo_bianchi", "x": 290, "y": 468, "h": 32, "flip": true}]}`:
x e y sono la radice in pixel dello schermo a camera ferma, il pavimento va da y 480 al bordo; per
provare `UI_CAM_X=0`); senza, sono sparsi a caso col seme del luogo. Ce l'hanno tutti i 26 dipinti: `rovine/1` e
`tana_rovine/1` messi a mano, gli altri proposti da `python3 -P tools/erba_posti.py <luogo> --preview erba.jpg`
(base di muri, colonne e cespugli, fessure della pietra, angoli davanti; funghi solo vicino alle pareti
delle tane) e poi corretti guardando l'anteprima; `--force` rifà un file che c'è già. Davanti alla camera, sopra i combattenti, ogni tanto passa qualcosa di piccolo e sfocato
(`scripts/arena_drift.gd`, elenco `ZONES`): foglie che cadono girando, farfalle, libellule in palude,
fiocchi di neve grossi in montagna, polvere nella luce, pipistrelli nelle tane e all'osservatorio; uno ogni
3,5-8 secondi, al massimo tre insieme, e
svaniscono quando passano sopra un combattente o vicino alle barre in alto. `UI_CAM_X=-80` (fino a ±80) tiene ferma la camera spostata, per vedere il parallax
negli screenshot.

Cavalieri: un solo dipinto (più spada e scudo) su sfondo verde in `art_src/`, poi

```bash
python3 -P tools/chroma_key.py art_src/knight/knight_green.webp art_src/knight/knight.png
python3 -P tools/cut_knight.py --preview pezzi.png
godot --path . -s tests/pose_sheet.gd -- pose.png
```

`cut_knight.py` lo divide in pezzi (testa, busto, mantello, braccio, gambe) e crea le 4 varianti
di colore; `knight_view.gd` li anima su uno scheletro. Se cambi il dipinto vanno rimisurate le
coordinate dei poligoni in cima a `cut_knight.py`.

Animazioni a fotogrammi (quelle usate ora, in `assets/characters/knight_sprites/<azione>/`):
clip Sora su sfondo verde, poi

```bash
python3 -P tools/video_to_sprites.py clip.mp4 --preview foglio.png          # guarda i fotogrammi
python3 -P tools/video_to_sprites.py clip.mp4 --name guardia --fps 12       # esporta
python3 -P tools/video_to_sprites.py crollo.gif --name crollo --fps 16 --start 0.4 --height 265
python3 -P tools/behead_frames.py crollo    # copia senza testa -> crollo_decapitato
```

`--height` serve per le clip che partono già in ginocchio, così hanno la stessa scala delle altre.
`behead_frames.py` segue la testa (elmo e pennacchio) fotogramma per fotogramma e la cancella:
è il corpo che crolla dopo l'esecuzione. Col cavaliere Robusto la testa si gira a faccia in giù e il
tracciamento la perde: lì si usa `tools/arte/knight/robusto/decapita.py` (testa segnata a mano). Ricette
del set in `docs/prompt/knight/robusto/clip.prompt.md`.

## Architettura di rete

- **Server autoritativo**: i client mandano solo input (movimento, parata tenuta, contatori di
  attacco/schivata); il server simula tutto a 60 Hz in `ArenaSim` e invia snapshot a 30 Hz più
  eventi affidabili (colpo, parata, morte, round).
- **Interpolazione**: gli avversari sono mostrati 100 ms nel passato, interpolati tra due snapshot;
  il proprio cavaliere usa l'ultimo snapshot.
- **Game feel solo lato client**: shake della camera, hit-stop visivo (non rallenta la
  simulazione), sangue che macchia il terreno, scintille.
- Fino a 4 cavalieri per arena; chi entra dopo guarda e subentra quando si libera un posto.

| File | Ruolo |
|---|---|
| `scripts/fighter_sim.gd` | Regole e stato di un cavaliere (logica pura, numeri di bilanciamento) |
| `scripts/arena_sim.gd` | Simulazione dell'arena: colpi, parate, round |
| `scripts/game.gd` | Rete (tutti gli `@rpc`), interpolazione, eventi → effetti |
| `scripts/main.gd` | Menu, host/join, input map, opzioni CLI |
| `scripts/knight_view.gd`, `arena_view.gd`, `ink.gd` | Grafica disegnata a mano (contorni a inchiostro con "line boil") |
| `scripts/effects.gd`, `hud.gd`, `bot_brain.gd` | Effetti, interfaccia, bot |

## Test

```bash
godot --headless --path . -s tests/test_combat.gd
```

Prova di rete headless (server + 2 bot):

```bash
godot --headless --path . -- --server --quit-after 20 &
godot --headless --path . -- --join 127.0.0.1 --bot --lag 150 --quit-after 15 &
godot --headless --path . -- --join 127.0.0.1 --bot --quit-after 15
```

## Prossimi passi

1. Giocarlo davvero con latenza 0 / 100 / 200 ms e ritarare i tempi in `fighter_sim.gd`.
2. Predizione lato client del proprio movimento (se a 150+ ms il personaggio sembra "pesante").
3. Lobby con codice stanza, poi la mappa a turni sincronizzata.

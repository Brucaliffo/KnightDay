# Da sistemare

Cose note che non bloccano il gioco. Quando una è risolta, toglila da qui.

## Importanti

### Testi da riscrivere con la propria voce

Su Reddit, dopo il trailer, più persone hanno riconosciuto i testi come scritti dall'IA: lineette lunghe "—",
frasi a effetto, giri tipici. Questo allontana i giocatori. Vanno rivisti tutti insieme, riscritti da Danilo con
parole sue (senza rileggere prima la versione dell'IA, per non copiarne i tic); l'IA al massimo corregge gli errori
o traduce alla lettera.

- [ ] cartelli del trailer (`docs/trailer_vigilans.md`)
- [ ] prologo e finale (`scripts/prologo_testi.gd`, `art_src/finale/sceneggiatura.md`)
- [ ] racconto dell'oste e lore (`scripts/oste_lore.gd`, `docs/KnightDay_Lore.md`)
- [ ] testi del gioco: menu, oggetti, mostri, mercanti (italiano nel codice, inglese in `assets/lingue/en.json`, 933 voci)
- [ ] pagine itch, Steam e YouTube (`docs/itch_pagina.md`, `docs/changelog_itch.md`, `docs/youtube/`)

## Minori

### Prestazioni

- **Texture non compresse.** Senza perdere nulla dell'immagine i fotogrammi sono già ritagliati al
  personaggio, senza mipmap (nessuno è disegnato sotto metà grandezza) e il finish di un mostro si carica
  solo quando il cavaliere cade in ginocchio (`scripts/sprite_knight_view.gd`): il troll passa da circa
  430 MB a 170 (320 durante un finish). Si scende ancora solo con texture compresse in VRAM, con una
  leggera perdita di qualità: per ora no.

## Idee per dopo

- **Sguainare la spada vicino a una tana.** Sulla mappa il cavaliere cammina con la spada nel fodero
  (`camminata_citta`); avvicinandosi a una tana, quando parte il verso del mostro, potrebbe sguainarla e
  passare alla camminata armata di lato (`camminata`). Serve una clip breve dell'estrazione (circa 30 crediti).

## Lingue (italiano e inglese)

Come funziona (`scripts/lingua.gd`):
- il testo italiano scritto nel codice fa da chiave;
- `assets/lingue/en.json` lo traduce;
- `python3 -I tools/testi.py . --report` raccoglie i testi, tiene le traduzioni già fatte ed elenca quelle mancanti;
- `tests/test_lingua.gd` controlla che ogni traduzione abbia gli stessi `%s` / `%d`.

La lingua si sceglie in Opzioni, dal menu iniziale e dal menu in partita. La prima volta segue la lingua del sistema
(inglese se non è italiano). In partita con altri il menu non mette in pausa: ognuno vede la sua lingua, perché in rete
viaggiano solo le chiavi italiane.

- **Fatto:** tutto il gioco è in inglese (789 testi): menu, scontro, zaino e bottino, mappa e avvisi, città e
  mercanti, dadi, oggetti e mostri, racconto dell'oste. I testi disegnati a mano si ridisegnano a ogni frame, quindi
  il cambio di lingua si vede subito.
- **Quando si aggiunge un testo:** scriverlo in italiano, passarlo da `tr()` (o `Lingua.t()`) prima di `%`, poi
  `python3 -I tools/testi.py . --report` e aggiungere l'inglese in `assets/lingue/en.json`. Un testo mancante resta in italiano.
- **Da provare giocando:** che le frasi inglesi più lunghe stiano nei riquadri (righe in fondo alle botteghe; il fumetto dipinto dei mercanti rimpicciolisce da solo il testo lungo fino a 14 punti).
- **Immagini con scritte** (logo, cartelli): da controllare se ce ne sono in italiano.

## Suoni da fare

Negli scontri si sentono il cavaliere e tutti i 12 mostri (`scripts/monster_voice.gd`, suoni da Sonniss); il menu ha la musica e la
mappa l'ambiente di ogni zona; la città la piazza e i negozi. Gli effetti che mancavano sono fatti con ElevenLabs
(`tools/suoni_elevenlabs.py`, prompt in `docs/suoni_candidati.md`) e collegati; da sentire giocando: volumi e giunture dei loop.

### Fatti con ElevenLabs (da sentire in gioco)
- **Mappa** (`scripts/map_sounds.gd`): passi e zoccoli mentre ci si muove, nitrito quando si monta a cavallo, un suono
  quando si prende un Sigillo, la rinascita dopo una sconfitta, la vita del castello vicino ai quattro castelli, e ogni
  tanto un verso sparso della zona (picchio, aquila, sassi, sciacallo, rane). Passi e zoccoli cambiano col terreno
  (fango, pietra, foglie, neve); la spada sguainata quando parte uno scontro; vicino a una tana si sente il suo mostro,
  più forte man mano che ci si avvicina.
- **Scontri**: il corno quando finisce il conto alla rovescia; la parata sullo scudo (lo spadone para di lama);
  fendente e colpo propri di ascia, mazza e spadone; la schivata, la guardia rotta; il tamburo nel conto alla rovescia.
- **Interfaccia** (`scripts/ui_sound.gd`): zaino, pozione, conferma (comprato, stanza, venduto), indossa, errore;
  scrigno e oggetti presi e posati nel bottino; pagina del diario; menu (scorri e scegli).
- **Città**: la porta della bottega; il saluto a voce di armaiolo, maniscalco, pozionista, locanda e taverna
  (3 a testa, in italiano e in inglese).
- **Finale**: macina e vento rifatti; torce sotto i quadri; passo tra i Sigilli, luce che cresce tenendo premuto, Sigillo preso.

### Ancora da fare
- **Musiche**: fatte con Suno e collegate (`scripts/music.gd`, `tools/musica.py`, vedi `docs/musiche_suno.md`). Da sentire in gioco: volumi e giunture dei loop.

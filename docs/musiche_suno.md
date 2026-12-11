# Musiche da fare con Suno

Tutte le musiche del gioco, una scheda per brano, pronte da copiare in Suno. I testi per Suno sono
in inglese (li capisce meglio); il resto è in italiano.

## Nel gioco

I brani scaricati stanno in `art_src/suoni/suno/<cartella>/` (WAV). `python3 tools/musica.py` li
porta tutti allo stesso volume (-18 LUFS), taglia per ogni brano il loop tra i due punti che si
somigliano di più (via intro e finale di Suno, giunta con dissolvenza di 0,75 s) e scrive
`assets/audio/musica/<nome>.ogg`; i tagli scelti sono in `assets/audio/musica/musica.json`.
Per rifarne uno: `python3 tools/musica.py castello`.

Chi suona cosa (`scripts/music.gd`, sul bus Musica): lo scontro (la zona dei mostri, la tana
profonda, il duello; vittoria e sconfitta alla fine) sopra la città (taverna, cortile del castello)
sopra la mappa (la zona inquadrata, l'Osservatorio da vicino; più bassa in piazza). Il menu ha la
sua (`menus.gd`). *Vigilans* è solo per il trailer.

## Prima di cominciare

- **Abbonati prima di generare.** I diritti commerciali valgono solo per i brani fatti con un piano
  a pagamento attivo; quelli fatti da gratis restano non commerciali anche dopo. Salva la ricevuta.
- **Mai nomi di artisti, film o videogiochi** nei campi: solo strumenti, tempo e atmosfera.
- **Su Steam** le musiche vanno dichiarate come generate con l'IA, come le immagini.

## Impostazioni uguali per tutti i brani

| Campo di Suno | Valore |
|---|---|
| Modalità | **Custom** (non Simple) |
| Modello | l'ultimo disponibile nel menu |
| **Instrumental** | **attivo** (nessuna voce) |
| Weirdness | 35-40% (risultati coerenti; alzalo a 50% se escono tutti uguali) |
| Style Influence | 70% (segue bene lo stile scritto; abbassalo se suonano rigidi) |
| Exclude styles | quello della scheda; se manca usa l'esclusione base qui sotto |

**Esclusione base** (campo *Exclude*, in Advanced Options):

```
vocals, singing, lyrics, rap, choir, electric guitar, synthesizer, drum machine, EDM, pop, rock drum kit, piano ballad, cinematic trailer braams
```

**Il campo Lyrics.** Con Instrumental attivo a volte sparisce. Se c'è, incolla la *Struttura* della
scheda: sono solo indicazioni tra parentesi quadre, senza parole, e aiutano a non avere finali
sfumati.

## Come generare e scaricare

1. Genera almeno 4 versioni per brano (ogni generazione ne dà 2) e tieni le 2 migliori.
2. Ascoltale **sopra il gioco**: la musica non deve coprire i colpi e le voci. Se è troppo piena,
   rigenera aggiungendo *sparse arrangement* agli stili.
3. Scarica in **WAV** se il piano lo permette, altrimenti MP3.
4. Mettili in `art_src/suoni/suno/<nome del file>/` (cartella non salvata su GitHub). Taglio, loop
   e conversione in `.ogg` li faccio io: le versioni finali vanno in `assets/audio/musica/`.

Non serve che finiscano bene: i brani che girano in loop li taglio io nel punto giusto. Serve che
**il ritmo resti uguale dall'inizio alla fine** e che **non sfumino**.

## Riassunto

| # | File | Dove suona | Durata | Loop |
|---|---|---|---|---|
| 1 | `mappa_palude` | mappa, Palude | 2-3 min | sì |
| 2 | `mappa_rovine` | mappa, Rovine | 2-3 min | sì |
| 3 | `mappa_foresta` | mappa, Foresta | 2-3 min | sì |
| 4 | `mappa_monti` | mappa, Monti | 2-3 min | sì |
| 5 | `scontro_palude` | tane della Palude | 2-3 min | sì |
| 6 | `scontro_rovine` | tane delle Rovine | 2-3 min | sì |
| 7 | `scontro_foresta` | tane della Foresta | 2-3 min | sì |
| 8 | `scontro_monti` | tane dei Monti | 2-3 min | sì |
| 9 | `scontro_tana_profonda` | tane di livello 3, tutte le zone | 2-3 min | sì |
| 10 | `duello` | cavaliere contro cavaliere | 2-3 min | sì |
| 11 | `vittoria` | fine scontro vinto | 5-10 s | no |
| 12 | `sconfitta` | fine scontro perso / in ginocchio | 5-10 s | no |
| 13 | `taverna` | taverna con i dadi | 2-3 min | sì |
| 14 | `castello` | cortile del proprio castello | 2-3 min | sì |
| 15 | `osservatorio` | vicino all'Osservatorio, finale | 2-3 min | sì |
| 19 | `Un altro giorno` | teaser narrativo (solo video) | 2 min | no |
| 20 | `Vigilat` | video delle 24 arene (solo video) | 4:45 | no |

Per il trailer c'è una scheda a parte, con le voci (17); per il teaser narrativo la 19; per il video delle arene la 20, anche lei con le voci.

Il menu ha già la sua musica (`assets/audio/menu.ogg`). Se vuoi un tema del gioco tutto fatto con
Suno c'è una scheda in più in fondo (16).

**Il suono del gioco**, in comune a tutte le schede: medioevo italiano cupo, strumenti antichi
veri (liuto, ghironda, viella, ciaramella, flauto dolce, tamburi a cornice, campane), archi bassi
e corni per il peso, niente suoni moderni. Ogni zona ha un suo colore:

- **Palude**: lenta, umida, droni bassi, fiati scuri, gocce e acqua; immobile e marcia.
- **Rovine**: malinconica, eco, salterio e arpa, campane lontane; un ricordo che si ripete.
- **Foresta**: viva e minacciosa, flauti, liuto, tamburi a cornice in 6/8; troppa vita.
- **Monti**: fredda e austera, corni bassi, tamburi profondi, archi in ostinato; vento e pietra.

---

## Mappa

Musica calma per girare la mappa. Deve stare **sotto** l'ambiente di zona che già si sente
(`assets/audio/mappa/`): poche note, tanto spazio, nessun picco.

### 1. Mappa · Palude

- **Title:** `Ciò che affonda, attende`
- **Styles:**
  ```
  dark medieval ambient, slow 60 BPM, D phrygian, low bowed drone, viella, distant ciaramella shawm, deep frame drum heartbeat, bowed psaltery, murky reverb, fog and stagnant water, eerie but calm, sparse arrangement, steady from start to end, no fade out, instrumental game exploration loop
  ```
- **Exclude:** esclusione base + `bright, major key, upbeat`
- **Struttura:**
  ```
  [Intro: low drone]
  [Instrumental: shawm melody, very sparse]
  [Instrumental: drone and heartbeat drum]
  [Instrumental: shawm melody returns]
  [End]
  ```

### 2. Mappa · Rovine

- **Title:** `La pietra ricorda`
- **Styles:**
  ```
  melancholic medieval ambient, slow 70 BPM, A dorian, hammered dulcimer, medieval harp, lonely viella melody, distant church bells, soft low strings pad, cavernous stone reverb, broken ancient city, memory and loss, sparse arrangement, steady from start to end, no fade out, instrumental game exploration loop
  ```
- **Exclude:** esclusione base + `upbeat, heroic`
- **Struttura:**
  ```
  [Intro: distant bell and harp]
  [Instrumental: dulcimer theme]
  [Instrumental: viella answers the theme]
  [Instrumental: harp and bell, quiet]
  [End]
  ```

### 3. Mappa · Foresta

- **Title:** `Il sangue non dimentica`
- **Styles:**
  ```
  dark medieval forest ambient, slow 64 BPM, free and unsteady pulse, E phrygian, low wooden flute playing broken uneasy phrases, detuned hurdy-gurdy drone, sparse plucked lute in minor, bowed cello harmonics, creaking wood and slow distant frame drum, oppressive overgrown forest, something watching between the trees, unsettling and heavy, no melody resolves, sparse arrangement, steady from start to end, no fade out, instrumental game exploration loop
  ```
- **Exclude:** esclusione base + `happy, cheerful, joyful, uplifting, whimsical, fairy tale, folk dance, celtic jig, major key, tambourine, bright flute`
- **Struttura:**
  ```
  [Intro: detuned drone and creaking wood]
  [Instrumental: low flute, broken phrases]
  [Instrumental: lute and cello harmonics, very sparse]
  [Instrumental: distant drum, low flute returns]
  [End]
  ```
- Prima versione scartata: col flauto dolce, il tamburello e il 6/8 usciva troppo allegra. Se è ancora
  troppo luminosa, alza Style Influence a 80% e aggiungi `horror ambient` agli stili.

### 4. Mappa · Monti

- **Title:** `Sopra ogni tempesta`
- **Styles:**
  ```
  austere medieval ambient, 66 BPM, C minor, low French horn calls, deep timpani rolls far away, cello ostinato, cold airy flute, wide mountain reverb, wind and stone, solemn and lonely, sparse arrangement, steady from start to end, no fade out, instrumental game exploration loop
  ```
- **Exclude:** esclusione base + `epic trailer, upbeat`
- **Struttura:**
  ```
  [Intro: distant horn call]
  [Instrumental: cello ostinato and flute]
  [Instrumental: horns answer, timpani far away]
  [Instrumental: flute alone over cello]
  [End]
  ```

---

## Scontri nelle tane

Musica da combattimento: ritmo deciso ma **spazio per i suoni dei colpi** (niente piatti forti,
niente bassi che coprono le grida). Ogni zona riprende gli strumenti della sua mappa.

### 5. Scontro · Palude

- **Title:** `Annegati`
- **Styles:**
  ```
  dark medieval battle music, 120 BPM, D phrygian, pounding low frame drums and tom ostinato, aggressive ciaramella shawm riffs, bowed bass drone, viella stabs, swampy murky reverb, menacing and relentless, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, dubstep, metal`
- **Struttura:**
  ```
  [Intro: drums]
  [Instrumental: shawm riff over drums]
  [Instrumental: drone break, drums continue]
  [Instrumental: shawm riff, full]
  [End]
  ```

### 6. Scontro · Rovine

- **Title:** `Ossa e colonne`
- **Styles:**
  ```
  tense medieval battle music, 132 BPM, A dorian, fast hammered dulcimer ostinato, war drums, plucked harp runs, viella and low strings staccato, clanging bell accents, echoing stone hall reverb, haunted and driving, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, metal`
- **Struttura:**
  ```
  [Intro: dulcimer ostinato]
  [Instrumental: drums and strings enter]
  [Instrumental: bell accents, tension]
  [Instrumental: full ostinato]
  [End]
  ```

### 7. Scontro · Foresta

- **Title:** `Corna e spine`
- **Styles:**
  ```
  wild medieval battle music, 140 BPM, 6/8 driving rhythm, E aeolian, fierce hurdy-gurdy melody, fast lute strumming, frame drums and tambourine, shrill recorder, galloping low strings, primal and feral, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game combat loop
  ```
- **Exclude:** esclusione base + `happy celtic jig, metal`
- **Struttura:**
  ```
  [Intro: frame drums gallop]
  [Instrumental: hurdy-gurdy melody]
  [Instrumental: recorder and lute answer]
  [Instrumental: hurdy-gurdy melody, full]
  [End]
  ```

### 8. Scontro · Monti

- **Title:** `Il martello del Troll`
- **Styles:**
  ```
  heavy medieval battle music, 112 BPM, C minor, huge slow war drums, low brass and horn blasts, cello and double bass ostinato, anvil-like metal hits, cold wind texture, crushing and massive, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, metal, epic trailer`
- **Struttura:**
  ```
  [Intro: war drums]
  [Instrumental: horn blasts over ostinato]
  [Instrumental: anvil hits break]
  [Instrumental: full horns and drums]
  [End]
  ```

### 9. Scontro · Tana profonda (livello 3, tutte le zone)

Per i mostri più forti (Melmoide, Cavaliere caduto, Cornuto, Guardiano): più grande e più cupa,
ma senza strumenti di una sola zona.

- **Title:** `Il Custode guarda`
- **Styles:**
  ```
  dark medieval boss battle music, 126 BPM, D minor, massive frame drums and timpani, low brass, driving cello and viella ostinato, hurdy-gurdy drone, tolling bell, cathedral reverb, dread and doom, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game boss combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, metal, dubstep`
- **Struttura:**
  ```
  [Intro: tolling bell and drone]
  [Instrumental: drums and ostinato]
  [Instrumental: brass theme]
  [Instrumental: bell and drums break]
  [Instrumental: brass theme, full]
  [End]
  ```

### 10. Duello tra cavalieri

Due cavalieri dei casati: meno mostruosa, più nobile, come un torneo finito male.

- **Title:** `Cugini`
- **Styles:**
  ```
  noble medieval duel music, 128 BPM, G minor, martial snare and tabor drums, bold shawm and sackbut fanfare phrases, lute and viella counter-melody, low strings ostinato, proud and dangerous, tournament turned deadly, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, metal`
- **Struttura:**
  ```
  [Intro: tabor drums]
  [Instrumental: fanfare phrase]
  [Instrumental: lute and viella counter-melody]
  [Instrumental: fanfare, full]
  [End]
  ```

---

## Fine scontro

Due temi brevi. Suno fa brani lunghi: va benissimo, prendo io i primi secondi giusti. Conta che
**l'attacco sia subito forte** e che dica chiaramente "hai vinto" o "hai perso".

### 11. Vittoria

- **Title:** `La tana è tua`
- **Styles:**
  ```
  short medieval victory fanfare, 100 BPM, D major, triumphant sackbut and shawm fanfare, timpani roll and hit, bright lute strum, tolling bell, proud and relieved, starts immediately at full strength, short piece, instrumental game victory stinger
  ```
- **Exclude:** esclusione base + `long intro, ambient`
- **Struttura:**
  ```
  [Intro: fanfare, immediately]
  [Instrumental: timpani hit and bell]
  [End]
  ```

### 12. Sconfitta

- **Title:** `In ginocchio`
- **Styles:**
  ```
  short medieval defeat theme, 60 BPM, D minor, falling cello line, single low bell toll, hurdy-gurdy drone fading in pitch, sorrowful and heavy, starts immediately, short piece, instrumental game defeat stinger
  ```
- **Exclude:** esclusione base + `long intro, hopeful`
- **Struttura:**
  ```
  [Intro: bell toll, immediately]
  [Instrumental: falling cello line]
  [End]
  ```

---

## Città, castello e Osservatorio

### 13. Taverna

Sotto le chiacchiere dell'oste e i dadi: allegra ma un po' losca. Si sente con i suoni della
taverna che già ci sono (`assets/audio/citta/taverna.ogg`), quindi leggera.

- **Title:** `Il Giudizio del Custode`
- **Styles:**
  ```
  medieval tavern music, 96 BPM, 3/4 time, A minor, lively lute and viella dance, tambourine and small frame drum, recorder ornaments, a little sly and smoky, warm close room, light arrangement, steady from start to end, no fade out, instrumental game background loop
  ```
- **Exclude:** esclusione base + `celtic jig, pirate`
- **Struttura:**
  ```
  [Intro: lute]
  [Instrumental: viella dance tune]
  [Instrumental: recorder ornaments]
  [Instrumental: dance tune again]
  [End]
  ```

### 14. Castello

Il cortile del proprio castello: casa, un po' di respiro tra un viaggio e l'altro.

- **Title:** `Il tuo castello`
- **Styles:**
  ```
  calm medieval castle courtyard music, 76 BPM, F major with modal minor shading, lute and medieval harp, soft viella melody, gentle tabor drum, distant horn call, warm stone hall, safe but watchful, sparse arrangement, steady from start to end, no fade out, instrumental game background loop
  ```
- **Exclude:** esclusione base + `epic, upbeat`
- **Struttura:**
  ```
  [Intro: harp]
  [Instrumental: viella melody over lute]
  [Instrumental: distant horn, quiet]
  [Instrumental: melody again]
  [End]
  ```

### 15. Osservatorio

La luce dorata al centro della mappa e il finale con i quattro Sigilli: qualcosa di antico e non
umano che guarda. Nessuna melodia "eroica".

- **Title:** `Il Vegliante`
- **Styles:**
  ```
  ethereal ancient ambient, very slow 50 BPM, suspended harmony, glass harmonica, celesta and bowed crystal tones, deep sub drone, faint shimmering bells, golden light, vast circular hall, curious and inhuman, awe and unease, sparse arrangement, steady from start to end, no fade out, instrumental game ambient loop
  ```
- **Exclude:** esclusione base + `drums, heroic, upbeat`
- **Struttura:**
  ```
  [Intro: sub drone]
  [Instrumental: glass harmonica tones]
  [Instrumental: bells shimmer, very quiet]
  [Instrumental: glass harmonica returns]
  [End]
  ```

---

### 16. (Facoltativo) Tema del menu

Solo se vuoi sostituire la musica del menu con un tema fatto con Suno, che poi riprendo nelle altre.

- **Title:** `KnightDay`
- **Styles:**
  ```
  dark medieval main theme, 84 BPM, D minor, solemn hurdy-gurdy and viella melody, lute arpeggios, low strings, deep frame drums building slowly, distant bell, the kingdom of Valdombra broken in four, mysterious and grand, steady from start to end, no fade out, instrumental game title theme loop
  ```
- **Exclude:** esclusione base + `epic trailer, upbeat`
- **Struttura:**
  ```
  [Intro: bell and drone]
  [Instrumental: main melody, hurdy-gurdy]
  [Instrumental: drums build, strings]
  [Instrumental: main melody, full]
  [End]
  ```

---

## Trailer

### 17. Trailer: coro e tamburi

Per il trailer: parte piano e solenne, poi esplode quando arrivano i combattimenti e le finish. Coro di
voci bianche e coro pieno che scandiscono in latino, tamburi da guerra: roba da stadio. Il testo è
**nostro** (latino scritto apposta, parole del gioco): niente frasi o melodie di brani famosi, e nessun
nome di compositore o di opera nei campi.

Questa scheda è l'unica **con le voci**: Instrumental **spento**, il testo va nel campo Lyrics.

| Campo | Valore |
|---|---|
| Instrumental | **spento** |
| Duration (Advanced, se c'è) | Custom, 1:30 (il trailer di prima durava 49 s: si taglia al montaggio) |
| Weirdness | 30% |
| Style Influence | 80% |

- **Title:** `Vigilans`
- **Styles:**
  ```
  epic dark orchestral trailer music, huge mixed choir and children's boy choir chanting in Latin, staccato rhythmic choral chant, starts quiet and solemn at 70 BPM with low drone and whispered choir, then builds and explodes into a relentless 140 BPM climax, pounding war drums and taiko, stomping floor drums, low brass blasts, driving string ostinato, hurdy-gurdy, tolling bells, stadium anthem energy, overwhelming, triumphant and terrifying, medieval dark fantasy, big ending hit
  ```
- **Exclude:**
  ```
  pop, rock, electric guitar, synthesizer, EDM, dubstep, rap, solo pop singer, english lyrics, autotune, soft ballad
  ```
- **Lyrics** (latino nostro; tra parentesi la traduzione, da **non** incollare):
  ```
  [Intro: low drone, whispered choir]
  Vigilat, vigilat
  lux in tenebris
  Vigilat, vigilat

  [Verse 1: solemn male choir, quiet]
  Quattuor sigilla
  regnum fractum iacet
  rex qui non moritur
  in umbra tacet

  [Build: children's choir, drums rising]
  Surge, eques, surge
  sanguis non obliviscitur
  Surge, eques, surge
  ferrum iudicabit

  [Chorus: full choir and children's choir, explosive, war drums]
  Vigilans! Vigilans!
  Custos videt omnia
  Mors et vita, memoria
  dominium, aeternitas!

  [Break: drums only, choir shouting]
  Sanguis! Ferrum! Gloria!
  Sanguis! Ferrum! Gloria!

  [Final Chorus: everything, faster, stadium chant]
  Vigilans! Vigilans!
  nemo canit fugientes
  Mors et vita, memoria
  dominium, aeternitas!

  [Outro: one huge hit, then silence]
  Vigilat
  [End]
  ```
  Traduzione: *Veglia, veglia / luce nelle tenebre. Quattro sigilli / il regno giace spezzato / il re che non
  muore / tace nell'ombra. Alzati, cavaliere / il sangue non dimentica / il ferro giudicherà. Il Vegliante! /
  il Custode vede tutto / morte e vita, memoria / dominio, eternità. Sangue! Ferro! Gloria! / nessuno canta chi
  fugge.*

**Come usarla nel trailer:** la parte piano (Intro e Verse) va sotto le immagini del regno e della mappa;
**Build** quando compaiono i mostri; **Chorus** e **Break** sotto i combattimenti; **Final Chorus** sulle
finish; l'ultimo colpo sul logo. Al montaggio si sposta l'inizio del Chorus sul primo colpo vero.

**Se esce troppo morbida:** aggiungi `aggressive, percussive, chanting, marching` agli stili. **Se il coro
canta in inglese o inventa parole:** rigenera; se succede spesso, aggiungi `Latin lyrics only` agli stili.

### 18. Il Testimone (lo scontro sulla soglia dell'Osservatorio)

L'ultimo scontro, contro il servitore del Vegliante: la potenza di `Il Custode guarda` con dentro il
suono dell'Osservatorio (`Il Vegliante`), così si sente che la porta è vicina. Lento e solenne all'inizio di
ogni giro, poi incalzante; niente melodia eroica, il cavaliere qui è piccolo.

- **Title:** `Il Testimone`
- **Styles:**
  ```
  dark ancient final boss battle music, 132 BPM, C minor, massive taiko and timpani, low brass and contrabassoon, driving cello ostinato, glass harmonica and celesta motif over the drums, wordless deep male choir, deep sub drone, tolling bell, vast stone hall reverb, inhuman and solemn, dread and awe, mid-range kept clear for sound effects, steady intensity from start to end, no fade out, instrumental game final boss combat loop
  ```
- **Exclude:** esclusione base + `crash cymbals, metal, dubstep, heroic, lyrics`
- **Struttura:**
  ```
  [Intro: sub drone and glass harmonica]
  [Instrumental: drums and cello ostinato]
  [Instrumental: low brass theme, choir]
  [Instrumental: glass harmonica and bell break over drums]
  [Instrumental: brass theme and choir, full]
  [End]
  ```
- **File:** `art_src/suoni/suno/scontri/Il Testimone.wav` (poi `python3 tools/musica.py scontro_testimone`).

### 19. Teaser "Un altro giorno"

Per il teaser narrativo (`docs/teaser_un_altro_giorno.md`, montaggio in `art_src/teaser/montaggio/`). È il contrario
di *Vigilans*: niente coro da stadio, niente eroismo. Una routine malinconica che si ripete, con **una campana che
torna a ogni risveglio**, i tamburi che spingono solo sulle morti e sulla lotta, e alla fine la luce dell'Osservatorio.
Strumentale.

Suno non rispetta i secondi: chiedigli i blocchi nell'ordine giusto, poi li taglio e li incollo io sui punti del
montaggio (i due silenzi di colpo li faccio io). Meglio un brano un po' più lungo del video che uno più corto.

| Campo | Valore |
|---|---|
| Instrumental | **attivo** |
| Duration (Advanced, se c'è) | Custom, 2:00 (il teaser dura 1:20, il resto serve per scegliere i tagli) |
| Weirdness | 35% |
| Style Influence | 75% |

- **Title:** `Un altro giorno`
- **Styles:**
  ```
  melancholic dark medieval cinematic score, slow 66 BPM building to driving 120 BPM, D minor, solo cello and viella melody, low strings, single tolling church bell that returns again and again, hurdy-gurdy drone, deep frame drums and war drums in the middle sections, sudden stops, weary routine, sorrow and grim resolve, ends with ethereal glass harmonica and shimmering bells over a deep drone, sparse arrangement, instrumental trailer music
  ```
- **Exclude:** esclusione base + `heroic, triumphant, epic choir, crash cymbals, braams, happy, major key`
- **Struttura** (nel campo Lyrics, se c'è):
  ```
  [Intro: marsh at dawn, low drone, one bell toll, solo cello, very sparse]
  [Theme: cello and viella melody, slow and weary, bell]
  [Build: frame drums enter, tempo rising]
  [Instrumental: driving war drums and low strings ostinato, bell accents, relentless]
  [Break: sudden stop, silence, single bell toll, solo cello, sad and slow]
  [Instrumental: war drums return, full strings and hurdy-gurdy, intense]
  [Break: sudden stop, silence]
  [Outro: deep drone, glass harmonica and shimmering bells, slow rise, one final low hit, then silence]
  [End]
  ```
- **File:** `art_src/suoni/suno/trailer/Un altro giorno.wav` (genera almeno 4 versioni, tienine 2).

**Dove va ogni blocco nel montaggio** (tempi di `grezzo_audio.mp4`):

| Tempo | Immagine | Blocco |
|---|---|---|
| 0:00–0:14 | risveglio, la torre | Intro e Theme |
| 0:14–0:32 | le quattro morti | Build e il primo Instrumental; stop secco sul troll |
| 0:32–0:43 | risveglio stanco, crocevia | Break (campana e violoncello), poi quasi solo vento |
| 0:43–1:01 | la lotta, gli altri cavalieri | secondo Instrumental; stop secco su GIORNO 1.346 |
| 1:02–1:20 | si alza, va verso la luce, logo | Outro; il colpo finale sul logo |

**Se esce troppo epica:** togli `war drums` e aggiungi `restrained, intimate`. **Se non si ferma mai:** va bene lo
stesso, gli stop li faccio io in montaggio; tieni la versione con la campana più riconoscibile.

---

### 20. Video delle arene: coro delicato

Per il video delle 24 arene (`riprese/arene_24.mp4`, 4:30): titolo, poi Rovine, Foresta, Monti e Palude, sei scene
ciascuna. Lo stesso mondo di *Vigilans* (voci bianche in latino, campane, ghironda), ma **piano**: niente tamburi,
niente ottoni, niente scansione da stadio. Una ninna nanna sacra che respira lenta e cresce appena verso la fine.
Le parole sono quelle di *Vigilans*, cantate dolci, così è lo stesso inno in un'altra veste. I sottofondi delle
scene restano sotto, più bassi.

Suno non rispetta i secondi: meglio un brano un po' più lungo del video; i blocchi li sposto io al montaggio.

| Campo | Valore |
|---|---|
| Instrumental | **spento** |
| Duration (Advanced, se c'è) | Custom, 4:45 (il video dura 4:30) |
| Weirdness | 30% |
| Style Influence | 80% |

- **Title:** `Vigilat`
- **Styles:**
  ```
  gentle sacred medieval choral music, children's boy choir singing softly in Latin, solo boy soprano, slow 60 BPM, D minor modal, tender and luminous, low string drone, soft hurdy-gurdy drone, distant tolling bells, harp arpeggios, celesta and glass harmonica shimmer, long slow swells, vast cathedral reverb, lullaby-like, calm and sorrowful, dark fantasy, no percussion, grows slightly warmer toward the end, soft fade out
  ```
- **Exclude:**
  ```
  drums, taiko, war drums, percussion, brass, staccato, chanting, epic trailer, aggressive, fast tempo, pop, rock, electric guitar, synthesizer, EDM, english lyrics, autotune, solo pop singer
  ```
- **Lyrics** (le parole di *Vigilans*; tra parentesi la traduzione, da **non** incollare):
  ```
  [Intro: bells and drone, solo boy soprano, very soft]
  Vigilat, vigilat
  lux in tenebris

  [Verse 1: children's choir, hushed]
  Quattuor sigilla
  regnum fractum iacet
  rex qui non moritur
  in umbra tacet

  [Interlude: harp and hurdy-gurdy, no voices]

  [Verse 2: children's choir, gentle]
  Surge, eques, surge
  sanguis non obliviscitur
  Surge, eques, surge
  lux in tenebris

  [Chorus: full children's choir, soft and wide]
  Vigilat, vigilat
  custos videt omnia
  mors et vita, memoria
  dominium, aeternitas

  [Interlude: bells and strings, no voices]

  [Final Chorus: choir a little warmer, still gentle]
  Vigilat, vigilat
  custos videt omnia
  mors et vita, memoria
  dominium, aeternitas

  [Outro: solo boy soprano, fading]
  Vigilat
  lux in tenebris
  [End]
  ```
  Traduzione: *Veglia, veglia / luce nelle tenebre. Quattro sigilli / il regno giace spezzato / il re che non muore /
  tace nell'ombra. Alzati, cavaliere / il sangue non dimentica. Veglia / il Custode vede tutto / morte e vita,
  memoria / dominio, eternità.*

**Come usarla nel video:** l'Intro sotto il titolo e le prime Rovine; i due Verse tra Rovine e Foresta; il primo
Chorus sui Monti; il Final Chorus sulla Palude; l'Outro sull'ultima scena e sul nero.

**Se esce troppo epica o con i tamburi:** rigenera; se succede spesso, aggiungi `a cappella, intimate, restrained`
agli stili. **Se il coro canta in inglese o inventa parole:** aggiungi `Latin lyrics only` agli stili.

---

### Trailer della demo

Per il trailer "come si gioca" della demo su itch.io (`docs/trailer_spiegato.md`). È diversa da *Vigilans*: sotto
i cartelli bisogna riuscire a leggere, quindi tempo regolare, niente coro con le parole e un crescendo più
graduale. Il picco arriva solo alla fine, con Ser Tancredi e il gioco completo. Impostazioni uguali per tutti
(**Instrumental attivo**); scelta `Demo Trailer (1).wav`, 2:38, usata intera (tempi in `docs/trailer_spiegato.md`, "Montaggio sulla musica").

- **Title:** `Demo Trailer`
- **Styles:**
  ```
  dark medieval fantasy instrumental, steady 100 BPM, frame drums and low taiko, hurdy-gurdy and nyckelharpa melody, cello and viola ostinato, low brass, tolling bell, wordless low male choir pads only, starts sparse and builds in clear steps, short pause before the last section, strong final hit then silence
  ```
- **Exclude:**
  ```
  vocals, lyrics, singing, rap, pop, rock, electric guitar, synthesizer, EDM, dubstep, drum machine, piano ballad, cinematic trailer braams, fade out
  ```
- **Lyrics** (solo la struttura, se il campo c'è):
  ```
  [Intro: one hard drum hit, then low drone and bell]
  [Verse 1: sparse, frame drum pulse, hurdy-gurdy melody]
  [Verse 2: add cello ostinato, same tempo]
  [Build: full drums, low brass, driving strings]
  [Chorus: full ensemble, steady and heavy]
  [Break: drums drop out, hurdy-gurdy and strings only]
  [Build: drums return, rising]
  [Pause: one bar of silence]
  [Final Chorus: everything, loudest part]
  [Outro: one big hit, bell ringing out]
  [End]
  ```

**Come usarla nel video** (sezioni di `docs/trailer_spiegato.md`): un colpo secco sull'apertura (0), l'Intro sotto
lo scopo e la mappa (1–2), i due Verse sotto le tane (3), Build e Chorus sotto combattimento, difficoltà e finisher
(4–6), il Break sotto villaggio, zaino e tempesta (7–9), il secondo Build sotto Ser Tancredi (10), la pausa subito
prima del gioco completo e il Final Chorus sotto di esso (11), l'Outro sotto il logo e l'indirizzo della demo (12).

Suno non rispetta i secondi: si sceglie la versione con le parti più chiare e i tagli del trailer si spostano sui
suoi colpi.

---

## Dopo la generazione

Quando i file sono in `art_src/suoni/suno/`, li taglio in loop, li converto in `.ogg` e li collego:

- mappa: la musica della zona dove sei, sopra l'ambiente, con dissolvenza quando cambi zona;
- scontro: la musica della zona della tana (o della tana profonda al livello 3, o del duello);
- vittoria e sconfitta al posto della musica di scontro, quando lo scontro finisce;
- taverna, castello e Osservatorio quando ci entri.

Tutto passa dal cursore **Musica** delle opzioni.

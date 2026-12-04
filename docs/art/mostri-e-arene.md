# Mostri e arene: cosa generare

Dodici mostri (tre per zona, uno per livello) e sette arene nuove. Si procede come per il cavaliere:
**prima un'immagine ferma** del mostro su verde, poi **le clip Sora** partendo da quell'immagine
come riferimento, così il mostro resta uguale in tutte le animazioni.

**Tutti i prompt già pronti da copiare, con le caselle da spuntare: [prompt-completi.md](prompt-completi.md).**

Ordine consigliato: fai **un mostro pilota** (lo Scheletro, liv. 1 Rovine: è il più vicino al
cavaliere), lo provo nel gioco, sistemiamo, poi gli altri.

## 1. I mostri

| Zona | Liv. | Mostro | Com'è | Attacco | Attacco forte (non si para) | Difesa |
|---|---|---|---|---|---|---|
| Palude | 1 | Mantide dei giunchi | mantide gigante su quattro zampe, corpo di canne legate e chitina scura, falci seghettate nere, erbacce morte sul dorso (ha preso il posto della Strega) | falciata a due falci | si impenna e cala le due falci a terra | balzo all'indietro |
| Palude | 2 | Annegato | il Campanaro: cadavere enorme e gonfio, catene nella carne, campana di bronzo incrinata | campanata | campana da sopra la testa a terra | campana alzata davanti |
| Palude | 3 | Melmoide | l'Ossario: gobbo di fango senza testa, fauci di costole, elmi dei cavalieri inghiottiti sulla gobba | pugno | colpo a due mani dall'alto | parata con le braccia di fango incrociate |
| Rovine | 1 | Scheletro | scheletro guerriero con ossa grigio-avorio, elmo aperto arrugginito, cotta di maglia strappata, tabarro rosso, spada intaccata, scudo tondo incrinato | fendente | carica di scudo (la spada resta bassa) | para con lo scudo |
| Rovine | 2 | Spettro | figura in sudario stracciato che fluttua, falce spettrale | falciata | falciata ampia girando su se stesso | scivola indietro |
| Rovine | 3 | Cavaliere caduto | non-morto in armatura nera arrugginita, luce nella visiera, spadone | fendente | colpo caricato dall'alto | para con lo spadone |
| Foresta | 1 | Spinoso | creatura curva fatta di rovi e rami secchi, artigli di spine | graffio di spine | si arrotola e rotola addosso | salto indietro |
| Foresta | 2 | Lupo mannaro | uomo-lupo in piedi, pelo nero arruffato, stracci addosso | artigliata | balzo addosso a fauci aperte | salto indietro |
| Foresta | 3 | Cornuto del bosco | gigante di legno e muschio, testa di teschio di cervo con grandi corna | colpo di braccio-tronco | carica a corna basse | para con le braccia di legno |
| Monti | 1 | Orco | bruto dalla pelle grigia, pellicce, clava | clavata | clavata dall'alto | parata con la clava di traverso |
| Monti | 2 | Troll | gigante muschioso e lento, masso come arma | colpo di masso | pestone che fa tremare il suolo | parata col masso davanti al petto |
| Monti | 3 | Guardiano di pietra | statua-golem con rune color ambra | pugno di pietra | pugno a terra a due mani | braccia incrociate |

Nel gioco ogni mostro avrà i suoi numeri (velocità, portata, grandezza); punti vita e danni
crescono col livello come ora.

### Clip per ogni mostro

| Clip | Serve per | Note |
|---|---|---|
| `guardia` | fermo | ciclo continuo |
| `camminata` | movimento | ciclo continuo, sul posto |
| `attacco` | colpo normale | caricamento, colpo, ritorno in guardia |
| `attacco_forte` | colpo caricato | caricamento lungo e ben visibile |
| `colpito` | quando viene colpito | breve |
| `morte` | sconfitto | finisce a terra, fermo |
| `difesa` | solo se la tabella la prevede | parata o schivata |

Sono 6–7 clip per mostro. Le grandezze diverse (cornuto del bosco, troll, melmoide più grandi) le sistemo io:
tu tieni solo **tutto il corpo nell'inquadratura**, con spazio sopra.

## 2. Prompt

### Immagine ferma (una per mostro, 1:1 o 2:3)

```text
Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody lighting,
painterly brush strokes, consistent with a grim knightly game.
Full body side view of {MOSTRO}, facing right, standing in a fighting stance, whole body visible
with margin around it. Flat solid pure green background (#00FF00), no shadow on the background,
no green on the creature, no text.
```

`{MOSTRO}` per ognuno (in inglese, rende meglio):

- **Mantide dei giunchi** (al posto della Strega delle torbe): prompt in `docs/prompt/mostri/mantide/clip.prompt.md`, proposte in `art_src/mostri/mantide/proposte/`
- **Annegato**: rifatto, prompt in `docs/prompt/mostri/annegato/proposte/prompt.md` e `docs/prompt/mostri/annegato/clip.prompt.md`
- **Melmoide**: `a hulking creature made of dark brown swamp mud, twice the height of a man, roots, pebbles and old bones stuck in its body, heavy long arms, two dim amber eyes`
- **Scheletro**: rifatto con Kling 4.0 (prima erano GIF di Sora), prompt in `docs/prompt/mostri/scheletro/clip.prompt.md`, proposte in `art_src/mostri/scheletro/proposte/`
- **Spettro**: `a ghostly figure in a tattered pale grey shroud, floating above the ground with no visible legs, long bony hands holding a spectral sickle, pale cold glow, fully opaque (not transparent)`
- **Cavaliere caduto**: `an undead knight in blackened rusted plate armor, torn dark cloak, cracked helmet with a faint red glow in the visor slit, holding a heavy notched greatsword with both hands`
- **Spinoso**: `a hunched creature the size of a man made of tangled dark brambles and dry twisted branches, long arms ending in claws of sharp thorns, two small glowing amber eyes in a face of bark, a few dead brown leaves`
- **Lupo mannaro**: `a werewolf standing upright on two legs, tall and lean, matted black-grey fur, wolf head with bared fangs, long clawed hands, scraps of a torn shirt and a rope belt`
- **Cornuto del bosco**: `a towering forest spirit twice the height of a man, body of dark gnarled wood and roots covered in moss, the head is a pale deer skull with huge branching antlers, small amber lights in the eye sockets, long arms like tree limbs`
- **Orco**: `a hulking brute with grey skin, small tusks, crude fur clothing and leather straps, holding a big wooden club studded with iron`
- **Troll**: `a slow massive mountain troll with grey-blue skin covered in patches of moss and lichen, long arms, holding a rough boulder as a weapon`
- **Guardiano di pietra**: `a stone golem shaped like an ancient armored statue, cracked grey stone body, glowing amber runes carved on the chest and arms, huge stone fists`

### Clip Sora (da fare partendo dall'immagine ferma come riferimento)

Uguali a quelle del cavaliere. Inizio fisso per tutte:

```text
Side view of the same creature from the reference image, facing right.
```

Fine fissa per tutte:

```text
Static camera, full body always in frame with space above the head, flat solid green background,
no shadows, no camera movement. Smooth continuous motion, video at 24 frames per second, 2 to 3 seconds long.
```

**Formato**: per i mostri nuovi si usano i **video mp4 di Kling 4.0 Flash** (24 fotogrammi al secondo, 3 secondi, 16:9): sono molto più fluidi delle GIF di Sora (16 pose), Orco, Melmoide, Mantide, Scheletro e Annegato sono già fatti con Kling (prompt del Melmoide: `docs/prompt/mostri/melmoide/clip.prompt.md`). Tutte le clip di un mostro vanno fatte con lo stesso generatore, così il mostro resta uguale.

Aggiungi in fondo a ogni prompt:

```text
Landscape 16:9 video. Flat solid saturated bright green #00FF00 background. Camera zoomed out: the whole creature and its entire weapon always fully inside the frame with wide empty green margins on every side, especially above and in front of it. No breath vapor, no smoke, no particles.
```

La scritta "Kling AI" in basso a destra e un verde un po' pallido vanno bene: li toglie `tools/video_to_sprites.py`.

Orco: completo, tutte e 7 le clip con Kling 4.0 Flash (in `art_src/mostri/orco/`, tagliate con `--feet 0.12`), in arena con la sua grafica. Una clip da 3 secondi costa 18 crediti.

**Risoluzione**: dalle impostazioni del generatore, la più alta disponibile, almeno 720p. Il mostro deve essere alto almeno 300 pixel nel fotogramma.

**Altezza salvata**: i fotogrammi si salvano con la figura alta 300 px; i mostri grandi (troll, guardiano) con
`--px 480`, cioè alla risoluzione del video, sennò nel gioco vengono ingranditi e perdono dettaglio. Lo strumento
scrive `"px"` in `anim.json` e `scripts/sprite_knight_view.gd` lo legge dalla guardia: tutte le clip di un mostro
vanno esportate con lo stesso `--px`. I finish (due personaggi, 6 secondi) escono da Kling più morbidi delle
clip: si esportano con `--sharpen 70` (maschera di contrasto sui fotogrammi salvati).

Al centro va l'azione:

- **guardia**: `It stands in place in its fighting stance, breathing slowly, small natural movements, weight shifting slightly. Feet stay planted. Seamless loop.`
- **camminata**: `It walks forward in place at a steady fighting pace, as if on a treadmill, the body does not move across the frame. Seamless loop.`
- **attacco**: `It winds up and strikes forward once with {ATTACCO}, then returns to its fighting stance.`
- **attacco_forte**: `It slowly winds up a big, clearly visible charged attack, holding the pose for a moment, then unleashes {FORTE}, then recovers to its fighting stance.`
- **colpito**: `It suddenly flinches by itself: head and torso jerk backward in pain, both feet stay planted, then it returns to its fighting stance. The creature is completely alone: nothing enters the frame, nothing touches it, no projectile, no impact effect, no dust, no blood.` (non nominare il colpo: Kling disegna un proiettile)
- **morte**: `It is mortally wounded: it staggers, collapses to the ground and lies still.` (Spettro: `it shrinks and crumbles into a heap of tattered cloth on the ground`; Guardiano: `it cracks and falls apart into a pile of stones`)
- **difesa**, se prevista: parata `It raises {ARMA/SCUDO} in a defensive guard, holds that pose steadily until the end, both feet planted. The creature is completely alone: nothing enters the frame, nothing touches it, no impact effect.`, oppure schivata `It quickly jumps backward to dodge, then returns to its fighting stance.`

`{ATTACCO}` e `{FORTE}` in inglese, dalla tabella. Per esempio, per lo Scheletro:
`a downward slash of its rusty sword` e `a violent bash with its round shield`.

Se Sora rifiuta una clip violenta, togli parole come "mortally", "kill", "blood" e descrivi solo il movimento.

## 3. Le arene

Stesse regole tecniche della [guida grafica](guida-grafica.md): **32:15**, orizzonte al 55%,
**terzo inferiore vuoto e piatto**. Usa lo sfondo della foresta come riferimento di stile.

Dove si combatte:
- **contro un mostro** → l'interno della sua tana: `tana_palude`, `tana_rovine`, `tana_foresta`, `tana_monti`;
- **duello tra cavalieri** → all'aperto nella zona: `palude`, `rovine`, `foresta`, `monti`.

**Tre sfondi per luogo.** A inizio partita ogni tana estrae il suo (insieme a mostro e tesoro):
se ci torni ritrovi lo stesso posto. I duelli all'aperto ne estraggono uno a caso ogni volta.
Finché un luogo non ha sfondi il gioco usa quelli della zona, e se mancano anche quelli la foresta.

File: `assets/backgrounds/<luogo>/1/full.png`, `.../2/full.png`, `.../3/full.png`
(lo sfondo della foresta di oggi resta valido come uno dei tre). Mandameli e li sistemo io.

Stile (da mettere prima di ogni luogo): il blocco del paragrafo 2 della guida grafica.
Per tenere lo stesso stile, allega sempre la foresta come riferimento.

### Dentro le tane (combattimenti contro i mostri)

| Luogo | 1 | 2 | 3 |
|---|---|---|---|
| `tana_palude` | `SCENE: inside the hollow beneath a colossal rotten swamp tree, twisted roots forming the walls and ceiling, hanging moss, pale mist, faint light from the opening behind, the ground is flat dark wet earth with a thin film of water.` | `SCENE: a flooded underground grotto in the swamp, black water pools in the background, old rotting wooden posts, glowing pale fungi on the walls, hanging roots, the ground is flat mud and flattened reeds.` | `SCENE: the inside of a half-sunken ruined hut in the bog, broken walls of rotten planks, bundles of dried herbs and bones hanging, a dim lantern, mist through the cracks, the ground is a flat floor of muddy planks.` |
| `tana_rovine` | `SCENE: an underground crypt with low stone vaults, broken sarcophagi and niches with old bones in the walls, two braziers with warm flickering light, the ground is flat worn flagstones.` | `SCENE: a vast collapsed underground hall of an ancient temple, tall broken columns, a shaft of pale light falling from a hole in the ceiling, dust in the air, the ground is flat cracked marble tiles.` | `SCENE: a narrow catacomb gallery, walls lined with skulls and bones, candles melted on ledges, cobwebs, a dark doorway in the distance, the ground is flat packed earth and old stone.` |
| `tana_foresta` | `SCENE: inside a cave under mossy rocks and tree roots, roots hanging from the ceiling, scattered old bones near the walls, a shaft of daylight from the entrance, the ground is flat packed earth with dry leaves.` | `SCENE: inside a giant hollow tree trunk, walls of dark living wood with spiral grain, small glowing amber mushrooms, thin shafts of light from cracks high above, the ground is flat soft soil and moss.` | `SCENE: a dark thorny thicket that forms a natural dome, walls of tangled black brambles and branches, antlers and skulls hung in the branches, dim green-grey light, the ground is flat bare earth with dead leaves.` |
| `tana_monti` | `SCENE: inside an ice cave in the mountain, walls of grey rock and blue ice, icicles hanging from the ceiling, cold blue light filtering through the ice, the ground is flat frozen rock with a little snow.` | `SCENE: an abandoned mine tunnel in the mountain, old wooden support beams, rusty rails and a broken cart in the background, a few dying torches, the ground is flat dusty rock.` | `SCENE: a huge natural cavern inside the mountain, a deep chasm in the far background, stone pillars, a thin waterfall frozen along the wall, faint cold light, the ground is a flat ledge of grey stone.` |

### All'aperto (duelli)

| Luogo | 1 | 2 | 3 |
|---|---|---|---|
| `palude` | `SCENE: a misty swamp at dusk, dead twisted trees and hanging moss in the background, still dark water with reflections in the distance, low fog, the ground is a raised strip of muddy earth and flattened reeds.` | `SCENE: an old wooden causeway across the marsh under a grey sky, reeds and dead trees on both sides, a ruined stilt hut in the distance, the ground is a flat wide boardwalk of dark planks.` | `SCENE: a swamp island at night, a pale moon behind thin clouds, will-o'-the-wisp lights in the distance, gnarled willows, the ground is flat dark peat with patches of moss.` |
| `rovine` | `SCENE: ruins of an old stone temple overgrown with ivy, broken columns and a collapsed arch in the midground, cloudy sky with a break of warm light, the ground is cracked flagstones with moss in the gaps.` | `SCENE: a ruined amphitheater at sunset, tiers of broken stone seats in the background, toppled statues, long warm shadows, the ground is flat sand and old paving.` | `SCENE: an ancient ruined avenue of statues under a stormy sky, headless statues and obelisks lining the way, distant ruined towers, the ground is flat wide paving stones.` |
| `foresta` | *(c'è già: è il numero 1)* | `SCENE: a dark pine forest in light rain, tall straight trunks fading into fog, ferns at the edges, cold grey-green light, the ground is flat packed earth with pine needles.` | `SCENE: an autumn forest glade at golden hour, orange and red oaks and birches, a fallen giant tree in the background, falling leaves, the ground is flat earth covered in fallen leaves.` |
| `monti` | `SCENE: a high rocky mountain pass under a cold overcast sky, snowy peaks in the distance, jagged grey cliffs at the sides, wind blowing snow, the ground is flat grey rock with patches of old snow.` | `SCENE: a narrow stone bridge between two mountain peaks, a deep valley full of clouds below in the background, a ruined watchtower on a peak, the ground is the flat wide stone deck of the bridge.` | `SCENE: a frozen mountain lake at dawn, snowy pines on the far shore, pink light on the peaks, the ground is flat thick ice with a dusting of snow.` |

## Suoni

Le clip di Kling hanno l'audio: i suoni di un mostro si tagliano da lì. `art_src/mostri/<id>/suoni.json`
dice clip, inizio, fine (in fotogrammi a 12 al secondo) e volume di picco; poi

```bash
python3 -I -B tools/video_to_sounds.py <id>
```

I nomi che il gioco riconosce sono in `scripts/monster_voice.gd`. I passi suonano sui fotogrammi
`steps` di `camminata/anim.json`.

## Camminate: piedi che non scivolano

In `camminata/anim.json`:

- `stride`: terreno coperto da un giro della clip, in pixel dei fotogrammi salvati. Si misura dal piede
  appoggiato: di quanto arretra a ogni fotogramma, per il numero di fotogrammi.
- `cycle` (facoltativo): i soli fotogrammi che formano il giro (il cavaliere: la GIF aveva un passo indietro).
- Una clip che avanza nell'inquadratura si taglia con `--advance DX,DY` (spostamento in un giro): diventa un ciclo.
- La velocità (`WALK_SPEED`, `speed` del mostro) va scelta su quello che la clip regge, altrimenti corre sul posto.

## Colori e luce dei personaggi

Le immagini si vedono **come sono dipinte**: `light` e `lift` in `scripts/monsters.gd` servono solo
se una è davvero più scura o più chiara delle altre (oggi nessuna).

- Nei canvas shader `COLOR` dentro `fragment()` contiene già texture × modulate. Mai scrivere
  `COLOR = texture(...) * COLOR`: eleva l'immagine al quadrato (0,50 diventa 0,247). Il solo
  modulate si salva in `vertex()` con un varying, come in `knight_tint.gdshader`.
- Se i personaggi si bruciano vicino a fuochi e sole si cambia `LIGHT_TAKEN` nello shader, non
  l'energia delle luci: quella cambia anche il fondale.
- La tinta del giocatore va sulla stoffa beige (verde sopra il blu); l'acciaio, più rosato, resta suo.

## Finish dei mostri e cambio di eroe

**I mostri di livello 1 (Mantide, Scheletro, Spinoso, Orco) non fanno finish**: il cavaliere in
ginocchio cade da solo dopo 3 secondi (`Monsters.finishes`). Le fanno solo i livelli 2 e 3.

Le finish generiche dei mostri non hanno il cavaliere nella clip e valgono per qualunque eroe.
**Melmoide e Annegato no: la loro finish è un filmato unico con mostro e cavaliere**, perché prenderlo,
spingerlo in gola e farlo dimenare non veniva credibile muovendo lo sprite.

Melmoide (`scripts/devour.gd`, 5,9 secondi, morte a 4,17): afferra per la vita, solleva, infila a
testa in giù tra le costole e spinge con due mani mentre le gambe scalciano; per terra resta la spada.
Il gioco nasconde lo sprite della vittima e aggiunge quello che il filmato non può fare, con dati in
`esecuzione/anim.json`: `blood` e `gush` (sangue), `prey` (dove sta il cavaliere, per dargli luce e
colore del suo sprite, così lo stacco non si vede). La tunica del cavaliere è blu nel filmato e
prende il colore del giocatore. Comando di esportazione in `docs/prompt/mostri/melmoide/clip.prompt.md`.

Annegato, "la campana a morto" (stesso `scripts/devour.gd`, 5,9 secondi, morte a 4,92): cala la campana
sull'elmo tre volte; al terzo colpo il corpo cade senza testa (tolta in esportazione con
`campana_robusto_ritocchi.json` e `campana_cresta.py`). In piu' ha `remains`: i rettangoli dell'ultimo fotogramma (corpo, spada) che
restano per terra se il mostro si allontana. Prompt e comando in `docs/prompt/mostri/annegato/clip.prompt.md`.

Troll, "il martello" (5,9 secondi, morte a 2,33): alza il tronco-martello e lo cala dall'alto sul cavaliere, che
esplode in pezzi nel sangue; `remains` tiene a terra pezzi e pozza. Guardiano, "la pietrificazione" (5,9 secondi,
morte a 3,92): lo solleva per l'elmo, le rune lo trasformano in pietra e lo frantuma. Prompt e comandi in
`docs/prompt/mostri/troll/clip.prompt.md` e `docs/prompt/mostri/guardiano/clip.prompt.md`; i fotogrammi di partenza escono
da `tools/arte/knight/robusto/finish_inizio.py`.

Cornuto, "il sepolto" (5,9 secondi, morte a 4,33 con lo spadone e 5,29 con le armi a una mano): le radici
stritolano il cavaliere in un bozzolo e lo trascinano sotto terra; `remains` tiene solo il cumulo di terra col
sangue. Prompt, comandi e storia delle riprese in `docs/prompt/mostri/cornuto/clip.prompt.md`.

**Le finish valgono per il cavaliere che le subisce.** Tutti i mostri di livello 2 e 3 (anche Spettro, Cavaliere
caduto, Lupo mannaro e Cornuto) hanno il cavaliere dentro il filmato. Ogni mostro ha due filmati: `esecuzione`, col
cavaliere dello spadone a due mani, ed `esecuzione_1mano`, col cavaliere dei set a una mano (spada, ascia, mazza con
scudo) in ginocchio a mani vuote: arma e scudo restano a terra nel suo sprite e il filmato non li mostra, così uno solo
basta per tutte e tre le armi. `SpriteKnightView.use_finish_for(arma)` sceglie quale dei due fa da `esecuzione`
(chiamata in `game.gd` quando un cavaliere è in ginocchio e all'inizio dell'esecuzione). Fotogrammi di partenza da
`tools/arte/armi/finish_inizio.py`, prompt in `tools/arte/armi/clip/finish_1mano_prompts.json`, comandi di esportazione
e dati in `art_src/armi/clip/finish_1mano.md`.

Se cambia l'immagine del cavaliere:

| Cosa | Da rifare? |
|---|---|
| Finish del Melmoide | sì: un filmato per eroe (circa 36 crediti Kling), poi `blood`, `gush`, `prey` |
| Finish dell'Annegato | sì: un filmato per eroe (circa 36 crediti Kling), poi ritocchi, `blood`, `gush`, `prey`, `remains` |
| Finish di Troll e Guardiano | sì: un filmato per eroe (36 crediti l'uno), poi `blood`, `prey`, `remains` |
| Finish degli altri mostri | no: il cavaliere non è nella loro clip |
| Clip del cavaliere, comprese `esecuzione`, `ferito`, `crollo` | sì, come tutto il set |
| `crollo_decapitato` | senza crediti: `tools/behead_frames.py`, o a mano come `tools/arte/knight/robusto/decapita.py` |
| Riconoscimento della testa (`_head_box`) | da controllare sulla posa in ginocchio (col Robusto va bene) |
| Tempi `exec_hit`/`exec_time` dei mostri, `BLEED_SKIP` | da riallineare alle clip nuove (col Robusto: `BLEED_SKIP` 1) |
| Più eroi insieme | serve codice: oggi la cartella del cavaliere è una sola (vista in arena, mappa, villaggio) |

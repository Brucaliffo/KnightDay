# Il Drago Vermiglio: le clip Kling

Il drago che vola sulla mappa e attacca chi gli passa sotto (`world_sim.gd`, scontro `"drago"`). In arena è così
grande che si vedono solo collo, testa, petto, una zampa e il bordo di un'ala: il resto esce dal bordo dello schermo.

Immagine: `proposte/A5_un_terzo.png` (gpt-image-2.6-sunburst: `proposte/A_cresta.png` ritoccato con la testa un terzo più
grossa, `proposte.py --ritocco`; confronti in `proposte/confronto*.png`). Scontornata e messa su verde in
`inizio_16x9.png` (1280x720, scala 0,62, alta 632 px, zampa a y 700, tagliata dal bordo sinistro a x 0, muso fino a x 694).

`image_to_video`, `kling-video-v4_0`, 3 secondi, 720p, 1 clip, `first_image`: `inizio_16x9.png`;
`tail_image` = lo stesso `inizio_16x9.png` per guardia, attacco, attacco_forte, colpito ed esecuzione
(tornano esatti alla posa di partenza); nessun frame finale per morte.

Il fuoco non è nelle clip del drago (sul verde non si scontorna bene): il drago apre le fauci e la gola si accende,
il getto di fiamme è una clip a parte su fondo nero (`fuoco`), disegnata in modo additivo dal gioco davanti alla bocca.

Ogni prompt = INIZIO + azione + FINE.

INIZIO: `Side view of the same colossal red dragon from the reference image, always facing right. It is so huge that only its front half is in the picture: its body continues beyond the left edge of the frame and stays cut off by it the whole time (never show the back, the hind legs, the tail or the whole wings). Its front talons stay planted on the ground at the bottom of the frame.`

FINE: `The dragon is completely alone: nothing enters the frame, nothing touches it, no fire, no flames, no smoke, no sparks, no embers flying, no breath vapor, no blood, no dust, no particles. Static camera, the head and horns always fully in frame with space above them, no camera movement, no zoom. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Smooth continuous heavy motion, crisp, little motion blur. Sounds of a huge beast: deep breathing, low growls, scales grinding, no music.`

- **guardia**: `It stands in place breathing slowly and heavily: the huge chest rises and falls, the long neck sways a little, the head turns slightly and lowers a little then lifts again, the jaws stay closed, the nostrils flare, the eye blinks once. Seamless idle loop, ending in the starting pose.`
- **attacco**: `It rears its head back a little, then lunges its head and neck forward and down to the right in one fast vicious snapping bite at the height of a man's chest, the jaws opening wide and snapping shut on empty air, then pulls the head back to the starting pose. Only one bite in the whole clip. The neck keeps its length and thickness: it never stretches. The front leg stays planted.`
- **attacco_forte**: `It draws its long neck back and up, the chest swelling as it takes a huge breath, a deep orange glow rising inside its throat and between the scales of its chest; then it thrusts its head forward and down to the right with the jaws opened as wide as they go and holds that pose, roaring, for one second (no fire comes out: the mouth is empty), then closes the jaws and returns to the starting pose.`
- **colpito**: `It suddenly flinches by itself: the head and neck jerk back and up in pain, the jaws open in a short roar, the front leg stays planted, then it returns to the starting pose.`
- **difesa**: nessuna clip. La prima (testa indietro) allungava il collo il doppio e lo arrotolava a S come un serpente: scartata. La schivata del drago usa `colpito` (la testa scatta indietro), esportata anche come `difesa`.
- **morte**: `It is mortally wounded: it lets out a long dying roar toward the sky, then the neck sags, the front leg buckles, the chest crashes down onto the ground, and the long neck and the head fall heavily to the ground in front of it, the eye closes, and it lies completely still until the end.`
- **esecuzione** (scartata: il cavaliere andava spostato davanti alla bocca, l'incenerimento ora usa `attacco_forte` puntato su di lui): `It lowers its head and long neck toward the ground just in front of it on the right, the throat glowing deep orange, opens the jaws wide and holds that pose, breathing down at the ground for two seconds as if pouring out its breath (no fire comes out: the mouth is empty), then lifts its head high and roars in triumph, and settles back to the starting pose.`

Niente camminata: il drago non si sposta mai, sta piantato al bordo destro dell'arena (lo schermo è fisso) e nello
scontro col drago il cavaliere è disegnato più piccolo, come visto da più lontano.

## Il getto di fuoco (`fuoco`)

`text_to_video`, `kling-video-v4_0`, 3 secondi, 720p, 16:9:

`A single continuous jet of roaring dragon fire seen from the side, shooting horizontally from the left edge of the frame toward the right, starting from a point at the middle of the left edge and spreading wider as it goes, curling flames of bright yellow and orange with dark red edges, filling the right two thirds of the frame, burning steadily for the whole clip. Nothing else: no dragon, no creature, no ground, no smoke clouds, no sparks raining down. Pure black background everywhere, static camera, no camera movement. Sounds of a roaring blaze, no music.`

## Le tre finish, secondo la distanza del cavaliere in ginocchio (decise dall'utente)

Distanza dal drago in unità dell'arena (il drago sta a x 1652, alla stessa profondità del cavaliere, z 110):
fino a 300 **zampa** (lo schiaccia), da 300 a 600 **morso** (lo prende in bocca e lo inghiotte), oltre 600 **fuoco**
(prima idea; le clip Kling colpiscono più in là, e le zone sono state adattate a loro, vedi sotto)
(`attacco_forte` puntato su di lui). Il cavaliere non viene mai spostato. 1 px della clip = circa 1,2 unità:
la zampa deve cadere circa 250 px davanti al punto d'appoggio del drago (oggi le unghie arrivano a 146 px),
le fauci chiudersi a terra a circa 250-500 px.

Due clip col drago da solo (il cavaliere lo mette il gioco), stesso `first_image` e `tail_image`: `inizio_16x9_zampe.png`
(`inizio_16x9.png` con la seconda zampa, vedi sotto), così le clip nuove hanno già tutte e due le zampe:

- **zampa** (`esecuzione_c`): `It lifts its huge front leg high off the ground, holds it raised for a moment, then slams the talons down hard onto the ground a short step further forward than where they stood, crushing something flat beneath them, grinds the talons into the ground once, then lifts the leg again and sets it back exactly where it stood at the start. The head stays up, glaring down at the ground in front of it, the jaws closed.`
- **morso** (`esecuzione_b`): `It lowers its head and long neck down to the ground just in front of its front talons, opens the jaws wide and snaps them shut on something lying on the ground, lifts its head high toward the sky with the jaws closed, tosses its head back once and swallows (a big lump slides down its throat), then settles back to the starting pose.`

## In gioco

Sprite (`tools/video_to_sprites.py --out assets/characters/monsters/drago --px 632 --ref-first`): guardia 0-2,98;
attacco 0,4-2,7 (colpo al fotogramma 13, muso all'altezza del petto); attacco_forte 0-2,95 (colpo 16, "hold" 12);
colpito 0-2,95; difesa = colpito 0-0,7 `--pingpong` (la schivata); morte 0-2,95. Niente `esecuzione`: l'incenerimento è
`attacco_forte` (`monsters.gd` "exec_clip"), col getto puntato sul cavaliere in ginocchio dov'è e allungato fino a lui.
In `attacco_forte` l'anim.json ha anche "mouth" (dove le fauci si uniscono, fotogramma per fotogramma:
la punta della testa misurata, poi spostata indietro di 95 px e giù di 61 fino in fondo alle fauci, nella gola
accesa, dove l'ha indicato l'utente: dalla punta il fuoco usciva dal naso, più avanti sembrava uscire dalla guancia), "fire" (i fotogrammi in cui la bocca
getta fuoco), "fire_angle" (28°, la bisettrice delle fauci) e "fire_size"
(`scripts/arena_fire.gd`).

Fuoco: `_fuoco/` = `fuoco.mp4` 0,5-2,5 s a 12 fps, 640x360, bordi destro, alto e basso sfumati a nero
(una volta sola: rifarlo sfumerebbe due volte). La cartella col trattino basso non è letta come clip del set.

Suoni: non dall'audio Kling (ha musica dentro) ma da `tools/suoni_scontri.py` (ricetta `R["drago"]`, dinosauri
abbassati e fuoco Sonniss): `python3 -I tools/suoni_scontri.py art_src/suoni/scontri_scaricati . drago`.
"ruggito" è quello che si sente sulla mappa. Ritratto: `tools/ritratti.py` HEADS "drago".

Il cavaliere incenerito (`scripts/burning_body.gd`, `sprite_knight_view.gd` burn): prende fuoco, si rialza dimenandosi,
crolla a faccia in giù e resta a terra bruciacchiato, con fiammelle (i fotogrammi di `_fuoco` girati in su e piccoli) e fumo.
Il cavaliere robusto ha la sua clip Kling, `knight_sprites/bruciato` (`art_src/knight/robusto/bruciato.mp4`, 0,25-2,95 a 24
fotogrammi al secondo; `first_image` = `art_src/knight/robusto/inginocchio_16x9.png`, `tail_image` = l'ultimo fotogramma di
`crollo.mp4`; il verde rimasto nelle fiamme riportato verso il giallo e l'arancio dopo l'esportazione), caricata solo quando
è in ginocchio davanti al drago; dopo la clip restano fiammelle e fumo. Prompt:
`Side view of the same robust armored knight from the reference image, always facing right, kneeling. Suddenly his whole body
catches fire: bright orange and yellow flames burst out all over his armor, helmet and red cloak. He jumps up to his feet in
agony, flails his arms wildly and staggers, beating at the flames on his body, still holding the sword in one hand; then he
falls back to his knees and collapses face down flat on the ground, still burning with small flames on his back and legs, and
lies completely still until the end.` + FINE del cavaliere (niente fumo, scintille, sangue; suoni di fuoco e armatura).
Spada, ascia e mazza ne condividono una sola, senz'arma (`knight_spada/bruciato`, `art_src/armi/spada_scudo/bruciato.mp4`):
l'arma sparisce quando prende fuoco. `first_image` = `art_src/armi/spada_scudo/inginocchio_16x9.png` senza la spada a terra,
`tail_image` = l'ultimo fotogramma del suo `crollo.mp4` senza la spada (lo scudo resta a terra davanti a lui). Prompt come
quello del robusto, ma `kneeling, unarmed: he holds no weapon and no weapon appears anywhere; his shield lies on the ground in
front of him ... flails his empty hands ... never picks anything up`. Un set senza nessuna delle due avrebbe la scena montata con
le sue clip (quella in ginocchio al contrario, `colpito` avanti e indietro più veloce, `crollo`).

La seconda zampa anteriore (quella lontana): l'immagine ne aveva una sola. `tools/drago_zampa.py` la disegna in ogni
fotogramma delle clip (una copia più scura della zampa vicina, 100 px più avanti, dietro il drago, la cima che sparisce
nell'ombra sotto la pancia) e segna "far_leg" nell'anim.json (rifarlo ne aggiungerebbe una terza). Con lo stesso
strumento `inizio_16x9_zampe.png` (punto d'appoggio della zampa a 220, 699):
`python3 -P tools/drago_zampa.py art_src/mostri/drago/inizio_16x9.png art_src/mostri/drago/inizio_16x9_zampe.png 220 699`.

Le clip `zampa.mp4` e `morso.mp4` (Kling, da `inizio_16x9_zampe.png`), misurate sui fotogrammi: il piede batte a terra fra
300 e 577 unità dal drago, le fauci si chiudono a terra fra 490 e 727. Zone adattate (`monsters.gd` "exec_zones"): prima fino a
470 zampa e fino a 760 morso; poi, su richiesta dell'utente, fino a 640 zampa, fino a 1000 morso (il morso nuovo arriva a
circa 900), oltre fuoco.
Il cavaliere non viene spostato. Non arriva fin sotto il drago: `monsters.gd` "body" 400, il suo centro resta a 436 (la linea indicata
dall'utente, la punta degli artigli, era a circa 300, ancora troppo vicino).

- `esecuzione_c` (zampa): `zampa.mp4` 0-2,98, colpo al fotogramma 15 (il piede a terra). In alcuni fotogrammi la punta del
  corno esce dall'alto del riquadro. Il cavaliere schiacciato (`sprite_knight_view.gd` crush) è il cavaliere spiaccicato
  dell'ultimo fotogramma della finish del troll (`troll/esecuzione/143.png`, solo il corpo intero, senza i pezzi sparsi,
  ripulito dal verde: `_schiacciato/corpo.png`), con la testa verso il drago, e resta lì nel sangue; il drago passa davanti
  a lui quando il piede lo prende.
- `esecuzione_b` (morso): `morso_b.mp4` 0-2,95, colpo al fotogramma 11 (le fauci a terra a circa 900 unità dal drago);
  "exec_b" [0.92, 3.0]. Il cavaliere sparisce nelle fauci, resta il sangue; poi il drago rialza la testa fino alle spalle,
  mastica e il sangue gli cola dalla bocca. Prompt (stessi `first_image` e `tail_image`):
  `... It lunges its head and neck forward and down to the ground far in front of its front talons, opens the jaws wide and
  snaps them shut on something lying on the ground there, then lifts its head back up only to the height of its shoulders
  (the head stays well inside the frame) and chews heavily, the jaws working up and down several times, dark red blood
  dripping from between its teeth and running down its chin; it swallows, then settles back to the starting pose. The throat
  stays smooth, nothing hangs under the jaw. ...` (FINE come sopra, ma il solo sangue è quello che cola dalla bocca).
  Prima c'era `morso.mp4` (0-1,85, fauci a terra fra 490 e 727): sotto la mascella c'era qualcosa di rosso, e alzava la testa
  fuori dal riquadro.
- Il punto d'appoggio ("anchor") delle due clip è allineato a `guardia` sul muso del primo fotogramma (479 px davanti):
  quello calcolato dai piedi, con due zampe, cadeva 48 px più avanti e il drago avrebbe fatto un salto.

## Il colpo d'ali (`ali`) e il cavaliere scaraventato (`sbalzato`)

Il cavaliere che arriva sotto il drago non si muoveva più: ora il drago sbatte le ali e lo scaraventa indietro
(`monsters.gd` "gust", la sua "spallata"; `arena_sim.gd` `_resolve_gust`; il cavaliere resta in STAGGER per
`FighterSim.THROWN_TIME` con `thrown`, la schivata lo salva).

- `ali` (drago): `ali.mp4`, `first_image` = `tail_image` = `inizio_16x9_zampe.png`, 0-3 s, 12 fps, 36 fotogrammi, primo colpo
  al fotogramma 10; "anchor" allineato al muso come le altre (222,67). Prompt: `... It raises its huge folded wing and spreads
  it wide, up and out past the top-left edge of the frame, then beats it down hard and forward toward the right two times in
  a row, a powerful gust: the chest and neck lean forward with each beat, the head low, the jaws open in a furious roar; then
  it folds the wing back and returns to the starting pose. The front legs stay planted the whole time.` + FINE del drago
  (aggiunti `no leaves, no wind streaks`; suoni `wings beating, deep roar`).
- `sbalzato` (cavaliere, una per arma): `art_src/armi/clip/sbalzo/{robusto,scudo,ascia,mazza}.mp4`, `first_image` =
  `*_inizio.png` (in guardia a destra, centro x 1000), `tail_image` = `*_fine.png` (in guardia a sinistra, centro x 330).
  Prompt (robusto; per gli altri `with a sword/an axe/a mace and a shield`, `raises his ... and shield`):
  `Side view of the same robust armored knight with a two-handed sword from the reference image, always facing right,
  standing in guard on the right side of the frame. Suddenly a tremendous gust of wind from the right (from the wings of a
  huge beast outside the frame) hits him: he is lifted off his feet and thrown backwards to the left through the air, his
  red cloak and plume whipping, and he crashes onto his back on the ground on the left side of the frame, slides a little,
  then quickly rolls over and gets back up to his feet and raises his sword in guard again, ending in the guard pose of the
  last frame, facing right. He never lets go of his sword. He is completely alone: nothing else enters the frame, no wind
  streaks, no dust, no debris, no smoke, no sparks, no blood. Static camera, no camera movement, no zoom, the whole body
  always in frame. Flat solid saturated bright green #00FF00 background, no ground, no shadows. Fast, smooth continuous
  motion, crisp, little motion blur. Sounds of armor clanging and a heavy fall, no music.`
  Esportate con `--fps 12 --end 2.75 --ref-first --pin --specks 0.1` (33 fotogrammi, suonati in THROWN_TIME 2,7 s) in
  `knight_sprites`, `knight_spada`, `knight_ascia`, `knight_mazza`. `--pin` toglie il volo disegnato: lo spostamento lo fa
  il server (GUST_KNOCK). Kling ha messo lo stesso qualche scia di vento nei primi fotogrammi (spadone, ascia, mazza).

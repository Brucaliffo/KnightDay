# Cavaliere nuovo: proposta "Il Mastino"

Richiesta: meno mingherlino, piu' dark e potente. Disegno originale, da zero (senza immagine di riferimento).
OpenAI `gpt-image-2.6-sunburst`, 1536x1024, qualita' alta.

Vincoli del gioco:
- vista laterale verso destra, figura intera, fondo verde;
- tabarro di lino avorio caldo e cresta chiara: e' li' che lo shader mette il colore del giocatore;
- vivo e senza bagliori: non va confuso con il Cavaliere caduto (non-morto, visiera rossa);
- spada lunga a due mani, come le mosse attuali;
- sagoma leggibile a 240 px accanto a Campanaro e Melmoide.

```text
Dark medieval fantasy, hand-painted digital painting, muted desaturated colors, moody lighting, painterly brush strokes, fine crisp detail, consistent with a grim knightly game. An original character design for the player's hero: brutal, powerful, intimidating, with a bold silhouette that reads at small size.
Full body strict side view, facing right, of a living veteran knight built like a war hound: very broad and heavy, thick neck, deep barrel chest, massive arms and thighs, realistic heroic proportions about seven heads tall, not a giant, not squat, not cartoonish. He wears heavy blackened iron plate, hammered, scarred by deep sword cuts and edged with worn bare steel, with huge layered overlapping pauldrons, the near one studded with blunt broken nail heads, spiked knuckle gauntlets, thick greaves and armored boots. His helmet is a closed blackened hounskull bascinet with a short brutal snout visor, narrow dark eye slit with no glow, a riveted iron jaw guard, and on top a short ragged crest of warm ivory horsehair swept back. Over the shoulders a thick mantle of coarse dark boar hide with bristles and a short torn oxblood-red cloak that does not reach the ground. Over the chest plate and hanging to the knees a torn, battle-worn tabard of plain pale warm ivory-beige linen, large and clearly visible, with no emblem and only a little dirt and dried blood at the hem, held by a wide black leather war belt.
He holds with both hands one long, broad, heavy hand-and-a-half sword of dark steel with a bright chipped edge, in a low ready guard, the blade angled forward and down, fully visible and not crossing the legs. Menacing combat stance: feet apart, knees slightly bent, weight forward, chin down, shoulders raised.
The armor is dark but readable: clear separation between black iron, bright worn edges, ivory linen, red cloak and hide. Both feet are visible. The whole character, crest and sword tip included, is inside the frame with a wide margin on every side, standing on nothing: no ground, no smoke, no particles, no glow. Flat solid pure green background (#00FF00) from edge to edge, no shadow on the background, no green on the character, no text, no logos, no heraldry.
```

`confronto.png`: resa nel gioco (arena, luci, colori giocatore), attuale a sinistra e proposta a destra.
Solo una proposta: niente in `assets/` e' cambiato.

# B_robusto: scelto come stazza ("2, Robusto", spalle circa 70 px in gioco invece di 114)

Riferimento (`/images/edits`): `A_mastino.png` con la parte a sinistra di x 822 stretta al 62% in orizzontale
e il tutto ridotto all'88% sul verde, per fissare la sagoma.

```edit
Redraw this exact knight as a properly proportioned character. The reference image was squeezed horizontally to show the wanted silhouette: keep that leaner overall width, height, position and facing, and repair the squeezed anatomy, helmet, hands, boots and armor details so nothing looks compressed.
He is a robust, hardened, athletic human warrior: strong and dangerous but lean, about seven and a half heads tall, clearly not a giant, a brute or a tank. Strong neck, solid but not oversized shoulders, narrower waist, long legs. More upright posture, chin slightly down, feet a moderate step apart, knees barely bent.
Keep his identity: blackened scarred iron plate with worn bare-steel edges, the closed hounskull helmet with short snout visor and dark eye slit, the swept-back warm ivory horsehair crest, the torn plain warm ivory-beige linen tabard down to the knees (clearly visible, no emblem), the wide black leather belt, the torn oxblood-red cloak, the long chipped sword held with both hands, angled forward and down.
Change: the fur becomes only a short narrow dark collar around the neck, not a mantle and not covering the shoulders; the pauldrons are smaller, close-fitting, two or three layers with a few rivets and no spikes; the cloak is narrower and hangs close behind the back; the crest stays full enough to read at small size.
Same dark medieval fantasy hand-painted style, muted colors, moody lighting, fine crisp detail, readable separation between iron, linen, cloth and leather. Strict side view facing right. Both feet visible, whole character, crest and sword tip inside the frame with a margin on every side. Flat solid pure green background (#00FF00) from edge to edge, no ground, no shadow, no smoke, no glow, no green on the character, no text.
```

B e' uscito troppo magro (46 px di spalle in gioco). **La proposta valida e' `C_robusto.png`**: B allargato
senza altri costi con `robusto_allarga.py` (spalle 70 px, come la bozza scelta). Riproducibile:

`python3 -I -B robusto_allarga.py "$(python3 -m site --user-site)" B_robusto.png C_robusto.png`

`confronto_robusto.png`: C nel gioco accanto all'attuale. Nulla in `assets/` e' cambiato.

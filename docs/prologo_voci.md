# Prologo 2: le voci (ElevenLabs)

Scheda di lavoro per generare le voci del prologo sul sito di ElevenLabs. Le battute e il tono sono quelli di
`docs/prologo_storyboard.md` (sezione «Le voci»); qui sono già pronte da incollare.

## Come si lavora

1. Si creano le tre voci con **Voice Design** (descrizioni qui sotto, in inglese, come le vuole il sito), se ne
   ascoltano le proposte e si salva quella giusta nella propria libreria. Le voci si fanno solo in inglese (l'italiano è nei sottotitoli).
2. Modello: **Eleven v3** (capisce le indicazioni tra parentesi quadre, es. `[laughs]`, e le pause `...`). Se una
   battuta esce troppo recitata, rifarla con **Eleven Multilingual v2**, più posato.
3. Impostazioni di partenza: stabilità **50%** (viandante **60%**, deve restare piatto), somiglianza **75%**, stile
   **0** (viandante) / **20%** (oste, ubriaco), velocità **0,9** per il viandante, **1,0** per gli altri.
4. Una battuta per file, in mp3. Nomi esatti come nella colonna `file`, nelle cartelle:
   - `art_src/prologo2/voci/en/<file>.mp3`

   (gli mp3 restano fuori da git, come quelli del finale). Poi
   `python3 -P tools/voci_prologo.py` li porta nel gioco (`assets/audio/prologo2/voci/<lingua>/<file>.ogg`):
   toglie il silenzio in coda, pareggia il volume, converte in ogg.
5. Conviene fare 2-3 prove per battuta e tenere la migliore. Le parti tra parentesi quadre sono indicazioni per la
   voce, non si sentono.

## Le tre voci (Voice Design)

**Viandante**
> An old man in his seventies, deep, low and slightly hoarse voice, calm and slow, speaking softly but clearly, like a
> storyteller by a fire. Weathered and tired, no emotion, no drama, no accent. Close, intimate microphone, dry room.

**Oste**
> A burly middle-aged innkeeper, full, rough and warm baritone voice, a bit loud, ironic and good-humoured, a
> working man from the countryside. Speaks naturally, with a smile in the voice. Close microphone, a tavern room.

**Ubriaco**
> A skinny drunk man in his forties, high-pitched, slurred and nasal voice, laughing while he speaks, loud and
> cheerful, a bit hoarse from shouting. Close microphone, a noisy tavern.

## Le battute

### Italiano (solo per i sottotitoli, non si registra)

| file | voce | testo da incollare |
|---|---|---|
| `oste_storia` | Oste | [friendly, leaning closer] Allora, vecchio... che storia ci racconti stasera? |
| `viandante_storia` | Viandante | [calm, slow] Stasera... quella dei quattro cavalieri che non sanno morire. |
| `ubriaco_sangue` | Ubriaco | [laughs, shouting] Che sia di quelle col sangue! |
| `oste_vino` | Oste | [amused, pouring wine] Se è buona, il vino lo offre la casa. |
| `r1_casati` | Viandante | [slow, measured] Da secoli quattro casati si contendono Valdombra. Malaspina... De' Ferrai... Valdieri... Roccabruna. |
| `r2_duello` | Viandante | [flat, steady] Ogni casato ha il suo cavaliere. Si cercano, si scontrano, si uccidono. |
| `r3_maledizione` | Viandante | [lower, quieter] Ma nessuno di loro riesce a morire davvero. Cadono... e si rialzano. |
| `ubriaco_rialzo` | Ubriaco | [laughing loudly] Beati loro! Io se cado non mi rialzo fino a domattina! |
| `r4_sigilli` | Viandante | [neutral, like an old legend] Cercano quattro Sigilli, nascosti dai tempi di re Aldobrando... nelle tane, dove le bestie fanno la guardia. |
| `r5_osservatorio` | Viandante | [slow, almost a whisper at the end] Chi li riunirà lassù, all'Osservatorio, sceglierà che cosa diventerà Valdombra. Nessuno ci è mai riuscito. |
| `r6_presagi` | Viandante | [quiet, grave] Ma i presagi sono arrivati... Valdombra sta per cambiare. |
| `oste_vacca` | Oste | [sarcastic, chuckling] Presagi... Ieri la mia vacca ha fatto il latte acido. Sarà un presagio pure quello. |
| `oste_cambiato` | Oste | [shouting into the rain, serious] Vecchio! Cos'è cambiato? |
| `viandante_luce` | Viandante | [quiet, almost to himself, not turning] Stanotte... la luce dell'Osservatorio si è riaccesa. |

### English

| file | voce | text to paste |
|---|---|---|
| `oste_storia` | Oste | [friendly, leaning closer] So, old man... what story will you tell us tonight? |
| `viandante_storia` | Viandante | [calm, slow] Tonight... the one about the four knights who cannot die. |
| `ubriaco_sangue` | Ubriaco | [laughs, shouting] Make it a bloody one! |
| `oste_vino` | Oste | [amused, pouring wine] If it's a good one, the wine's on the house. |
| `r1_casati` | Viandante | [slow, measured] For centuries four houses have fought over Valdombra. Malaspina... De' Ferrai... Valdieri... Roccabruna. |
| `r2_duello` | Viandante | [flat, steady] Each house has its knight. They hunt each other, they clash, they kill. |
| `r3_maledizione` | Viandante | [lower, quieter] But none of them can truly die. They fall... and they rise again. |
| `ubriaco_rialzo` | Ubriaco | [laughing loudly] Lucky them! When I fall I don't get up till morning! |
| `r4_sigilli` | Viandante | [neutral, like an old legend] They seek four Seals, hidden since the days of King Aldobrando... in the lairs, where the beasts keep watch. |
| `r5_osservatorio` | Viandante | [slow, almost a whisper at the end] Whoever brings them up to the Observatory will choose what Valdombra becomes. No one ever has. |
| `r6_presagi` | Viandante | [quiet, grave] But the omens have come... Valdombra is about to change. |
| `oste_vacca` | Oste | [sarcastic, chuckling] Omens... Yesterday my cow gave sour milk. Must be an omen too. |
| `oste_cambiato` | Oste | [shouting into the rain, serious] Old man! What has changed? |
| `viandante_luce` | Viandante | [quiet, almost to himself, not turning] Tonight... the light of the Observatory burns again. |

I nomi dei casati (Malaspina, De' Ferrai, Valdieri, Roccabruna) e Valdombra restano in italiano anche in inglese:
se la voce inglese li storpia, scriverli come si pronunciano (es. «Mala-SPEE-na») solo nel testo da incollare.

## Attenzione al viandante

Nessuna emozione personale quando parla del re: è una leggenda vecchia, la racconta come le altre. Niente rancore,
nostalgia o tono complice su «re Aldobrando» (`r4_sigilli`); se la presa esce caricata, rifarla più piatta.

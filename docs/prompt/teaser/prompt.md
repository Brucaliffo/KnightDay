# Teaser "Un altro giorno": fotogrammi e lanci Kling

Sceneggiatura: `docs/teaser_un_altro_giorno.md`. Riferimenti caricati: `rif_cavaliere.png` (knight.png su fondo nero
1:2, Kling vuole rapporto ≥ 2:5) e `rif_stile_torre.png` (osservatorio_acceso del prologo 2, per stile e torre).

## Fotogrammi (kling-image-v4_0, image_to_image, 2k, 2 varianti, 8 crediti a richiesta)

- `cavaliere_sporco.png` (= v1; v2 scartata ma tenuta): `AYXoHEJuA4FSj0TU2Olf75dPWjsfpk43pyRkTfCoFytqD_cAcLb6FpuhMMmyHfXRnLULf1PS`
- `risveglio.png`: `AaRcDlb4k2MMrKjYq5hpyAKflPXPcXQysgYqeG82mq6U9jTg07HAToZGbpHO0o3CfRJYkkOK`
- `torre_palude.png`: `AZHHzNLb1uzmpuv9QFv-dgJWGKtHmxwmjPm8mt6BOVcXP96UCjfWi725fxN5FbWR29FP_HE9`

Scelte (30 novembre 2026): `risveglio.png` = v2 (camera più vicina, la spada sul corpo, canne a cornice; nella v1
le gambe e la spada sono confuse). `torre_palude.png` = v1 (cavaliere più leggibile, raggio netto come nel prologo;
la v2 ha più nebbia, utile come alternativa per K20). Le varianti scartate restano nella cartella.
Crediti spesi per i fotogrammi: 24.

## Clip (kling-video-v4_0, 720p)

Prompt come in `docs/teaser_un_altro_giorno.md`, con i tempi interni ("for a moment nothing moves", "in the second
half") per non far partire l'azione subito.

- K02a risveglio, 5 s, 50 crediti: `AX3ASeYcJZrXCc3cB5ndXUpOyFDme91CunzvFkFBsOUJkxa9N8X9AXxzbcCr0AZ5b-UFh9c3`
- K04 torre, 10 s, 100 crediti: `AcHiS5almCPVf_IWORJfPhtx8WyDW92R4e8rcMkzfD7jNUnZeHfC9GlP2qXwcc8UgurZve75`

Esito (30 novembre 2026), scaricati in `clip/` (1284x724, 24 fps, senza logo Kling):
- K02a: riuscito. Resta fermo ~1 s, si tira su a sedere con l'acqua che cola, poi ansima seduto. Buono per il match cut.
- K04: riuscito ma molto fermo: la carrellata e le spalle che cedono si notano appena. Per il montaggio (7 s) va bene.

## Upscale a 1080p in locale (Real-ESRGAN, nessun credito)

Real-ESRGAN ncnn v0.2.5.0 in `~/tools/realesrgan`. Fotogrammi estratti, ingranditi 2x con `realesr-animevideov3`,
riportati a 1920x1080 (lanczos), x264 crf 14. Risultato in `clip_1080/`. Circa 1 s a fotogramma: 2 minuti per i due
clip. Bordi e dettagli (rivetti, colature, rami, torre) molto più netti; le nuvole perdono un po' della trama a
pennellate e diventano più lisce. `realesrgan-x4plus` è un po' più ricco ma impiega ~14 s a fotogramma
(K04 = circa un'ora): da tenere per le inquadrature principali.

## Fotogrammi dei mostri della palude (kling-image-v4_0, 3 riferimenti: cavaliere_sporco, disegno del mostro, stile torre)

Riferimenti mostro: `art_src/mostri/melmoide/proposte/A_ossario.png`, `art_src/mostri/annegato/proposte/A_campanaro.png`.

- `melmoide.png` (= v2): `AbZvqamK5g2GajDWwna2ybDRU-PYaInSLzJU_jOuv_H76tmVykF0NTi58JuARzyA4J3t6-SX`.
  Kling non l'ha fatto emergere dal fango: è già in piedi nell'acqua. La v2 lo ha più vicino e incombente. Il clip K06
  parte quindi dal mostro fermo che avanza e spalanca le costole (niente "si alza dal fango").
- `annegato.png` (= v2): `ASkpHIdTB29X7y8LbRxb17G7zdcRvHE2Ibqafn6UMMxw5OLx7gbBWOm-o9VHCpxCW91RTW3O`.
  Ben piantato nell'acqua, cappella in rovina a destra; nella v1 sembrava sospeso nella nebbia.
Crediti: 16.
- K06 melmoide, 5 s, 50 crediti: `AYby7vik86z-cLS6FHdu0kFgQfLdqr02gI5F7ypougCRq9e1-Pg5myTycl0zpKcUTAywIsKw`
- K07 annegato, 5 s, 50 crediti: `AeAAkL3lFIg_6upPWOFbMT8bP9c15T8p1_ukzzdqzYKenS1bvy9-5MJFyZkucMjAeERp8nG8`

Esito K06/K07 (30 novembre 2026), entrambi portati a 1080p con `tools/upscale_1080.sh`:
- K06: riuscito. Il Melmoide carica nell'acqua, le costole si aprono a raggiera in una fauce che riempie lo
  schermo e chiude sul buio: il taglio al nero è già nel clip.
- K07: riuscito. Immerge la campana, la solleva con l'acqua che cola, la fa roteare sopra la testa; il clip finisce
  con la campana sospesa sopra il cavaliere che guarda in su. Nel mezzo il mostro si gira verso la camera.

## Rifacimento in soggettiva (30 novembre 2026, su richiesta: morti viste dagli occhi del cavaliere)

I clip K06/K07 in terza persona restano in `clip/` come alternativa. Nuovi fotogrammi (16 crediti):
- `pov_melmoide.png` (= v3): primo lancio scartato (v1, v2: braccia enormi a tubo dagli angoli,
  `AY7ZyvyCDE8kp6gas4oeRReSZ6k2lRfbUNXiv-PwFH3LEUO8xOqFihvTOINjVnS1OrcKjYjg`). Rifatto con un solo guanto in
  proporzione naturale (v3, v4: `ASFufbzc2GpJbXOOitfavKJZCUtialnRUeMuDIoFVB_Er4bj9mUtegP6UbrViSW0zwzN2FE-`, 8 crediti).
  Scelta la v3: spada abbassata, scudo che galleggia; nella v4 la lama è sdoppiata.
- `pov_annegato.png` (= v2): sulla schiena, il Campanaro (più piccolo, curvo su di noi) alza la campana; la v1 lo
  aveva più grande con la campana a due mani.
  `ARwjINATbY4vtZx5N0XdK_itO9phgnhrEgLW_HNBCXXXeJ8EdEM8hvWVu-selTiAAScj2OvX`

Clip in soggettiva (kling-video-v4_0, 5 s, 720p, 50 crediti ciascuno):
- K06 pov melmoide: `AZ42dFfMsve_ixwcjzmbSl63OhrxUFieV9Cr4rjz0xu9LI6BJKDFhfbATF86TAz57uvKFU6e`
- K07 pov annegato: `AeWSi09y9fGjBNil-Kjssb5Q__vdPPNvSDDDpEU701lwRVwdqfLzuNA9nJxRvVirA5lRP28r`
Esito soggettive (30 novembre 2026), portate a 1080p:
- K06 pov: il Melmoide avanza, le costole si spalancano a tutto schermo e si richiudono; non arriva al nero pieno,
  si taglia al nero in montaggio sul momento più buio (~3,5 s).
- K07 pov: la campana sale e poi cala sulla camera, la bocca col batacchio riempie lo schermo, finisce nero.
  Difetto: a metà (~2–3 s) la campana in alto si rimpicciolisce troppo; in montaggio si può accorciare quel tratto.

## Taglio (30 novembre 2026): restano 5 mostri

Tolti Cavaliere caduto, Cornuto e Guardiano per risparmiare crediti. Soggettive di Spettro, Lupo mannaro e Troll
(riferimenti `art_src/mostri/<nome>/<nome>.png`, 8 crediti ciascuna):
- K09 spettro, seduti contro una colonna: `AXlEChKTWlJ42jT0JhnagC4xs7Tx6-sFu2ycbaOAUvL57hplHDg-YuyKmLgfr7vMHjbGyA23`
- K10 lupo mannaro, caduti nel bosco di notte: `AZ4O6kkWvTMvGa0sVB8Bv1GJhkbLV5TZA65i_JwViJ1o5qC6T0nOifMNyVU0QIVQs8KRE9JM`
- K12 troll, carponi nella neve: `Ac69q4W-HUb0O2WlM29IqNHBR1cHfAWEap-WhPnyy9mhUammMN3EIFYVtfgz3h__jCHyIAcr`

## Scelte fotogrammi POV K09 / K10 / K12
- K09 Spettro → v2 (colonna a sinistra, guanto sul ginocchio insanguinato; v1 aveva l'avambraccio a tubo)
- K10 Lupo → v2 (guanto al bordo destro, spada caduta accanto; v1 guanto enorme)
- K12 Troll → v2 (guanto più piccolo al bordo, bufera; v1 avambraccio troppo lungo)
- K09 Spettro rifatto (le v1/v2 lo mostravano di profilo): prompt frontale "FACING US head-on, NOT in profile",
  `AVg5Mo9tt0BXw1FYiv7Ubrg4hi94pEXyqr1347KYSW1UI1gnNeTQNMPp8dKgFcyqSzyNTw7T` (8 crediti) → scelta v3
  (la v4 ha un secondo corpo in armatura con mantello rosso appoggiato alla colonna, confonde)
- K12 Troll rifatto (le v1/v2 alzavano un macigno): riferimento `art_src/mostri/troll/troll_tronco_martello.png`,
  martello di tronco con masso legato, `AaBVIGswGtZ-ZCJVmFjk7Fj8voQoCjoWSMhoxRbW0frwQCvGxYynvCaXT3RiZdYj40GjzyJK`
  (8 crediti) → scelta v3 (sangue nella neve, guanto più contenuto; v4 avambraccio più a tubo)
  → l'utente preferisce la v4: pov_troll.png = v4

## Clip K09 / K10 / K12 (5 s, 720p, 50 crediti ciascuna)
- K09 Spettro (da pov_spettro v3): `AdAV8g3pNAM30w65Ljpxqed6QovE8TTVcTdpHHjWBi066ekaWGyrNhAvoH-Nc0itQ_kRr6Y1`
- K10 Lupo (da pov_lupo v2): `Af_vaZkGBONft0RFR8cXRafz6DvXmRW0hva_ZLRQDuyTsezWepInIgouuYi1xW_N4JZD9VAy`
- K12 Troll (da pov_troll v4): `AVwJ2eG_eKT_U2y_CHv-Z4p9ECaiOfHR3V_B5RV0WbNSvm9Z0bQ15-5G4n_CeEdxIy5_qrUb`
- Esito: K10 e K12 buone. K09 Spettro deludente, tenuta solo come riserva (probabilmente non si usa).

## Cavalieri: fotogrammi K16–K19 (8 crediti ciascuno, 48 in tutto)
Riferimenti: cavaliere sporco, `casati.png` del prologo (stendardi: serpente su verde, torre spezzata su grigio,
cervo d'oro su rosso, corvo su blu), stile torre; per K19 `risveglio.png` come inquadratura.
- K16 crocevia: `ATnSukAzT9X7GZIVamFPEiDUhQfLyOAbGTsHeCih_vyadXJTXA0nzdpM2F8YOepZIiUG7fbW`
- K17 duello: `AUYZeS8Q74h7BeB5FvdT8Ry2zLVkim4q2_uPcD0nGfVqp6EdI8RaB6YA8DAUODoMZ_2lnvOG`
- K18 bottino: `AWFqH4r-CWtIcIAIGY9XDtuEo5jY0vGzQ4MYE2gZj8W2ane0HcIuaaavNHzeU1SemRagrH-8`
- K19a corvo nei Monti: `AR0t8MjZ-W3ypBnEcGpRjSq8zfcE9pK1rFNqbz3Tp7ZZZ54zRRK75fnQIBZKa2gcsWmkVoWl`
- K19b cervo nella Foresta: `AQZk2gEnqExJa4oEyRSpMlatNUDd1pKeo23bMindWGXI4xQpXh8XFcqQ3Fbt4axwMqq4bQy8`
- K19c torre spezzata nelle Rovine: `AbZOxidZkhYhx050_Q823PM9NqHEyRqhE-UKwqj-TjmC4KlRpJk1QZfMgN6gUiowKncLobCm`
Scelte: K16 crocevia v2 (serpente visibile sul tabarro, cartello al centro), K17 duello v2 (scintille al centro),
K18 bottino v1 (sigillo luminoso, bisaccia, stesso crocevia), K19a corvo v1 (la v2 ha un pennacchio nero strano),
K19b cervo v1, K19c torre v2 (stemma più leggibile). Copiate come crocevia/duello/bottino/risveglio_<casato>.png.
- K17 rifatto (al cavaliere rosso mancava un braccio; l'utente lo vuole a terra, avvinghiati nel fango, meno
  cavalleresco): `Ab41_pdmJmquF3VtMkj6J85yEfqURl6qFpbumA-rzGIOpz24TKUgD4ze6iVt_ag2GIGjeMFk` (8 crediti)
  → scelta v3 (pugnale alzato, rivale stretto sotto; nella v4 la testa del rivale non si vede). Anatomia dei corpi intrecciati non perfetta in entrambe.

## Clip cavalieri (720p; 350 crediti)
- K16 crocevia 10 s: `AQ5sR5oLQp5907FWj4brsePAww7n_Ow3jYcAmQXVVvEL4dHZpAhKtEe3lpDWY2dUjuocD75V`
- K17 lotta nel fango: `AS0h0D03ZaC9CPDfceqUkF7AnjiIBso5WNQ0xmQqbWWy3YGY7kcB1MsDvtkfNXaNSgEcS49G`
- K18 bottino: `AXmNJGNgVbTTNgiHG2gC1IO8eHzFQnrLlnVbi9iT_XwMi3pB859RPsNsMfLzAKPkGUAk13bu`
- K19a corvo: `AcYwV2TZEAe5os17GUygiJmRIxvFD-TBox0Zgku4Vl8JPXYwTfkZrWK4eSE7L34UnOFNJezC`
- K19b cervo: `AeE1zekITImnk4DynbH11-Bl_DycUDrG_98Ege7nshPh6TufgZZ0JTjjMyoq_yHBcpNQ_cLj`
- K19c torre: `ATfdUS25A5Z1eX80YBWNtByqGhx6FYHCQdFltts7ShyxNXoVqs16bDpZv50SObwc-Zr48M3n`
- Esito: tutte e 6 approvate dall'utente.

## Versione ridotta: ultime 4 clip (200 crediti), nessun fotogramma nuovo
- K02b pugni nell'acqua: `AZUdxaDj_8Gc8moinFFvH-hc7pAMoEcc3kgdNreGnjYrrL5wv_OApB0LOYiwj8ra_7LJB_mz`
- K02c rassegnato: `AcEQX1JeZ_4X7WyDfaA5wWKbkXmDUYIdnAv748u44t0_HW_AiwZ97OHq-_VlJdwZU54X7xOw`
- K02d si alza deciso: `AfitlYB4k-w4q3yuh6zt0kuxyY9HxwQi-FlPgI1k7kZcasnHI-v6q9QtffHRbVlROeOjKbl0`
- K20 verso la torre (5 s): `ASZzYZSDptN_YKx8O4yymzWkssDrWh0sOd4sGgdCHGMBLsGRAhidw-KSWX8WrgxJGr1fscZe`
Tagliate: K01, K03a/b, K05, K14, K15.
- Esito: tutte e 4 buone. K02b: getto d'acqua dalla visiera un po' esagerato. K02d: in piedi la testa esce dall'inquadratura, ma spada e luce dalla bisaccia si vedono.

## Audio del montaggio grezzo
- Voce: ElevenLabs, voce "Custode" (3WdGptzzXfbvywUH1A5A, la stessa del finale), eleven_v3, 2 varianti per battuta,
  flow E5Y2BuM69q4dk82kNFCG; file in `voce/` (a/b). Scelte in `tools/teaser_audio.py` (per ora a, tranne 7 e 8 = b,
  più corte). La b di "marsh" non era pronta al momento dello scarico.
- Musica provvisoria dai brani del gioco: palude (Ciò che affonda, attende), Il Custode guarda, Cugini, Il Vegliante.
- Effetti dal gioco (art_src/suoni/elevenlabs): rane, rinascita a ogni risveglio, impatti sulle morti, vento, sguaina,
  sigillo, luce. Mix a -14 LUFS (YouTube). Uscita `montaggio/grezzo_audio.mp4`.
- Musica vera: `art_src/suoni/suno/trailer/Un altro giorno.wav` (2:28). Blocchi usati: 1–31 s (intro, tamburi a 14 s
  sul taglio al Melmoide, stop sul troll), pausa 45–49 s sul risveglio stanco, 49–67 s sulla lotta (stop su GIORNO
  1.346), 116–133 s sul finale (vetro e campanelle, il colpo a 125 s sul logo). Crocevia: solo vento.
- Rifatto su richiesta: niente stop e ripartenze. Brano continuo da 1 s a ~61 s, poi una sola dissolvenza di 4 s (durante GIORNO 1.346) nel finale a 113 s, col colpo a 125 s sul logo.
- Finale rifatto: via il quadro col cavaliere e la bandiera; K20 sfuma al nero, compare il logo (art_src/menu/logo.png), poi piano «Coming soon on Steam». Musica del tutto continua, sfuma sotto il logo. Durata 1:22.

### Finale rivisto (30/11)
- Cartelli solo in inglese: «DAY 1,337», «DAY 1,338», «DAY 1,341», «DAY 1,344», «DAY 1,346».
- K20 a 7,5 s (velocità 0,65): il quadro sfuma al nero ma il sottotitolo resta fino a fine battuta (voce 8_kill_b 66,45–73,6 s).
- «See you tomorrow» (9_tomorrow_a, 74,4 s) nel nero con sottotitolo «A domani.»; il logo compare solo dopo, a 76,3 s. Musica continua fino alla fine (84,8 s).

### Look «dipinto» (30/11)
- Scelto tra due prove (A dipinto / B pellicola). Applicato solo alle clip in tools/teaser_montaggio.py (LOOK): 12 fps, bilateral (pennellate), inchiostro sui contorni (edgedetect, opacità 0,3), grana di carta in luce morbida (0,35), colore un po' più caldo, vignetta leggera. Cartelli, sottotitoli e logo restano puliti.
- Ogni segmento ora ha un numero esatto di fotogrammi (durata × 24): totale 85,0 s, sincrono con i tempi di teaser_audio.py.

### Battuta del crocevia (30/11)
- Nuovo testo voluto dall'utente: «Non tutti sono tuoi nemici. Sono come te.» / "Not all of them are your enemies. They are just like you."
- ElevenLabs, Custode, eleven_v3: `[slow, low, almost tender] Not all of them are your enemies. [pause] They are just like you.` → voce/6b_notall_a.mp3 (7,2 s), 6b_notall_b.mp3 (6,3 s, scelta: dura come la vecchia e sta dentro il crocevia).

### Versione finale (30/11) — art_src/teaser/finale/
- KnightDay_teaser_master.mp4: senza sottotitoli, qualità alta (CRF 16, ~155 MB), per YouTube; con KnightDay_teaser.en.srt / .it.srt da caricare a parte.
- KnightDay_teaser_sub_EN.mp4 / _sub_IT.mp4: sottotitoli impressi, leggeri (~31 MB) da mandare in giro.
- KnightDay_teaser_miniatura.jpg: 1280×720, torre + logo.
- Corretto: il sottotitolo dei casati copre tutta la battuta (cervo, torre, scatti); voce 7_houses_b spostata a 53,3 s.
- Rifare: `python3 tools/teaser_montaggio.py OUT.mp4 --sub en|it|none` poi `python3 tools/teaser_audio.py OUT.mp4 OUT_audio.mp4`.

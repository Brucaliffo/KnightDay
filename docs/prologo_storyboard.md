# Prologo: il viandante della locanda (seconda versione)

Il filmato che parte alla prima «Nuova partita». Una notte di pioggia, in una locanda, un vecchio viandante è già
seduto al bancone; l'oste lo conosce come uno che racconta storie e gli chiede quella di stasera. Non quella del re (quella la raccontano i quadri del finale), ma il
presente di Valdombra, cioè il gioco. Quattro cavalieri che da secoli si uccidono e non muoiono, quattro Sigilli
nascosti dai tempi di re Aldobrando, l'Osservatorio, e i presagi: Valdombra sta per cambiare. Poi se ne va nella
pioggia, e la sua ultima frase accende la luce dell'Osservatorio, che è quella che il giocatore vede sulla mappa.

Durata: circa 2 minuti. Tutte le voci con ElevenLabs, solo in inglese (in italiano si leggono i sottotitoli). La prima versione (teatro di sagome,
`scripts/teatro_locanda.gd`, storyboard nella storia di git) resta come riferimento finché questa non la sostituisce.

**Segreto di regia (non va mai mostrato né suggerito):** il viandante è Aldobrando. Nel filmato non c'è nessun
indizio: niente corona, anello, sigillo, ritratto somigliante, occhiata complice. Il volto resta in ombra sotto il
cappuccio. Parla di re Aldobrando in terza persona, come di una leggenda vecchia, senza rancore, rimpianto o
familiarità. Anche la frase finale riguarda la torre, mai lui.

## Come si fa

- **Locanda (cornice): clip Kling** da immagini OpenAI approvate come primo e ultimo fotogramma. Movimento vero:
  pioggia, porta, il viandante che cammina e si siede, fuoco.
- **Al bancone (dialogo): immagini ferme nel teatro** (`scripts/theatre.gd`): camera lenta, fuoco e candele che
  tremolano, pioggia ai vetri. Le voci portano la scena.
- **Il racconto: dipinti come un ricordo**, col colore virato seppia e oro e i bordi che sfumano nel buio, nel
  teatro (camera che scivola sul quadro, braci e fumo davanti). Variante più ricca, se avanzano crediti: un clip Kling
  breve per quadro (movimento lento della scena dipinta).
- **Passaggio locanda → racconto:** la camera entra nel fuoco del camino, un lampo caldo; si esce allo stesso modo.

## Le scene

| # | Scena | Come | Cosa si vede | Voce |
|---|---|---|---|---|
| A1 | La locanda da fuori | teatro | `esterno_notte`: pioggia fitta, finestre accese, risate attutite; la camera si avvicina lenta alla porta. | — (pioggia, tuono lontano, brusio) |
| B1 | Il bancone | teatro | Il viandante è già seduto al bancone, l'oste dietro asciuga un boccale. | Oste: «Allora, vecchio... che storia ci racconti stasera?» |
| B2 | Il viandante | teatro | Primo piano, volto in ombra, le mani attorno alla tazza. | Viandante: «Stasera... quella dei quattro cavalieri che non sanno morire.» |
| B3 | La sala | teatro | Gli ubriachi al tavolo alzano i boccali. | Ubriaco: «Che sia di quelle col sangue!» |
| B4 | Il fuoco | teatro | L'oste gli riempie la tazza. La camera va verso il camino ed entra nel fuoco. | Oste: «Se è buona, il vino lo offre la casa.» |
| R1 | I quattro casati | racconto | I quattro stendardi: serpente, torre spezzata, cervo, corvo. | «Da secoli quattro casati si contendono Valdombra. Malaspina. De' Ferrai. Valdieri. Roccabruna.» |
| R2 | Il duello | racconto | Due cavalieri di casati diversi si scontrano sotto la pioggia. | «Ogni casato ha il suo cavaliere. Si cercano, si scontrano, si uccidono.» |
| R3 | La maledizione | racconto | Un cavaliere caduto si rialza nel fango, davanti alle mura del suo castello. | «Ma nessuno di loro riesce a morire davvero. Cadono... e si rialzano.» |
| — | (fuori campo) | — | Sopra R3, dalla sala. | Ubriaco: «Beati loro! Io se cado non mi rialzo fino a domattina!» |
| R4 | Le tane | racconto | L'ingresso di una tana nella roccia; nel buio, tra ossa e occhi, un bagliore d'oro. | «Cercano quattro Sigilli, nascosti dai tempi di re Aldobrando... nelle tane, dove le bestie fanno la guardia.» |
| R5 | L'Osservatorio | racconto | La torre al centro di Valdombra, spenta, nella nebbia. | «Chi li riunirà lassù, all'Osservatorio, sceglierà che cosa diventerà Valdombra. Nessuno ci è mai riuscito.» |
| R6 | I presagi | racconto | Una cometa rossa sopra i villaggi, stormi di corvi, un pozzo che dà acqua nera. | «Ma i presagi sono arrivati. Valdombra sta per cambiare.» |
| — | (fuori campo) | — | Sopra R6, l'oste. | Oste: «Presagi... Ieri la mia vacca ha fatto il latte acido. Sarà un presagio pure quello.» |
| C1 | Lo sgabello vuoto | teatro | Usciti dal fuoco: il bancone, lo sgabello è vuoto, una pozza d'acqua accanto. Se n'è già andato. | — (porta che sbatte, pioggia) |
| C3 | La domanda | teatro | L'oste sulla soglia, la pioggia davanti; il viandante lontano, già quasi buio. | Oste: «Vecchio! Cos'è cambiato?» |
| C4 | La risposta | teatro | Il viandante non si volta, continua a camminare. | Viandante: «Stanotte... la luce dell'Osservatorio si è riaccesa.» |
| C5 | La torre | teatro (o Kling) | Lontano, nella tempesta, la torre si accende: la luce d'oro sale verso il cielo. | — (tuono, la musica si apre) |
| Fine | Il logo | teatro | Logo KnightDay su nero; poi la mappa, la camera dalla torre al castello del giocatore. | — |

## Niente dal finale

Il finale (`assets/finale/`) ha già i suoi quadri e nel prologo non devono comparire, né uguali né somiglianti:

- i sette quadri della sala, fatti dalle immagini del primo prologo `racconto/cavaliere`, `patto`, `incoronazione`,
  `eterno`, `congiura`, `richiesta`, `notte`: **non si usano**, e neanche `racconto/doni` (i Sigilli come nel finale);
- **niente sole nero o eclissi** (quadro 7, `finali/eternita_4`), **niente interno dell'Osservatorio** né fascio d'oro
  sull'altare (quadri 2 e 6, `altare_fine`), **niente disegno dei Sigilli** (le icone dell'altare): nella tana si vede
  solo un bagliore;
- l'Osservatorio solo da fuori, da lontano.

Dal primo prologo si riusano solo la locanda e i suoi personaggi, gli stendardi dei casati e la maledizione, che nel
finale non ci sono.

## Le immagini

16:9, 1280x720 o più. Stesso stile della prima versione (pittura scura, calda, dettagliata). Per i clip Kling il primo
e l'ultimo fotogramma devono avere la stessa inquadratura e la stessa luce.

| Immagine | Stato | Serve a |
|---|---|---|
| `sfondi/esterno_notte.png` (la locanda da fuori, pioggia) | da riusare | A1 |
| Il viandante seduto al bancone, di lato, l'oste dietro, la sala dietro di lui | **nuova** | B1 |
| Lo stesso bancone senza il viandante, una pozza accanto allo sgabello | **nuova** | C1 |
| Oste dietro al bancone, primo piano, asciuga un boccale | **nuova** (da `locanda/oste_boccale.png` come riferimento) | B1, B4 |
| Viandante al bancone, primo piano, volto in ombra, boccale davanti | **nuova** (da `locanda/viandante_volto.png`) | B2 |
| `sfondi/locanda_notte.png` con `locanda/bevoni.png` | da riusare | B3 |
| `racconto/casati.png` | da riusare | R1 |
| Duello di due cavalieri sotto la pioggia (gli stemmi sui tabarri) | **nuova** | R2 |
| `racconto/maledizione.png` (cavalieri che si rialzano dal fango) | da riusare | R3 |
| Ingresso di una tana, bagliore d'oro nel buio tra le ossa | **nuova** | R4 |
| L'Osservatorio spento nella nebbia, da fuori e da lontano | **nuova** | R5, C5 |
| I presagi: cometa rossa, corvi, pozzo d'acqua nera (niente sole nero) | **nuova** | R6 |
| L'oste sulla soglia, la strada bagnata, il viandante lontano | **nuova** | C3, C4 |
| L'Osservatorio acceso nella tempesta | **nuova** (lo stesso quadro di R5, acceso) | C5 |

**In tutto:** circa 10 immagini nuove (più una riserva di rifacimenti) con la chiave OpenAI, e 7 riusate (solo
locanda, casati e maledizione).

## I clip Kling

| Clip | Primo fotogramma | Ultimo fotogramma | Durata | Crediti (circa) |
|---|---|---|---|---|
| C5 la torre | `osservatorio.png` | `osservatorio_acceso.png` | 5 s | 50 (fatto) |

Solo la torre si muove. Il vecchio non si vede mai camminare: un solo clip con lui in movimento stonava tra i quadri
fermi, così dopo il racconto si torna al bancone vuoto (`bancone_vuoto.png`) e se n'è già andato. I clip dell'arrivo
e dell'uscita (A1, A2a, A2b, C2a, C2b in `art_src/prologo2/kling/`) restano solo come prova.

Prima si approvano i fotogrammi, poi si lancia (si chiede ogni volta). Il volto del viandante resta coperto anche in
movimento: nel prompt «face always hidden in the shadow of the hood».

## Le voci (ElevenLabs)

Tre voci, solo in inglese: le voci italiane non si fanno, chi gioca in italiano sente l'inglese e legge i sottotitoli
italiani. Un file per battuta, in `assets/audio/prologo2/voci/en/<id>.ogg`; gli `id` sono quelli della tabella sotto, così il codice li trova.

| Voce | Carattere | Indicazioni |
|---|---|---|
| **Viandante** | Anziano, profondo, roco ma chiaro; lento. | Racconta come una cosa nota, senza emozione né enfasi; pause lunghe. Mai teatrale. |
| **Oste** | Uomo di mezza età, robusto, voce piena e ruvida. | Ironico, brusco ma bonario. Nell'ultima domanda: serio, gridata nella pioggia. |
| **Ubriaco** | Uomo, voce impastata, alta. | Ride mentre parla, allegro e sguaiato. |

### Copione

| id | Voce | Italiano | English | Tono |
|---|---|---|---|---|
| `oste_storia` | Oste | Allora, vecchio... che storia ci racconti stasera? | So, old man... what story will you tell us tonight? | bonario, curioso, appoggiato al bancone |
| `viandante_storia` | Viandante | Stasera... quella dei quattro cavalieri che non sanno morire. | Tonight... the one about the four knights who cannot die. | calmo, pausa dopo «Stasera» |
| `ubriaco_sangue` | Ubriaco | Che sia di quelle col sangue! | Make it a bloody one! | ride, boccale alzato |
| `oste_vino` | Oste | Se è buona, il vino lo offre la casa. | If it's a good one, the wine's on the house. | scettico ma divertito, versa |
| `r1_casati` | Viandante | Da secoli quattro casati si contendono Valdombra. Malaspina. De' Ferrai. Valdieri. Roccabruna. | For centuries four houses have fought over Valdombra. Malaspina. De' Ferrai. Valdieri. Roccabruna. | lento, un nome per volta |
| `r2_duello` | Viandante | Ogni casato ha il suo cavaliere. Si cercano, si scontrano, si uccidono. | Each house has its knight. They hunt each other, they clash, they kill. | piatto, ritmato |
| `r3_maledizione` | Viandante | Ma nessuno di loro riesce a morire davvero. Cadono... e si rialzano. | But none of them can truly die. They fall... and they rise again. | più basso |
| `ubriaco_rialzo` | Ubriaco | Beati loro! Io se cado non mi rialzo fino a domattina! | Lucky them! When I fall I don't get up till morning! | fuori campo, risate |
| `r4_sigilli` | Viandante | Cercano quattro Sigilli, nascosti dai tempi di re Aldobrando... nelle tane, dove le bestie fanno la guardia. | They seek four Seals, hidden since the days of King Aldobrando... in the lairs, where the beasts keep watch. | neutro: il re è una leggenda |
| `r5_osservatorio` | Viandante | Chi li riunirà lassù, all'Osservatorio, sceglierà che cosa diventerà Valdombra. Nessuno ci è mai riuscito. | Whoever brings them up to the Observatory will choose what Valdombra becomes. No one ever has. | quasi sussurrato alla fine |
| `r6_presagi` | Viandante | Ma i presagi sono arrivati. Valdombra sta per cambiare. | But the omens have come. Valdombra is about to change. | pausa lunga prima di «Valdombra» |
| `oste_vacca` | Oste | Presagi... Ieri la mia vacca ha fatto il latte acido. Sarà un presagio pure quello. | Omens... Yesterday my cow gave sour milk. Must be an omen too. | fuori campo, sarcastico |
| `oste_cambiato` | Oste | Vecchio! Cos'è cambiato? | Old man! What has changed? | gridato nella pioggia, serio |
| `viandante_luce` | Viandante | Stanotte... la luce dell'Osservatorio si è riaccesa. | Tonight... the light of the Observatory burns again. | senza voltarsi, quasi tra sé |

Le battute stanno anche in `scripts/prologo_testi.gd` (sottotitoli), con gli stessi `id`.

## Suoni e musica

- **Musica:** `assets/audio/prologo2/musica.ogg`, il tema *KnightDay* di Suno (scheda 16 di `docs/musiche_suno.md`,
  fatto col piano a pagamento), portato a -18 LUFS con 7 s di dissolvenza finale. Bassa sotto il racconto, si apre
  sulla torre accesa. La vecchia `assets/audio/prologo.mp3` (*Cursed Valley Beacon*, 24/11, prima dell'abbonamento)
  non si usa più nel prologo.
- **Effetti: tutti ElevenLabs** (text to sound v3), in `assets/audio/prologo2/`; prese in
  `art_src/suoni/elevenlabs/prologo/`, conversione con `tools/suoni_elevenlabs.py`. Flow ElevenLabs «KnightDay – prologo, suoni».

| File | Presa | Richiesta | Dove |
|---|---|---|---|
| pioggia_fuori (loop) | pioggia_4 | pioggia fitta su una strada lastricata, grondaie | sempre, forte fuori |
| locanda_notte (loop) | interno_1 | pioggia sentita da dentro una locanda di legno | dentro |
| brusio (loop) | brusio_4 | brusio di avventori, risate, boccali | dentro |
| camino (loop) | camino_3 | camino che crepita da vicino | dentro |
| tuono_lontano | tuono_lontano_2 | tuono lontano che rotola | A1 |
| tuono | tuono_vicino_3 | fulmine vicino e rombo | C3 |
| porta | porta_3 | porta di legno che cigola e sbatte | C1 |
| boccali | boccali_1 | brindisi di boccali di legno, ubriachi che esultano | B3 |
| vino | vino_3 | vino versato da una brocca in una tazza | B4 |
| fuoco | fuoco_2 | fuoco che divampa con un soffio | B4 (si entra nel fuoco), C1 (si esce) |
| passi | passi_4 | passi lenti nel fango sotto la pioggia | C4 |

## Nel gioco

Fatto in `scripts/teatro_prologo2.gd` (testi dei sottotitoli in `scripts/prologo2_testi.gd`); da solo con
`TEATRO=prologo2` (`prologo2_en` per i sottotitoli inglesi).

- Parte a ogni «Nuova partita», prima della mappa (in modalità amici prima della sala d'attesa). Non quando si
  riprende una partita salvata, né senza schermo (test, server) o con `PROLOGO=0`.
- Si salta tenendo premuto Esc (o B sul pad) per un secondo; la scritta «Tieni premuto Esc per saltare» compare
  all'inizio e quando si preme un tasto.
- Voci sempre in inglese; sottotitoli nella lingua del gioco.
- Quadri fermi con un lento avvicinamento della camera, pioggia vera sopra quelli all'aperto; l'unico filmato è la
  torre (`assets/filmati/prologo_torre.ogv`). Poi buio e il titolo che sale piano.
- Fatto: la nuova partita si apre sulla torre accesa (un raggio d'oro), poi la camera scende al cavaliere (`world_view.gd` play_intro, un tasto la salta).

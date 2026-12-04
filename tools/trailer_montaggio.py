#!/usr/bin/env python3
"""Montaggio del trailer di gameplay "Vigilans" (docs/trailer_vigilans.md): riprese del gioco alternate a cartelli
neri con le scritte, ogni taglio su un colpo della musica.

    python3 tools/trailer_montaggio.py [uscita.mp4] [--fps 60]

Le riprese stanno in riprese/ (tools/riprendi.sh). Quelle che non ci sono ancora diventano un segnaposto grigio con
la descrizione della ripresa da fare: così si vede subito il ritmo e cosa manca. Musica: Vigilans.wav dall'inizio.
"""
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RIPRESE = os.path.join(ROOT, "riprese")
LOGO = os.path.join(ROOT, "art_src/menu/logo.png")
MUSICA = os.path.join(ROOT, "art_src/suoni/suno/trailer/Vigilans.wav")
FONT = "/System/Library/Fonts/Supplemental/Baskerville.ttc"
W, H = 1920, 1080
FINE = 105.2  # durata della canzone
# Apertura: qualche istante di nero con un colpo di timpano che rimbomba, poi partono la musica e la cavalcata.
# Tutta la SEQUENZA (tempi sulla musica) slitta di NERO.
NERO = 1.8
TIMPANO = (os.path.join(ROOT, "art_src/suoni/elevenlabs/tamburo_1.mp3"), 0.25, 4)  # file, quando, guadagno dB

_args = sys.argv[1:]
FPS = 60
if "--fps" in _args:
    i = _args.index("--fps")
    FPS = int(_args[i + 1])
    del _args[i:i + 2]
OUT = _args[0] if _args else os.path.join(ROOT, "art_src/trailer/montaggio/vigilans.mp4")

# Riprese: nome -> (file in riprese/, secondo d'inizio, descrizione per chi la gira).
# Finisher e combattimenti con spada e scudo (il kit di --riprese): i finisher vengono meglio.
# file None = si cerca riprese/<nome>.mp4 (basta girarla con `tools/riprendi.sh <nome> ...`); se non c'è, nel
# montaggio esce il segnaposto con la descrizione.
RIPRESA = {
    "mappa_luce": ("osservatorio.mp4", 17.6, "Mappa: il cavaliere fermo vicino all'Osservatorio, la luce dorata che pulsa"),
    "fendente": ("mosse_1.mp4", 10.3, "Arena: un fendente che si abbatte su un mostro"),
    "colpo_pesante": ("mosse_1.mp4", 19.9, "Arena: colpo pesante caricato, «Colpo pesante!», il mostro vola indietro"),
    "palude": ("fin_melmoide.mp4", 6.8,  # dalla ripresa del finisher
         "Palude: la Melmoide che emerge nell'arena"),
    "rovine": ("fin_caduto.mp4", 6.8,  # dalla ripresa del finisher
         "Rovine: il Cavaliere caduto fra le colonne"),
    "foresta": ("fin_cornuto.mp4", 6.8,  # dalla ripresa del finisher
         "Foresta: il Cornuto tra le radici"),
    "monti": ("fin_guardiano.mp4", 6.8,  # dalla ripresa del finisher
         "Monti: il Guardiano di pietra nella neve"),
    "tana": ("mappa.mp4", 15.85, "Mappa: «Entra nella tana», poi «Preparati al combattimento»"),
    "due_mostri": ("due_mostri.mp4", 8.95, "Arena: due mostri insieme, il cavaliere li tiene davanti"),
    "bottino": ("bottino.mp4", 14.15,  # bottino aperto col Sigillo, preso; finisce prima che torni la mappa
                 "Bottino della tana: nel mucchio brilla un Sigillo"),
    "villaggio": ("villaggio.mp4", 54.6, "Villaggio: mercanti, armaiolo, pozione; taverna e dadi del Custode"),
    "zaino": ("mappa.mp4", 9.6, "Mappa a cavallo fra le zone, poi lo zaino con il diario degli indizi"),
    "parata": ("mosse_1.mp4", 27.85, "Arena: parata perfetta, scintille, il mostro barcolla"),
    "schivata": ("mosse_1.mp4", 23.6, "Arena: schivata sotto un colpo pesante"),
    "spallata": ("mosse_1.mp4", 17.5, "Arena: spallata, «Guardia rotta!», poi colpo pesante, il mostro in ginocchio"),
    "esecuzione": ("duello.mp4", 23.2, "Duello: il Rivale in ginocchio, esecuzione, la testa vola (i mostri non si giustiziano)"),
    "a_terra": ("fin_troll.mp4", 11.5,  # dalla ripresa del finisher
         "Arena: il cavaliere a terra, il mostro gli torreggia sopra"),
    "fin_melmoide": ("fin_melmoide.mp4", 10.63,  # il colpo, a terra, afferrato; taglio quando lo solleva
                      "Finisher: la Melmoide inghiotte il cavaliere"),
    "fin_annegato": ("fin_annegato.mp4", 11.0,  # in ginocchio alla campana, la catena, appeso
                      "Finisher: la campana a morto dell'Annegato (con l'ascia: --arma ascia)"),
    "fin_cornuto": ("fin_cornuto.mp4", 11.0,  # alza le braccia, le radici esplodono e lo avvolgono
                     "Finisher: le radici del Cornuto lo avvolgono"),
    "fin_troll": ("fin_troll.mp4", 10.24,  # abbattuto, martello alzato; taglio mentre cala, prima di sangue e banner
                   "Finisher: il martello del Troll che cala"),
    "fin_caduto": ("fin_caduto.mp4", 8.41,  # colpito, in ginocchio, la spada che cala; taglio sul primo sangue
                    "Finisher: il Cavaliere caduto finisce il cavaliere"),
    "fin_guardiano": ("fin_guardiano.mp4", 13.92,  # sollevato, il bagliore, diventa pietra; taglio prima che si sbricioli
                       "Finisher: la pietrificazione del Guardiano (con la mazza: --arma mazza)"),
    "fin_spettro": ("fin_spettro.mp4", 13.3,  # l'anima rossa strappata dal corpo in ginocchio
                     "Finisher: lo Spettro strappa l'anima (con l'ascia: --arma ascia)"),
    "fin_lupo": ("fin_lupo.mp4", 10.6,  # il balzo e il morso; taglio prima dello strappo
                  "Finisher: il Lupo mannaro (con lo spadone: --arma spadone)"),
    "castelli": ("mappa.mp4", 0.45, "Mappa: i quattro castelli, i rivali che si muovono verso le stesse tane"),
    "duello": ("duello.mp4", 19.3, "Arena: duello fra due cavalieri di colori diversi (in due giocatori)"),
    "saccheggio": ("duello_2.mp4", 30.1, "Il vincitore apre lo zaino dello sconfitto e prende il Sigillo"),
    "carica": (None, 0, "Arena: un mostro che carica"),
    "testa": ("duello_2.mp4", 24.0, "Duello: un'altra esecuzione del Rivale, altra arma, la testa che vola"),
    "osservatorio": ("osservatorio.mp4", 28.96, "Mappa: il cavaliere con i quattro Sigilli entra nel cerchio dell'Osservatorio"),
}


def g(t, nome, inizio=None):
    """Ripresa. inizio: secondo nella ripresa da cui partire (se no quello di RIPRESA)."""
    return (t, "gioco", nome, inizio)


def c(t, testo, stile="frase"):
    """Cartello nero. stile: frase (sbatte col colpo), titolo (maiuscolo, più grande), lento (dissolve)."""
    return (t, "cartello", testo, stile)


# (inizio in secondi, ...): ogni pezzo dura fino all'inizio del successivo. Tempi = colpi della canzone.
SEQUENZA = [
    # 1. Il richiamo
    g(0.00, "mappa_luce"),
    g(3.55, "fendente"),
    c(5.25, "Valdombra has fallen into shadow."),
    g(6.94, "colpo_pesante"),
    c(8.60, "Four Seals can save it."),
    # 2. Le quattro terre: il nome sbatte sul colpo, poi la regione
    c(10.79, "THE MARSH", "titolo"),
    g(11.63, "palude"),
    c(13.79, "THE RUINS", "titolo"),
    g(14.63, "rovine"),
    c(17.15, "THE FOREST", "titolo"),
    g(17.99, "foresta"),
    c(20.55, "THE MOUNTAINS", "titolo"),
    g(21.39, "monti"),
    # 3. La caccia ai Sigilli
    c(22.25, "Twelve monsters."),
    g(23.92, "tana"),
    c(25.63, "Two at a time."),
    g(27.30, "due_mostri"),
    c(29.86, "One lair hides a Seal."),
    g(30.70, "bottino"),
    c(33.24, "Arm yourself. Drink. Gamble."),
    # tre villaggi a ritmo, ognuno con una delle tre cose del cartello: Guado Torbo e l'armaiolo,
    # Vilfronda e la pozione, Roccabruna e i dadi (sempre entrando dal cancello in basso)
    g(34.91, "villaggio", 54.6), g(35.51, "villaggio", 65.15),
    g(36.01, "villaggio", 104.55), g(36.61, "villaggio", 109.8),
    g(37.11, "villaggio", 154.2), g(37.71, "villaggio", 184.3),
    c(38.25, "Find all four Seals."),
    g(39.92, "zaino"),
    # 4. Il combattimento: un verbo per colpo
    c(42.52, "PARRY", "titolo"),
    g(43.12, "parata"),
    c(43.79, "DODGE", "titolo"),
    g(44.40, "schivata"),
    c(45.90, "BREAK THEIR GUARD", "titolo"),
    g(46.75, "spallata"),
    c(50.95, "FINISH THEM", "titolo"),
    g(51.80, "esecuzione"),
    g(54.33, "a_terra"),
    c(55.58, "Or they will finish you."),
    # 5. I finisher dei mostri: cinque, interi, due battute ciascuno (il secondo numero è il punto nella ripresa)
    g(57.28, "fin_caduto", 8.9),       # in ginocchio, la spada del Cavaliere caduto, sollevato
    c(60.65, "Every monster has its own way to kill you."),
    g(62.75, "fin_annegato", 11.9),    # la catena della campana, appeso, lasciato cadere
    g(66.12, "fin_lupo", 9.3),         # colpito, in ginocchio, il balzo, lo sbrana
    g(69.48, "fin_spettro", 13.2),     # l'anima strappata, il corpo che crolla
    g(72.85, "fin_troll", 11.45),       # in ginocchio, il martello alzato, il colpo
    # 6. I rivali (dal colpo di 1:15,79: i finisher si sono presi la battuta di "Four houses.")
    c(75.79, "Four houses. One victor."),
    g(77.46, "castelli"),
    g(79.55, "duello"),
    c(81.22, "Seals can be stolen."),
    g(82.90, "saccheggio"),
    c(85.42, "Play with friends, up to four."),
    # 7. La pausa
    c(87.09, "The Watcher is watching.", "lento"),
    # 8. Il gran finale: a scatti, i tre finisher rimasti fuori dalla sezione 5
    g(89.58, "fin_cornuto", 12.0),
    g(90.42, "fin_melmoide", 12.8),
    g(91.04, "fin_guardiano", 13.8),
    c(91.67, "Bring the Seals to the Observatory."),
    g(93.34, "testa"),
    c(94.59, "Choose the fate of Valdombra."),
    g(96.27, "osservatorio"),
    # 9. Logo e chiusura
    (98.76, "logo"),
]

COMUNE = ["-r", None, "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p"]
AVORIO, ORO = "0xE8DCC0", "0xD9A441"


def comune():
    return [str(FPS) if x is None else x for x in COMUNE]


def file_testo(tmp, i, s, nome="t"):
    p = os.path.join(tmp, f"{i:03d}_{nome}.txt")
    with open(p, "w") as f:
        f.write(s)
    return p


def cartello(tmp, i, testo, stile, durata, out):
    t = file_testo(tmp, i, testo)
    base = 120 if stile == "titolo" else 76
    if stile == "lento":
        # entra e esce piano, niente colpo
        alpha = f"if(lt(t,0.8),t/0.8,if(gt(t,{durata - 0.6}),max(0,({durata}-t)/0.6),1))"
        size = str(base)
        lampo = "0"
    else:
        # sbatte: da 115% a 100% in 0,15 s, con un lampo dorato che si spegne in 0,25 s
        alpha = "1"
        size = f"{base}*(1+0.15*max(0\\,1-t/0.15))"
        lampo = "0.30*max(0,1-T/0.25)"
    dt = (f"drawtext=fontfile={FONT}:textfile={t}:fontsize='{size}':x=(w-text_w)/2:y=(h-text_h)/2:"
          f"alpha='{alpha}'")
    # tutto in gbrp: le fusioni lavorano sui canali R G B (in yuv sommano il colore e il nero diventa magenta)
    fc = (f"color=black:s={W}x{H}:r={FPS}:d={durata},format=gbrp,split[a][b];"
          f"[a]{dt}:fontcolor={ORO},gblur=sigma=18,format=gbrp[glow];"           # bagliore oro sotto la scritta
          f"[b]{dt}:fontcolor={AVORIO},format=gbrp[txt];"
          f"[glow][txt]blend=all_mode=screen,format=gbrp[s];"
          f"color={ORO}:s={W}x{H}:r={FPS}:d={durata},format=gbrp[oro];"
          f"[s][oro]blend=all_expr='min(255,A+B*{lampo})',format=yuv420p[v]")
    return ["ffmpeg", "-v", "error", "-y", "-filter_complex", fc, "-map", "[v]"] + comune() + [out]


def gioco(tmp, i, nome, durata, out, da=None):
    f, inizio, descr = RIPRESA[nome]
    if da is not None:
        inizio = da
    if not f and os.path.exists(os.path.join(RIPRESE, f"{nome}.mp4")):
        f = f"{nome}.mp4"  # girata con tools/riprendi.sh <nome>: si usa dall'inizio finché non si sceglie il punto
    src = os.path.join(RIPRESE, f) if f else None
    if src and os.path.exists(src):
        vf = f"fps={FPS},scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H}"
        return ["ffmpeg", "-v", "error", "-y", "-ss", f"{inizio}", "-t", f"{durata + 0.5}", "-i", src,
                "-vf", vf] + comune() + [out]
    # segnaposto: grigio scuro, "DA GIRARE" e la descrizione
    t1 = file_testo(tmp, i, "DA GIRARE  ·  " + nome, "n")
    t2 = file_testo(tmp, i, descr, "d")
    vf = (f"drawtext=fontfile={FONT}:textfile={t1}:fontsize=34:fontcolor=0xC08040:x=(w-text_w)/2:y=h/2-70,"
          f"drawtext=fontfile={FONT}:textfile={t2}:fontsize=40:fontcolor=0x9A9A9A:x=(w-text_w)/2:y=h/2")
    return ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=0x1C1C1C:s={W}x{H}:r={FPS}:d={durata}",
            "-vf", vf] + comune() + [out]


def logo(tmp, i, durata, out):
    t1 = file_testo(tmp, i, "Coming soon on Steam", "s")
    t2 = file_testo(tmp, i, "Wishlist now", "w")
    scritta = 102.09 - 98.76  # le scritte entrano sul colpo di 1:42,09
    fc = (f"color=black:s={W}x{H}:r={FPS}:d={durata}[bg];"
          f"[0:v]scale=1150:-1,format=rgba,fade=t=in:st=0:d=0.6:alpha=1[lg];"
          f"[bg][lg]overlay=x=(W-w)/2:y=(H-h)/2-80:shortest=1,"
          f"drawtext=fontfile={FONT}:textfile={t1}:fontsize=48:fontcolor={AVORIO}:"
          f"alpha='if(lt(t,{scritta}),0,min(1,(t-{scritta})/0.4))':x=(w-text_w)/2:y=h/2+200,"
          f"drawtext=fontfile={FONT}:textfile={t2}:fontsize=34:fontcolor={ORO}:"
          f"alpha='if(lt(t,{scritta + 0.4}),0,min(0.85,(t-{scritta}-0.4)/0.5))':x=(w-text_w)/2:y=h/2+270,"
          f"fade=t=out:st={durata - 0.8}:d=0.8[v]")
    return ["ffmpeg", "-v", "error", "-y", "-loop", "1", "-framerate", str(FPS), "-t", f"{durata}", "-i", LOGO,
            "-filter_complex", fc, "-map", "[v]"] + comune() + [out]


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    mancanti = []
    with tempfile.TemporaryDirectory() as tmp:
        parti = []
        # fotogrammi esatti su tempi assoluti: niente scivolamento rispetto ai colpi della musica
        for i, seg in enumerate(SEQUENZA):
            fine = SEQUENZA[i + 1][0] if i + 1 < len(SEQUENZA) else FINE
            n = round(fine * FPS) - round(seg[0] * FPS)
            durata = n / FPS
            out = os.path.join(tmp, f"{i:03d}.mp4")
            if seg[1] == "gioco":
                f = RIPRESA[seg[2]][0] or f"{seg[2]}.mp4"
                if not os.path.exists(os.path.join(RIPRESE, f)):
                    mancanti.append(seg[2])
                cmd = gioco(tmp, i, seg[2], durata, out, seg[3])
            elif seg[1] == "cartello":
                cmd = cartello(tmp, i, seg[2], seg[3], durata, out)
            else:
                cmd = logo(tmp, i, durata, out)
            subprocess.run(cmd[:-1] + ["-frames:v", str(n), out], check=True)
            fatti = int(subprocess.run(["ffprobe", "-v", "error", "-count_frames", "-select_streams", "v:0",
                                        "-show_entries", "stream=nb_read_frames", "-of", "csv=p=0", out],
                                       capture_output=True, text=True).stdout.strip() or 0)
            if fatti != n:   # una ripresa troppo corta accorcerebbe il trailer e sfaserebbe la musica
                sys.exit(f"{seg[0]:.2f} s ({seg[2]}): {fatti} fotogrammi invece di {n}: la ripresa è troppo corta "
                         f"per il punto d'inizio scelto")
            parti.append(out)
        lista = os.path.join(tmp, "lista.txt")
        with open(lista, "w") as f:
            f.writelines(f"file '{p}'\n" for p in parti)
        video = os.path.join(tmp, "video.mp4")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy",
                        video], check=True)
        ms = int(NERO * 1000)
        colpo, quando, db = TIMPANO
        audio = (f"[1:a]aformat=sample_rates=48000:channel_layouts=stereo,adelay={ms}:all=1,"
                 f"afade=t=out:st={NERO + FINE - 2.7}:d=2.7[mus];"
                 # il timpano: più basso e più lungo, con una coda che rimbomba nel nero
                 f"[2:a]aformat=sample_rates=48000:channel_layouts=stereo,lowshelf=f=120:g=6,"
                 f"aecho=0.8:0.6:180|420:0.35|0.2,volume={db}dB,adelay={int(quando * 1000)}:all=1[tim];"
                 f"[mus][tim]amix=inputs=2:normalize=0:duration=first[out];"
                 # il nero in testa (fotogrammi esatti; concatenare un pezzo nero a parte sballava i tempi)
                 f"[0:v]tpad=start={round(NERO * FPS)}:color=black[v]")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-i", MUSICA, "-i", colpo,
                        "-filter_complex", audio, "-map", "[v]", "-map", "[out]",
                        "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p",
                        "-c:a", "aac", "-b:a", "256k",
                        "-shortest", "-movflags", "+faststart", OUT], check=True)
    print(f"Scritto {OUT}")
    unici = sorted(set(mancanti), key=mancanti.index)
    print(f"Riprese da girare ({len(unici)}): " + ", ".join(unici))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Montaggio del trailer della demo (docs/trailer_spiegato.md, tabella "Montaggio sulla musica"): riprese del gioco
sulla musica intera, ogni taglio sul colpo più vicino della musica.

    python3 tools/trailer_demo.py [uscita.mp4] [--fps 60] [--da 40 --a 60]

--da/--a montano solo un tratto (per le prove), musica compresa. Le scritte usano i font del gioco: Alegreya per le
frasi, Cinzel per le etichette brevi. Tre modi per le scritte:
- cartello: la ripresa sfocata e scurita, la frase al centro (i testi lunghi, da leggere con calma);
- didascalia: la ripresa normale, la frase in basso su una fascia scura (le etichette sopra il gioco);
- nessuna scritta.
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = os.path.join(ROOT, "riprese")
MUSICA = os.path.join(R, "musica/demo_trailer.wav")
LOGO = os.path.join(ROOT, "art_src/menu/logo.png")
TITOLO = os.path.join(ROOT, "riprese/titolo_dipinto.mp4")   # sfondo.png + anima.ogv con la maschera, come il menu del gioco
TESTO = os.path.join(ROOT, "assets/fonts/alegreya/Alegreya.ttf")
TITOLI = os.path.join(ROOT, "assets/fonts/cinzel/Cinzel.ttf")
W, H = 1920, 1080
FINE = 158.2
AVORIO, ORO = (232, 220, 192), (217, 164, 65)

_a = sys.argv[1:]


def _opt(nome, tipo, default):
    if nome in _a:
        i = _a.index(nome)
        v = tipo(_a[i + 1])
        del _a[i:i + 2]
        return v
    return default


FPS = _opt("--fps", int, 60)
DA = _opt("--da", float, 0.0)
A = _opt("--a", float, FINE)
OUT = _a[0] if _a else os.path.join(ROOT, "riprese/montaggio/trailer_demo.mp4")


# --- i colpi della musica -------------------------------------------------------------------------------------
def colpi():
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", MUSICA, "-ac", "1", "-ar", "8000", "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.int16).astype(np.float32) / 32768
    n = len(x) // 80
    e = np.log(np.sqrt((x[:n * 80].reshape(n, 80) ** 2).mean(1)) + 1e-4)
    return np.maximum(0, np.diff(e, prepend=e[0]))  # salita del volume ogni 10 ms


FLUX = colpi()


def sul_colpo(t, raggio=0.25):
    if 140 < t < 146.5:
        raggio = 0.1   # la raffica di arene: un taglio per battito, senza scivolare
    """Il tempo t spostato sul colpo più forte entro ±raggio secondi."""
    a, b = int((t - raggio) * 100), int((t + raggio) * 100)
    return (a + int(np.argmax(FLUX[a:b]))) / 100


# --- la sequenza ----------------------------------------------------------------------------------------------
# (tempo, ripresa, secondo d'inizio nella ripresa, scritta). Tempo con "~" davanti = da spostare sul colpo.
# scritta: None, ("cartello", testo), ("didascalia", testo, sopratitolo), ("diviso", ripresa2, inizio2).
EN = {   # le scritte corte (Danilo), una frase ciascuna
    "h1": "You will die.",
    "h2": "You will die again.",
    "h3": "But sooner or later,\nyou will learn to survive.",
    "g": "A '90s-style action RPG,\nwith modern mechanics.",
    "r2": "Pay the innkeeper, and he will tell you about the Seals.",
    "f1": "Read your enemy.\nParry, dodge, strike.",
    1: "Four Seals. One lies buried in the Ruins.",
    3: "Only one lair holds the Seal.",
    5: "The dead learn your moves.",
    6: "Losing has a price, and you will see it up close.",
    "c1": "Fight for the loot. Grow stronger.",
    7: "Rest, gear up and play dice.",
    8: "Sell what you don't need.",
    9: "In the storm, fight at your own peril.",
    10: "The most dangerous enemy often wears armour just like yours.",
    "p1": "In the demo, your rival is a bot.\nIn the full game, you can play with or against your friends.",
    11: "Four lands. Up to four players.",
    "11b": "Allies... for as long as it suits you.",
    12: "The first Seal awaits you in the Ruins. Play the demo for free.",
}


def C(n):
    return ("cartello", EN[n])


def N(testo):   # una frase d'oro su nero, senza ripresa
    return ("nero", testo)


def D(testo, sopra="", parte=""):
    """parte: "primo", "mezzo" o "ultimo" quando la scritta resta su più riprese (sfuma solo agli estremi)."""
    return ("didascalia", testo, sopra, parte)


SEQ = [
    # 0. l'aggancio (Danilo): su nero una frase d'oro, poi la scena; morirai, morirai ancora, imparerai
    (0.0, None, 0, N(EN["h1"])),
    (1.21, "fin_caduto_vivo_6.mp4", 8.0, None),                          # il Caduto ti infilza, sul primo colpo
    (3.4, None, 0, N(EN["h2"])),
    (4.6, "fin_spettro_nuovo.mp4", 14.2, None),                          # lo Spettro strappa l'anima
    (6.2, None, 0, N(EN["h3"])),
    (8.5, "tana_liv3_vittoria.mp4", 24.9, None),                         # e alla fine il Caduto cade
    # 1. THE RUINS: dove sei, cosa cerchi, come lo trovi, cosa ti aspetta
    (11.3, None, 0, N(EN["g"])),                                          # che gioco è (Danilo), su nero
    (14.12, "mappa_demo.mp4", 2.0, D("", "The Ruins")),                   # a cavallo nelle Rovine: il titolo del blocco
    (16.5, "mappa_demo.mp4", 4.38, None),                                 # stessa cavalcata, senza stacco
    ("~18.3", "osservatorio_demo.mp4", 0.0, C(1)),                       # i quattro Sigilli
    ("~24.3", "taverna_voce_sigillo.mp4", 0.5, D(EN["r2"], parte="primo")),   # il percorso del Sigillo
    ("~26.9", "diario.mp4", 5.0, D(EN["r2"], parte="mezzo")),
    ("~29.0", "mappa_tana_segnata.mp4", 6.0, D(EN["r2"], parte="ultimo")),
    ("~31.26", "tana_liv1_difficile.mp4", 5.0, C(3)),                     # la tana
    ("~35.3", "bottino_sigillo.mp4", 11.7, None),                         # il Sigillo preso dal bottino
    ("~38.4", "tempesta_arrivo.mp4", 3.0, D(EN[9])),                      # la tempesta
    ("~43.0", "tempesta_tana.mp4", 6.0, None),
    # 2. il combattimento: una frase su nero (Danilo), poi le mosse, le tane, i morti che imparano, le esecuzioni
    (44.6, None, 0, N(EN["f1"])),
    ("~47.10", "mossa_parata.mp4", 0.4, D("", "Parry")),                   # sulla parte piena
    (50.1, "mossa_schivata.mp4", 0.0, D("", "Dodge")),
    (53.1, "mossa_spallata.mp4", 0.0, D("", "Shoulder bash")),
    (56.1, "mossa_colpo_pesante.mp4", 0.0, D("", "Heavy attack")),         # prima dello stendardo VICTORY
    (58.9, "tana_liv1_difficile.mp4", 14.0,
     D("They come in packs. Don't let them overwhelm you.", "Lair level 1")),
    (63.1, "tana_liv2_vittoria.mp4", 10.0, D("One after another, no time to breathe.", "Lair level 2")),
    (67.3, "tana_liv3_vittoria.mp4", 8.0, D("Only one. You'll be grateful for that.", "Lair level 3")),
    (71.5, "parata_caduto_1.mp4", 0.0, C(5)),                               # i morti imparano
    (76.3, "tana_liv1_facile.mp4", 8.0, ("diviso", "tana_liv1_difficile.mp4", 7.0)),   # facile e difficile, in fondo
    # 3. GROW STRONGER: il bottino, lo zaino, il villaggio e le sue botteghe, i dadi dell'oste
    ("~85.54", None, 0, N("GROW STRONGER")),                               # sulla pausa della musica
    (87.7, "tana_liv2_vittoria.mp4", 41.8, D(EN["c1"], parte="primo")),   # l'ultimo colpo allo Spettro, VICTORY, il bottino
    (93.6, "zaino_indossa.mp4", 1.0, D(EN["c1"], parte="ultimo")),        # indossi lo scudo, salgono i numeri
    (97.6, "villaggio_piazza_castello.mp4", 0.5, C(7)),                    # il villaggio
    (101.3, "villaggio_armaiolo_acquisto.mp4", 3.0, D("", "Armourer")),
    (103.8, "villaggio_maniscalco_acquisto.mp4", 2.0, D("", "Farrier")),
    ("~106.11", "villaggio_pozioni.mp4", 6.0, D("", "Potion seller")),
    (108.6, "villaggio_dadi.mp4", 39.5, D("", "Innkeeper's dice")),       # i dadi dell'oste: "You win 50"
    (112.9, "zaino_indossa.mp4", 5.3, D(EN[8])),                          # vendi scudo e spada: le monete salgono
    # 4. PvPvE: l'altro cavaliere; nella demo un bot, nel gioco completo gli amici
    ("~117.4", None, 0, N("PvPvE")),
    (119.3, "tancredi_avvicinamento.mp4", 0.5, D(EN[10])),                  # il cavaliere che aspetta
    ("~124.5", "tancredi_vittoria.mp4", 4.0, D(EN["p1"])),
    ("~132.0", "arene_auto/palude_3.mp4", 11.0, C(11)),                  # 11. il gioco completo, nel calo
    ("~135.3", "arene_auto/tana_foresta_3.mp4", 11.0, C("11b")),
    ("~138.57", "arene_auto/monti_2.mp4", 11.3, None),                   # sulla parte forte: il troll sul ponte
] + [  # poi un'arena delle altre terre per battito (registrate da sole: Godot --write-movie, --bot, UI_ARENA)
    (f"~{140.28 + k * 0.57:.2f}", f"arene_auto/{f}.mp4", ini, None) for k, (f, ini) in enumerate([
        ("tana_palude_2", 11.5), ("tana_monti_2", 11.5), ("foresta_2", 11.5), ("tana_palude_3", 11.5),
        ("monti_3", 12.0), ("tana_foresta_1", 12.0), ("palude_2", 11.6), ("tana_monti_3", 11.5),
        ("foresta_3", 12.0), ("tana_monti_1", 11.5)])
] + [
    ("~145.98", "terre_duello_foresta.mp4", 12.6, None),              # l'esecuzione con la mazza, poi il nero
    (151.63, None, 0, None),
    ("~152.44", "TITOLO", 0.0, C(12)),                                     # 12. chiusura sul colpo finale
]
SFUMA = (150.9, 151.6)   # l'ultima ripresa sfuma al nero in questo tratto


def tempi():
    out = []
    for t, *resto in SEQ:
        if isinstance(t, str):
            t = sul_colpo(float(t[1:]))
        out.append((t, *resto))
    return out


# --- le scritte (PNG trasparenti a schermo intero) ------------------------------------------------------------
def font(path, size, peso="Regular"):
    f = ImageFont.truetype(path, size)
    f.set_variation_by_name(peso)
    return f


def a_capo(testo, f, larghezza):
    righe, riga = [], ""
    for parola in testo.split():
        prova = (riga + " " + parola).strip()
        if f.getlength(prova) <= larghezza or not riga:
            riga = prova
        else:
            righe.append(riga)
            riga = parola
    return righe + [riga]


def scrivi(d, righe, f, y, colore, interlinea):
    for r in righe:
        w = f.getlength(r)
        d.text(((W - w) / 2, y), r, font=f, fill=colore)
        y += interlinea
    return y


def con_bagliore(strato, raggio=10, forza=0.55):
    """Un bagliore oro morbido sotto le lettere."""
    a = strato.getchannel("A").filter(ImageFilter.GaussianBlur(raggio))
    alone = Image.new("RGBA", strato.size, ORO + (0,))
    alone.putalpha(a.point(lambda v: int(v * forza)))
    return Image.alpha_composite(alone, strato)


def png_cartello(testo, out):
    """Le frasi stanno tutte in basso, come le didascalie: un solo posto dove leggere."""
    png_didascalia(testo, None, out)


def png_nero(testo, out):
    """Una frase d'oro al centro, su nero (l'aggancio): Cinzel, come i titoli del gioco."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    f = font(TITOLI, 66, "Bold")
    righe = [r for riga in testo.split("\n") for r in a_capo(riga, f, 1500)]   # "\n": a capo voluto
    inter = 92
    scrivi(ImageDraw.Draw(img), righe, f, (H - inter * len(righe)) / 2 - 8, ORO + (255,), inter)
    con_bagliore(img, 10, 0.5).save(out)


def png_didascalia(testo, sopra, out):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # fascia scura in basso, sfumata verso l'alto
    fascia = np.zeros((H, W, 4), np.uint8)
    y0 = H - 300
    alfa = np.clip((np.arange(H) - y0) / 170, 0, 1) * 200
    fascia[..., 3] = alfa[:, None].astype(np.uint8)
    img = Image.alpha_composite(img, Image.fromarray(fascia, "RGBA"))
    testo_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(testo_img)
    f = font(TESTO, 50, "Medium")
    righe = [r for riga in testo.split("\n") for r in a_capo(riga, f, 1500)] if testo else []   # "\n": a capo voluto
    inter = 66
    y = H - 70 - inter * len(righe)
    if sopra and not testo:
        fs = font(TITOLI, 64, "Bold")
        s = sopra.upper()
        d.text(((W - fs.getlength(s)) / 2, H - 150), s, font=fs, fill=ORO + (255,))
    elif sopra:
        fs = font(TITOLI, 30, "Bold")
        s = sopra.upper()
        d.text(((W - fs.getlength(s)) / 2, y - 46), s, font=fs, fill=ORO + (255,))
    scrivi(d, righe, f, y, AVORIO + (255,), inter)
    Image.alpha_composite(img, con_bagliore(testo_img, 8, 0.45)).save(out)


def png_chiusura(testo, out):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # velo scuro a destra, dove stanno logo e scritte
    velo = np.zeros((H, W, 4), np.uint8)
    velo[..., 3] = (np.clip((np.arange(W) - 700) / 600, 0, 1) * 170)[None, :].astype(np.uint8)
    img = Image.alpha_composite(img, Image.fromarray(velo, "RGBA"))
    logo = Image.open(LOGO).convert("RGBA")
    lw = 900
    logo = logo.resize((lw, round(logo.height * lw / logo.width)), Image.LANCZOS)
    cx = 1390
    img.alpha_composite(logo, (cx - lw // 2, 170))
    t = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    f = font(TESTO, 44, "Medium")
    y = 170 + logo.height + 40
    for r in [x for frase in testo.replace(". ", ".\n").split("\n") for x in a_capo(frase, f, 900)]:
        d.text((cx - f.getlength(r) / 2, y), r, font=f, fill=AVORIO + (255,))
        y += 58
    fu = font(TITOLI, 46, "Bold")
    url = "erbrucaliffo.itch.io/knightday"
    d.text((cx - fu.getlength(url) / 2, y + 50), url, font=fu, fill=ORO + (255,))
    fp = font(TESTO, 32)
    pl = "Windows  ·  macOS  ·  Linux"
    d.text((cx - fp.getlength(pl) / 2, y + 125), pl, font=fp, fill=(200, 190, 170, 255))
    Image.alpha_composite(img, con_bagliore(t, 8, 0.4)).save(out)


# --- i pezzi --------------------------------------------------------------------------------------------------
ENC = ["-an", "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p"]
NORM = f"fps={{fps}},scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},setsar=1"


def pezzo(tmp, i, t0, t1, ripresa, inizio, scritta, out):
    n = round(t1 * FPS) - round(t0 * FPS)
    dur = n / FPS
    norm = NORM.format(fps=FPS)
    if ripresa is None:
        cmd = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=black:s={W}x{H}:r={FPS}:d={dur}"]
        fc = "[0:v]null[v]"
    else:
        src = TITOLO if ripresa == "TITOLO" else os.path.join(R, ripresa)
        cmd = ["ffmpeg", "-v", "error", "-y", "-ss", str(inizio), "-t", str(dur + 0.5), "-i", src]
        fc = f"[0:v]{norm}[v]"
    if scritta and scritta[0] == "diviso":
        cmd += ["-ss", str(scritta[2]), "-t", str(dur + 0.5), "-i", os.path.join(R, scritta[1])]
        # ogni metà taglia i lati della ripresa (dove non c'è nessuno) così resta alta 760 e le bande nere sono piccole
        def half(x):
            return (f"fps={FPS},scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},crop=1350:{H}:{x}:0,"
                    f"scale=948:760,pad=948:{H}:0:(oh-ih)/2:color=0x0b0907")
        etich = os.path.join(tmp, f"{i:03d}_e.png")
        img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        fs = font(TITOLI, 40, "Bold")
        for x, s in ((W / 4, "EASY"), (3 * W / 4, "HARD")):
            d.text((x - fs.getlength(s) / 2, 92), s, font=fs, fill=ORO + (255,))
        con_bagliore(img, 8, 0.6).save(etich)
        cmd += ["-loop", "1", "-framerate", str(FPS), "-i", etich]
        fc = (f"[0:v]{half(0)}[l];[1:v]{half(570)}[r];color=0x0b0907:s=24x{H}:r={FPS}[sep];"
              f"[l][sep][r]hstack=3,setsar=1[s];[2:v]format=rgba[e];[s][e]overlay=shortest=1[v]")
    elif scritta:
        png = os.path.join(tmp, f"{i:03d}.png")
        if ripresa == "TITOLO":
            png_chiusura(scritta[1], png)
            sotto = "[v]"
            alfa = "fade=t=in:st=0.15:d=0.5:alpha=1"
        elif scritta[0] == "nero":
            png_nero(scritta[1], png)
            sotto = "[v]"
            alfa = f"fade=t=in:st=0.1:d=0.3:alpha=1,fade=t=out:st={dur - 0.3:.3f}:d=0.25:alpha=1"
        elif scritta[0] == "cartello":
            png_cartello(scritta[1], png)
            fc = f"[0:v]{norm},eq=brightness=-0.03[v]"
            sotto = "[v]"
            fine = min(dur, 3.8)
            alfa = f"fade=t=in:st=0.2:d=0.4:alpha=1,fade=t=out:st={fine - 0.45:.3f}:d=0.4:alpha=1"
        else:
            png_didascalia(scritta[1], scritta[2], png)
            sotto = "[v]"
            parte = scritta[3] if len(scritta) > 3 else ""
            dentro = "fade=t=in:st=0.15:d=0.35:alpha=1" if parte in ("", "primo") else ""
            fuori = f"fade=t=out:st={dur - 0.35:.3f}:d=0.25:alpha=1" if parte in ("", "ultimo") else ""
            alfa = ",".join(x for x in (dentro, fuori) if x) or "null"
        cmd += ["-loop", "1", "-framerate", str(FPS), "-i", png]
        fc += f";[1:v]format=rgba,{alfa}[t];{sotto}[t]overlay=shortest=1[v2]"
        fc = fc.replace("[v2]", "[vo]")
        cmd += ["-filter_complex", fc, "-map", "[vo]"]
        return cmd + ENC + ["-r", str(FPS), "-frames:v", str(n), out], n
    # sfumatura al nero sul finale
    if ripresa and t0 < SFUMA[1] <= t1 + 0.01:
        st = max(0.0, SFUMA[0] - t0)
        fc = fc.replace("[v]", "[w]") + f";[w]fade=t=out:st={st:.3f}:d={SFUMA[1] - max(SFUMA[0], t0):.3f}[v]"
    cmd += ["-filter_complex", fc, "-map", "[v]"]
    return cmd + ENC + ["-r", str(FPS), "-frames:v", str(n), out], n


def main():
    seq = tempi()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    print("Tagli (sul colpo):")
    for t, rip, ini, scr in seq:
        print(f"  {int(t // 60)}:{t % 60:05.2f}  {rip or 'nero'}" + (f"  [{scr[0]}]" if scr else ""))
    with tempfile.TemporaryDirectory() as tmp:
        parti = []
        for i, (t0, rip, ini, scr) in enumerate(seq):
            t1 = seq[i + 1][0] if i + 1 < len(seq) else FINE
            if t1 <= DA or t0 >= A:
                continue
            out = os.path.join(tmp, f"{i:03d}.mp4")
            cmd, n = pezzo(tmp, i, t0, t1, rip, ini, scr, out)
            subprocess.run(cmd, check=True)
            fatti = int(subprocess.run(["ffprobe", "-v", "error", "-count_frames", "-select_streams", "v:0",
                                        "-show_entries", "stream=nb_read_frames", "-of", "csv=p=0", out],
                                       capture_output=True, text=True).stdout.strip() or 0)
            if fatti != n:
                sys.exit(f"{t0:.2f} s ({rip}): {fatti} fotogrammi invece di {n}: ripresa troppo corta")
            parti.append((t0, out))
        lista = os.path.join(tmp, "lista.txt")
        with open(lista, "w") as f:
            f.writelines(f"file '{p}'\n" for _, p in parti)
        video = os.path.join(tmp, "video.mp4")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy",
                        video], check=True)
        inizio = parti[0][0]
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-ss", str(inizio), "-i", MUSICA,
                        "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "256k",
                        "-shortest", "-movflags", "+faststart", OUT], check=True)
    print(f"Scritto {OUT}")


if __name__ == "__main__":
    main()

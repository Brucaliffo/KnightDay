#!/usr/bin/env python3
"""Montaggio grezzo del teaser "Un altro giorno" (docs/teaser_un_altro_giorno.md).

Solo immagini: tagli, cartelli GIORNO, sottotitoli del Custode come segnaposto, logo e chiusura Steam.
Musica e voce si aggiungono dopo. Uso:

    python3 tools/teaser_montaggio.py [uscita.mp4] [--sub it|en|none]

--sub: lingua dei sottotitoli impressi nel video (predefinita it; none = video pulito, per YouTube con i .srt).
Accanto all'uscita scrive sempre i sottotitoli a parte: <uscita>.it.srt e <uscita>.en.srt.

Legge le clip da art_src/teaser/clip_1080/, scrive in art_src/teaser/montaggio/grezzo.mp4.
"""
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLIP = os.path.join(ROOT, "art_src/teaser/clip_1080")
LOGO = os.path.join(ROOT, "art_src/menu/logo.png")
_args = sys.argv[1:]
LINGUA = "it"
if "--sub" in _args:
    i = _args.index("--sub")
    LINGUA = _args[i + 1]
    del _args[i:i + 2]
assert LINGUA in ("it", "en", "none"), LINGUA
OUT = _args[0] if _args else os.path.join(ROOT, "art_src/teaser/montaggio/grezzo.mp4")
FONT = "/System/Library/Fonts/Supplemental/Baskerville.ttc"
W, H, FPS = 1920, 1080, 24


def clip(nome, inizio, durata, sub=None, velocita=1.0, al_nero=0.0):
    """al_nero: secondi di dissolvenza al nero alla fine della clip."""
    return ("clip", nome, inizio, durata, sub, velocita, al_nero)


def nero(durata, testo=None, piccolo=None, sub=None):
    return ("nero", durata, testo, piccolo, sub)


def giorno(n, durata):
    # solo in inglese, come la voce: n = "1,337"
    return nero(durata, f"DAY {n}")


# (tipo, ...) in ordine di montaggio. Tempi in secondi dentro la clip a 1080p.
SEQUENZA = [
    # Atto I
    nero(2.0),
    giorno("1,337", 1.5),
    clip("K02a_risveglio", 0.5, 4.0, "Ancora tu."),
    clip("K04_torre", 1.0, 7.0, "Ogni mattina la palude ti restituisce."),
    # Atto II
    clip("K06_pov_melmoide", 0.5, 3.1),
    nero(0.4),
    clip("K02b_pugni", 1.6, 3.0, "Hm."),
    giorno("1,338", 1.0),
    clip("K07_pov_annegato", 0.4, 2.3),
    clip("K07_pov_annegato", 3.4, 0.5),  # salta il tratto in cui la campana rimpicciolisce
    giorno("1,341", 0.8),
    clip("K10_pov_lupo", 2.4, 2.5),
    giorno("1,344", 0.8),
    clip("K12_pov_troll", 2.6, 2.35),
    nero(0.6),
    clip("K02c_rassegnato", 0.3, 4.5, "Ti hanno ucciso in tutti i modi che conoscono."),
    # Atto III
    clip("K16_crocevia", 3.0, 7.0, "Non tutti sono tuoi nemici. Sono come te."),
    clip("K17_lotta_fango", 1.0, 3.0),
    clip("K18_bottino", 0.3, 4.0, "...Eppure."),
    clip("K19a_corvo", 0.6, 3.0),
    # la battuta dei casati parte sul cervo e finisce sugli scatti: il sottotitolo la copre tutta
    clip("K19b_cervo", 0.6, 2.5, "Quattro casati. Quattro Sigilli. Una sola porta."),
    clip("K19c_torre", 0.6, 2.5, "Quattro casati. Quattro Sigilli. Una sola porta."),
    # K04b: tutti e quattro guardano la stessa luce, a scatti
    clip("K04_torre", 9.3, 0.65, "Quattro casati. Quattro Sigilli. Una sola porta."),
    clip("K19a_corvo", 4.35, 0.65, "Quattro casati. Quattro Sigilli. Una sola porta."),
    clip("K19b_cervo", 4.35, 0.65, "Quattro casati. Quattro Sigilli. Una sola porta."),
    clip("K19c_torre", 4.35, 0.65, "Quattro casati. Quattro Sigilli. Una sola porta."),
    # Atto IV
    giorno("1,346", 1.5),
    clip("K02d_si_alza", 0.5, 4.0),
    # il quadro sfuma al nero ma il sottotitolo resta finché il Custode parla; "See you tomorrow" nel buio,
    # e solo dopo il logo
    clip("K20_verso_torre", 0.0, 7.5, "Uccidi. O muori. Hai tutto il tempo del mondo.", velocita=0.65,
         al_nero=1.5),
    nero(2.6, sub="A domani."),
    # il logo del gioco che emerge dal nero, poi piano piano la scritta sotto
    ("logo", 8.5),
]

# Look "dipinto" (scelto il 30/11): animazione a 12 fps come a mano, dettagli ammorbiditi in pennellate (bilateral),
# un filo d'inchiostro sui contorni, grana di carta in luce morbida, colore un po' più caldo. Solo sulle clip:
# cartelli, sottotitoli e logo restano puliti.
LOOK = ("fps=12,bilateral=sigmaS=6:sigmaR=0.1,format=gbrp,split[p][e];"
        "[e]hue=s=0,edgedetect=low=0.1:high=0.25,negate[ink];"  # hue=s=0, non format=gray: gray spegne il colore
        "[p][ink]blend=all_mode=multiply:all_opacity=0.3[c];"
        "[1:v]fps=12,format=gbrp[k];[c][k]blend=all_mode=softlight:all_opacity=0.35,"
        "eq=saturation=0.95:contrast=1.04,colorbalance=rh=0.04:bh=-0.05,noise=alls=5:allf=t,vignette=PI/6,fps={fps}")


def carta(tmp):
    """Grana di carta: rumore fisso, appena sfocato."""
    p = os.path.join(tmp, "carta.png")
    if not os.path.exists(p):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i",
                        f"color=c=0x808080:s={W}x{H},noise=alls=70:allf=u,gblur=sigma=1.2,format=gray,eq=contrast=1.6",
                        "-frames:v", "1", p], check=True)
    return p


COMUNE = ["-r", str(FPS), "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p"]


def testo(tmp, i, s, nome):
    p = os.path.join(tmp, f"{i:03d}_{nome}.txt")
    with open(p, "w") as f:
        f.write(s)
    return p


# i sottotitoli in SEQUENZA sono in italiano; qui la battuta inglese, come la dice il Custode
EN = {
    "Ancora tu.": "You again.",
    "Ogni mattina la palude ti restituisce.": "Every morning, the marsh gives you back.",
    "Hm.": "Hm.",
    "Ti hanno ucciso in tutti i modi che conoscono.": "They have killed you in every way they know.",
    "Non tutti sono tuoi nemici. Sono come te.": "Not all of them are your enemies. They are just like you.",
    "...Eppure.": "...And yet.",
    "Quattro casati. Quattro Sigilli. Una sola porta.": "Four houses. Four Seals. One door.",
    "Uccidi. O muori. Hai tutto il tempo del mondo.": "Kill. Or die. You have all the time in the world.",
    "A domani.": "See you tomorrow.",
}


def traduci(s, lingua):
    return EN[s] if lingua == "en" else s


def sottotitolo(tmp, i, s):
    if LINGUA == "none":
        return ""
    t = testo(tmp, i, traduci(s, LINGUA), "sub")
    return (f",drawtext=fontfile={FONT}:textfile={t}:fontsize=46:fontcolor=white:"
            f"shadowcolor=black@0.8:shadowx=2:shadowy=2:x=(w-text_w)/2:y=h-130")


def segmento(tmp, i, seg):
    out = os.path.join(tmp, f"{i:03d}.mp4")
    tipo = seg[0]
    if tipo == "clip":
        _, nome, inizio, durata, sub, vel, al_nero = seg
        src = os.path.join(CLIP, f"{nome}_1080.mp4")
        sorgente = durata * vel
        vf = f"[0:v]setpts=PTS/{vel},fps={FPS},scale={W}:{H}," + LOOK.format(fps=FPS)
        if al_nero:  # prima del sottotitolo, così la scritta non sfuma insieme al quadro
            vf += f",fade=t=out:st={durata - al_nero}:d={al_nero}"
        if sub:
            vf += sottotitolo(tmp, i, sub)
        cmd = ["ffmpeg", "-v", "error", "-y", "-ss", f"{inizio}", "-t", f"{sorgente}", "-i", src,
               "-loop", "1", "-i", carta(tmp), "-filter_complex", vf, "-t", f"{durata}"] + COMUNE + [out]
    elif tipo == "nero":
        _, durata, grande, piccolo, sub = seg
        vf = "null"
        if grande:
            g = testo(tmp, i, grande, "g")
            vf = (f"drawtext=fontfile={FONT}:textfile={g}:fontsize=84:fontcolor=0xE8DCC0:"
                  f"x=(w-text_w)/2:y=(h-text_h)/2-30")
        if piccolo:
            p = testo(tmp, i, piccolo, "p")
            vf += (f",drawtext=fontfile={FONT}:textfile={p}:fontsize=36:fontcolor=0xE8DCC0@0.6:"
                   f"x=(w-text_w)/2:y=(h-text_h)/2+60")
        if sub:
            vf += sottotitolo(tmp, i, sub)
        cmd = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=black:s={W}x{H}:r={FPS}:d={durata}",
               "-vf", vf] + COMUNE + [out]
    elif tipo == "logo":
        durata = seg[1]
        t = testo(tmp, i, "Coming soon on Steam", "logo")
        # logo: compare in 2,5 s; scritta: compare piano da 3,5 s a 6 s, piccola e tenue
        fc = (f"color=black:s={W}x{H}:r={FPS}:d={durata}[bg];"
              f"[0:v]scale=1150:-1,format=rgba,fade=t=in:st=0:d=2.5:alpha=1[lg];"
              f"[bg][lg]overlay=x=(W-w)/2:y=(H-h)/2-70:shortest=1,"
              f"drawtext=fontfile={FONT}:textfile={t}:fontsize=40:fontcolor=0xE8DCC0:"
              f"alpha='if(lt(t,3.5),0,min(0.75,(t-3.5)/2.5*0.75))':x=(w-text_w)/2:y=h/2+210[v]")
        cmd = ["ffmpeg", "-v", "error", "-y", "-loop", "1", "-framerate", str(FPS), "-t", f"{durata}", "-i", LOGO,
               "-filter_complex", fc, "-map", "[v]", "-t", f"{durata}"] + COMUNE + [out]
    else:
        raise ValueError(tipo)
    # fotogrammi esatti per ogni segmento: senza, gli arrotondamenti si sommano e la voce (tempi in teaser_audio.py)
    # scivola fuori sincrono
    cmd = cmd[:-1] + ["-frames:v", str(round(durata * FPS)), out]
    subprocess.run(cmd, check=True)
    return out


def scrivi_srt():
    """Sottotitoli a parte (per YouTube): stessi tempi di quelli impressi, battute uguali consecutive unite."""
    righe, t = [], 0
    for seg in SEQUENZA:
        durata = seg[3] if seg[0] == "clip" else seg[1]
        sub = seg[4] if seg[0] in ("clip", "nero") else None
        fine = t + round(durata * FPS) / FPS
        if sub and righe and righe[-1][2] == sub and abs(righe[-1][1] - t) < 1e-6:
            righe[-1][1] = fine
        elif sub:
            righe.append([t, fine, sub])
        t = fine

    def ts(x):
        ms = round(x * 1000)
        return f"{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}"

    base = os.path.splitext(OUT)[0]
    for lingua in ("it", "en"):
        with open(f"{base}.{lingua}.srt", "w") as f:
            for n, (a, b, s) in enumerate(righe, 1):
                f.write(f"{n}\n{ts(a)} --> {ts(b)}\n{traduci(s, lingua)}\n\n")


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        parti = [segmento(tmp, i, s) for i, s in enumerate(SEQUENZA)]
        lista = os.path.join(tmp, "lista.txt")
        with open(lista, "w") as f:
            f.writelines(f"file '{p}'\n" for p in parti)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista,
                        "-c", "copy", "-movflags", "+faststart", OUT], check=True)
    scrivi_srt()
    dur = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", OUT],
                         capture_output=True, text=True).stdout.strip()
    print(f"Scritto {OUT} ({float(dur):.1f} s)")


if __name__ == "__main__":
    main()

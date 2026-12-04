#!/usr/bin/env python3
"""Audio del montaggio grezzo del teaser: musica provvisoria, effetti e voce del Custode.

    python3 tools/teaser_audio.py [video.mp4] [uscita.mp4]

Prende art_src/teaser/montaggio/grezzo.mp4 (da tools/teaser_montaggio.py) e scrive grezzo_audio.mp4.
I tempi qui sotto sono quelli del montaggio: se cambia SEQUENZA in teaser_montaggio.py, vanno ritoccati.
Musica: il brano Suno "Un altro giorno" (scheda 19), continuo, con una sola dissolvenza lunga verso il finale.
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "art_src/teaser")
SUNO = os.path.join(ROOT, "art_src/suoni/suno")
SFX = os.path.join(ROOT, "art_src/suoni/elevenlabs")
VOCE = os.path.join(T, "voce")
VIDEO = sys.argv[1] if len(sys.argv) > 1 else os.path.join(T, "montaggio/grezzo.mp4")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(T, "montaggio/grezzo_audio.mp4")

# (quando, file, guadagno dB, inizio nel file, durata, dissolvenza in, dissolvenza out)
TEMA = f"{SUNO}/trailer/Un altro giorno.wav"  # scheda 19 di docs/musiche_suno.md
MUSICA = [
    # il brano di seguito dall'inizio alla fine, senza tagli: l'intro sul risveglio e la torre, i tamburi (14 s del
    # brano) che entrano sul taglio al Melmoide; sfuma piano sotto il logo
    (1.5, TEMA, -2, 1.0, 83.6, 1.0, 6.0),
]

EFFETTI = [
    (0.0, f"{SFX}/rane_1.mp3", -6, 0, 8.0, 0.5, 3.0),
    (4.2, f"{SFX}/rinascita_1.mp3", -4, 0, 4.0, 0, 1.0),
    (17.55, f"{SFX}/impatto_mazza_1.mp3", -2, 0, 2.0, 0, 0.8),      # Melmoide
    (18.0, f"{SFX}/rinascita_1.mp3", -6, 0, 3.0, 0, 1.0),
    (24.75, f"{SFX}/impatto_mazza_2.mp3", -1, 0, 2.0, 0, 0.8),      # campana
    (28.05, f"{SFX}/impatto_ascia_1.mp3", -2, 0, 2.0, 0, 0.8),      # lupo
    (31.2, f"{SFX}/impatto_mazza_1.mp3", -1, 0, 2.0, 0, 0.8),       # troll
    (31.9, f"{SFX}/rinascita_1.mp3", -8, 0, 4.0, 0, 1.5),
    (36.35, f"{SFX}/vento_a.mp3", -6, 0, 7.5, 1.0, 1.0),            # crocevia: solo vento
    (41.6, f"{SFX}/sguaina_1.mp3", -3, 0, 1.5, 0, 0.3),
    (47.0, f"{SFX}/sigillo_preso_1.mp3", -5, 0, 4.0, 0, 1.0),
    (50.9, f"{SFX}/rinascita_1.mp3", -7, 0, 3.0, 0, 1.0),
    (53.8, f"{SFX}/rinascita_1.mp3", -9, 0, 2.5, 0, 1.0),
    (56.3, f"{SFX}/rinascita_1.mp3", -9, 0, 2.5, 0, 1.0),
    (62.9, f"{SFX}/rinascita_1.mp3", -4, 0, 3.0, 0, 1.0),
    (65.0, f"{SFX}/luce_a.mp3", -6, 0, 2.0, 0, 0.8),                # luce dalla bisaccia
    (80.5, f"{SFX}/rane_1.mp3", -8, 0, 4.6, 1.5, 2.0),              # chiusura: la palude, come all'inizio
]

# (quando, file) — varianti scelte in art_src/teaser/voce/ (a/b)
VOCI = [
    (5.4, "1_you_again_a.mp3"),
    (9.2, "2_marsh_a.mp3"),
    (19.6, "3_hm_a.mp3"),
    (32.6, "4_killed_a.mp3"),
    (37.0, "6b_notall_b.mp3"),
    (47.6, "5_and_yet_a.mp3"),
    (53.3, "7_houses_b.mp3"),
    (66.45, "8_kill_b.mp3"),
    (74.4, "9_tomorrow_a.mp3"),  # nel nero, finita la frase prima; il logo arriva dopo
]


def main():
    ins, f, music, sfx, voice = [], [], [], [], []
    n = 0

    def pezzo(path, quando, db, inizio, durata, fin, fout, lista, extra=""):
        nonlocal n
        ins.extend(["-i", path])
        chain = f"[{n + 1}:a]atrim=start={inizio}:duration={durata},asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo{extra}"
        if fin:
            chain += f",afade=t=in:d={fin}"
        if fout:
            chain += f",afade=t=out:st={max(0, durata - fout)}:d={fout}"
        chain += f",volume={db}dB,adelay={int(quando * 1000)}:all=1[p{n}]"
        f.append(chain)
        lista.append(f"[p{n}]")
        n += 1

    for m in MUSICA:
        pezzo(m[1], *m[0:1], *m[2:], lista=music)
    for e in EFFETTI:
        pezzo(e[1], e[0], *e[2:], lista=sfx)
    for quando, nome in VOCI:
        # un filo di eco, come sotto la cupola del finale ma più asciutta
        pezzo(os.path.join(VOCE, nome), quando, 2, 0, 30, 0, 0, voice,
              extra=",highpass=f=70,aecho=0.8:0.5:60|140:0.25|0.15")

    f.append(f"{''.join(music)}amix=inputs={len(music)}:normalize=0[mus]")
    f.append(f"{''.join(sfx)}amix=inputs={len(sfx)}:normalize=0[fx]")
    f.append(f"{''.join(voice)}amix=inputs={len(voice)}:normalize=0,apad=whole_dur=120,asplit=2[vo][vokey]")
    # (apad: senza, il compressore smette di far passare la musica quando finisce l'ultima battuta)
    # la musica si abbassa quando parla il Custode
    f.append("[mus][vokey]sidechaincompress=threshold=0.03:ratio=6:attack=40:release=500[musd]")
    f.append("[musd][fx][vo]amix=inputs=3:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11[out]")

    cmd = ["ffmpeg", "-v", "error", "-y", "-i", VIDEO] + ins + [
        "-filter_complex", ";".join(f), "-map", "0:v", "-map", "[out]",
        "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-shortest", "-movflags", "+faststart", OUT]
    subprocess.run(cmd, check=True)
    print(f"Scritto {OUT}")


if __name__ == "__main__":
    main()

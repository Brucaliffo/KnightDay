# The game's music from the Suno downloads: python3 tools/musica.py [name...]
# Reads art_src/suoni/suno/<folder>/<title>.wav (docs/musiche_suno.md), writes assets/audio/musica/<name>.ogg.
#
# A loop: the two moments of the song that sound most alike (same spectrum and rhythm over a few
# seconds) become its start and its end; the cut is joined by a short cross-fade into the bars that
# followed the end, so the loop plays on without a seam. Suno's intro and ending stay out.
# A sting (victory, defeat): leading silence trimmed, a short fade at the end.
# Every track is brought to the same loudness (TARGET_LUFS); the game sets each one's level.
import json, os, re, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft

SRC = "art_src/suoni/suno"
OUT = "assets/audio/musica"
TARGET_LUFS = -18.0
PEAK = -1.0                 # dBFS ceiling: the gain stops short of it (no limiter: it would bend the seam)
XFADE = 0.75                # seconds of cross-fade at the loop's seam
BLOCK = 4.0                 # seconds compared to find the loop's ends
TRACKS = {   # name: (file, kind)
    "mappa_palude": ("mappa/Ciò che affonda, attende.wav", "loop"),
    "mappa_rovine": ("mappa/La pietra ricorda.wav", "loop"),
    "mappa_foresta": ("mappa/Il sangue non dimentica.wav", "loop"),
    "mappa_monti": ("mappa/Sopra ogni tempesta.wav", "loop"),
    "scontro_palude": ("scontri/Annegati.wav", "loop"),
    "scontro_rovine": ("scontri/Ossa e colonne.wav", "loop"),
    "scontro_foresta": ("scontri/Corna e spine.wav", "loop"),
    "scontro_monti": ("scontri/Il martello del Troll.wav", "loop"),
    "scontro_tana_profonda": ("scontri/Il Custode guarda.wav", "loop"),
    "scontro_testimone": ("scontri/Il Testimone.wav", "loop"),
    "duello": ("scontri/Cugini.wav", "loop"),
    "vittoria": ("scontri/La tana è tua.wav", "sting"),
    "sconfitta": ("scontri/In ginocchio.wav", "sting"),
    "taverna": ("Città, castello e Osservatorio/Il Giudizio del Custode.wav", "loop"),
    "castello": ("Città, castello e Osservatorio/Il tuo castello.wav", "loop"),
    "osservatorio": ("Città, castello e Osservatorio/Il Vegliante.wav", "loop"),
    "menu": ("Città, castello e Osservatorio/KnightDay.wav", "loop"),
}


def features(mono, sr, hop):
    """Log band energies per frame (40 bands up to 8 kHz), each frame normalised."""
    _, _, z = stft(mono, sr, nperseg=4096, noverlap=4096 - hop, boundary=None, padded=False)
    mag = np.abs(z)
    freqs = np.linspace(0, sr / 2, mag.shape[0])
    edges = np.geomspace(60, 8000, 41)
    bands = np.stack([mag[(freqs >= lo) & (freqs < hi)].sum(0) for lo, hi in zip(edges[:-1], edges[1:])])
    f = np.log1p(bands * 100).T
    return f - f.mean(1, keepdims=True)


def find_loop(x, sr):
    mono = x.mean(1)
    hop = 1024
    f = features(mono, sr, hop)
    fps = sr / hop
    n = int(BLOCK * fps)
    L = len(mono) / sr

    # Block energy: the norm of the n frames from i.
    e = np.concatenate([[0], np.cumsum((f * f).sum(1))])
    norm = np.sqrt(np.maximum(e[n:] - e[:-n], 1e-12))
    # The start: after the intro; the end: well after it, before Suno's ending.
    a_lo, a_hi = int(4 * fps), int(min(0.3 * L, 40) * fps)
    b_hi = int((L - 8 - BLOCK - XFADE) * fps)
    G = f[a_lo:a_hi + n] @ f.T          # frame-to-frame products, rows from a_lo
    best = (-2.0, 0, 0)
    for a in range(a_lo, a_hi, max(1, int(0.25 * fps))):
        b_lo = a + int(max(0.5 * L, 45) * fps)
        if b_lo >= b_hi:
            continue
        s = np.zeros(b_hi - b_lo)
        for j in range(n):
            s += G[a - a_lo + j, b_lo + j:b_hi + j]
        s /= norm[a] * norm[b_lo:b_hi]
        k = int(s.argmax())
        if s[k] > best[0]:
            best = (float(s[k]), a, b_lo + k)
    score, a, b = best
    a, b = a * hop, b * hop
    # Refine the end to the sample: the waveform after b that best matches the one after a.
    w = 4096
    ref = mono[a:a + w]
    lag = np.arange(-hop, hop)
    cor = [float(np.dot(ref, mono[b + d:b + d + w])) for d in lag]
    b += int(lag[int(np.argmax(cor))])
    return a, b, score


def gain_to(x, sr):
    """Gain (linear) that brings x to TARGET_LUFS, held under the PEAK ceiling."""
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        wavfile.write(t.name, sr, (np.clip(x, -1, 1) * 32767).astype(np.int16))
        r = subprocess.run(["ffmpeg", "-nostats", "-i", t.name, "-af", "ebur128", "-f", "null", "-"],
                           capture_output=True, text=True)
    os.unlink(t.name)
    lufs = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr)[-1])
    g = 10 ** ((TARGET_LUFS - lufs) / 20)
    peak = float(np.abs(x).max())
    return min(g, 10 ** (PEAK / 20) / max(peak, 1e-9)), lufs


def build(name, rel, kind):
    sr, raw = wavfile.read(os.path.join(SRC, rel))
    x = raw.astype(np.float32) / 32768.0
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    info = {"name": name, "source": rel, "kind": kind}
    if kind == "loop":
        a, b, score = find_loop(x, sr)
        X = int(XFADE * sr)
        out = x[a:b].copy()
        t = np.linspace(0, 1, X)[:, None]
        out[:X] = x[a:a + X] * t + x[b:b + X] * (1 - t)   # the bars after the end flow into the start
        info.update(start=round(a / sr, 3), end=round(b / sr, 3), match=round(score, 3))
    else:
        loud = np.abs(x).max(1) > 10 ** (-50 / 20)
        first = int(np.argmax(loud))
        last = len(loud) - int(np.argmax(loud[::-1]))
        out = x[max(0, first - int(0.01 * sr)):last].copy()
        f = min(len(out) // 4, int(0.4 * sr))
        out[-f:] *= np.linspace(1, 0, f)[:, None]
    g, lufs = gain_to(out, sr)
    out *= g
    info.update(length=round(len(out) / sr, 2), lufs_in=round(lufs, 1), gain_db=round(20 * np.log10(g), 1))
    os.makedirs(OUT, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        wavfile.write(t.name, sr, (np.clip(out, -1, 1) * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", "6",
                        os.path.join(OUT, name + ".ogg")], check=True)
    os.unlink(t.name)
    return info


if __name__ == "__main__":
    names = sys.argv[1:] or list(TRACKS)
    report = {}
    path = os.path.join(OUT, "musica.json")
    if os.path.exists(path):
        report = json.load(open(path))
    for n in names:
        report[n] = build(n, *TRACKS[n])
        print(json.dumps(report[n], ensure_ascii=False))
    json.dump(report, open(path, "w"), indent=1, ensure_ascii=False)

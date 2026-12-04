# One die thrown on the tavern table (scripts/dice_3d.gd): it lands at 0.16 s, bounces at 0.63 s and
# settles at ~1.05 s, so the clacks fall there; a little wooden clatter under them is the roll.
# Each die of a throw plays one (village.gd), a few hundredths apart, so three dice sound like three.
#   python3 -I tools/suoni_dadi.py .   -> assets/audio/citta/dado_1..3.ogg
# Sources: Sonniss GDC 2026, Epic Stock Media - Board Game (art_src/suoni/sonniss/interfaccia/).
import os, subprocess, sys, tempfile
import numpy as np

ROOT = sys.argv[1]
KIT = os.path.join(ROOT, "art_src/suoni/sonniss/interfaccia/Epic Stock Media - Board Game - Sound Set Kit for Tabletop and Digital Games")
CLACK = os.path.join(KIT, "GAMEBoard_Game Play Piece Action Organic Connect Dots Fall Bounce 04_ESM_BG.wav")
CLATTER = os.path.join(KIT, "GAMEBoard_Event Board Reset Organic Multiple Pieces Wood Small 02_ESM_BG.wav")
SR = 44100


def load(path, semis=0.0, start=0.0, dur=None):
    af = [f"atrim={start}" + (f":{start + dur}" if dur else ""), "asetpts=PTS-STARTPTS"]
    if semis:
        af += [f"asetrate={int(SR * 2 ** (semis / 12))}", f"aresample={SR}"]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-af", ",".join(af),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def die(semis, seed):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(1.4 * SR), np.float32)
    def put(a, t, db):
        o = int(t * SR)
        a = a[:len(out) - o] * 10 ** (db / 20)
        out[o:o + len(a)] += a
    for t, db, s in ((0.16, 0.0, 0.0), (0.63, -5.0, 1.0), (1.05, -13.0, 2.0)):
        put(load(CLACK, semis + s + rng.uniform(-0.5, 0.5)), t + rng.uniform(-0.01, 0.01), db)
    put(load(CLATTER, semis - 3, 0.25, 0.7), 0.2, -16.0)   # the stone rolling on the wood, under it all
    f = int(0.15 * SR)
    out[-f:] *= np.linspace(1, 0, f) ** 2
    return out * 10 ** (-3 / 20) / max(1e-6, np.abs(out).max())


out_dir = os.path.join(ROOT, "assets/audio/citta")
for i, semis in enumerate((-4.0, -5.0, -6.0)):   # stone dice: lower than the light wooden pieces
    a = die(semis, i)
    tmp = tempfile.mktemp(suffix=".f32")
    a.tofile(tmp)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", tmp,
                    "-c:a", "libvorbis", "-q:a", "6", os.path.join(out_dir, f"dado_{i + 1}.ogg")], check=True)
    os.remove(tmp)
    print("dado", i + 1)

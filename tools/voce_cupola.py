# The Custode's lines: 10% slower (same pitch), the dome's reverb and
# echo, loudness evened out.
# python3 -P tools/voce_cupola.py art_src/finale/voce assets/audio/finale/voce <scratch dir> [only, e.g. vita/fine_1 s2_1]
# Every .mp3 under the source folder (subfolders too) becomes the .ogg at the same path under the output folder.
# The sources are the ElevenLabs takes (1..7.mp3, kept out of git).
import subprocess, sys, wave, os
import numpy as np

SRC, OUT, WORK = sys.argv[1:4]
SR = 44100
TEMPO = 0.9
# No cuts inside a line: the dips in the takes are often a consonant's closure inside a word, and
# cutting there eats part of it. Pauses between sentences belong in the take itself (ElevenLabs:
# <break time="0.8s" />). Only the silence after the last word goes, with a very low threshold so
# soft final consonants stay.


def run(*a):
    subprocess.run(a, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def impulse(path, secs=3.2):
    """A stone dome: dense noise decaying exponentially (RT60 ~3 s), darker as it fades, two channels."""
    n = int(SR * secs)
    t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    ch = []
    for _ in range(2):
        x = rng.standard_normal(n) * np.exp(-6.9 * t / 3.0)
        # darken the tail: a one-pole low-pass whose cutoff falls with time
        y = np.zeros(n)
        prev = 0.0
        for i in range(n):
            a = 0.35 + 0.6 * min(1.0, t[i] / secs)
            prev = a * prev + (1 - a) * x[i]
            y[i] = prev
        y[: int(SR * 0.025)] = 0.0          # pre-delay: the walls are far
        ch.append(y / np.max(np.abs(y)) * 0.5)
    data = (np.stack(ch, axis=1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


os.makedirs(OUT, exist_ok=True)
os.makedirs(WORK, exist_ok=True)
ir = os.path.join(WORK, "cupola_ir.wav")
impulse(ir)

SKIP = {"IntroduzioneCustode.mp3"}   # the take copied as 0.mp3
ONLY = set(sys.argv[4:])              # optional: only these (relative paths without .mp3, e.g. vita/fine_1)
takes = []
for root, _, files in os.walk(SRC):
    for f in sorted(files):
        if f.endswith(".mp3") and f not in SKIP:
            rel = os.path.relpath(os.path.join(root, f), SRC)[:-4]
            if not ONLY or rel in ONLY:
                takes.append(rel)
for i in sorted(takes):
    src = os.path.join(SRC, f"{i}.mp3")
    os.makedirs(os.path.dirname(os.path.join(OUT, i)) or OUT, exist_ok=True)
    # 1. the whole take, mono, its trailing silence removed (-55 dB keeps a soft final consonant), slower
    dry = os.path.join(WORK, i.replace("/", "_") + "_dry.wav")
    run("ffmpeg", "-y", "-i", src, "-ac", "1", "-ar", str(SR), "-af",
        "areverse,silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.25,areverse,"
        f"atempo={TEMPO}", dry)
    # 2. the dome: the dry voice, its reverb, and one distinct echo off the far wall
    out = os.path.join(OUT, f"{i}.ogg")
    graph = (
        "[0:a]aformat=channel_layouts=stereo,apad=pad_dur=3.2,asplit=3[d][r][e];"
        "[r][1:a]afir=dry=10:wet=10:irgain=1[rev];"
        "[e]adelay=340|360,volume=0.22,lowpass=f=2600[echo];"
        "[d]volume=1.0[dd];"
        "[dd][rev][echo]amix=inputs=3:weights=1 0.42 1:normalize=0,"
        "highpass=f=60,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=44100"
    )
    run("ffmpeg", "-y", "-i", dry, "-i", ir, "-filter_complex", graph, "-c:a", "libvorbis", "-q:a", "6", out)
    print(i, "ok")

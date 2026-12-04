#!/usr/bin/env python3
"""Cut a monster's sounds out of the audio track of its clips.

    python3 -I -B tools/video_to_sounds.py <id> [<art_src/mostri folder, if not <id>>]

Reads tools/arte/mostri/<id>/suoni.json: sound name -> [clip, start, end, peak dB] or
[clip, start, end, peak dB, [a, b]] to leave out a..b (a spliced animation),
with start and end in frames at 12 fps from the clip's start (the same count the
animations are cut with). Writes mono assets/characters/monsters/<id>/suoni/<name>.ogg.
Names the game knows are listed in scripts/monster_voice.gd.
"""
import array
import json
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 44100
CLIP_FPS = 12.0
FADE_IN = 0.015
FADE_OUT = 0.12
MAX_GAIN_DB = 18.0      # past this a quiet stretch is only hiss


def cut(clip, start, end, peak_db, out, skip=None):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", clip, "-vn", "-ac", "1",
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    track, at = array.array("f", raw), lambda frame: round(frame / CLIP_FPS * RATE)
    part = track[at(start):at(end)]
    if skip:    # cross-fade over the join
        before, after = track[at(start):at(skip[0])], track[at(skip[1]):at(end)]
        n = min(int(0.05 * RATE), len(before), len(after))
        for i in range(n):
            before[len(before) - n + i] = before[len(before) - n + i] * (1 - i / n) + after[i] * i / n
        part = before + after[n:]
    gain = min(10 ** (MAX_GAIN_DB / 20), 10 ** (peak_db / 20) / max(max(abs(x) for x in part), 1e-6))
    n_in, n_out = int(FADE_IN * RATE), int(FADE_OUT * RATE)
    for i in range(len(part)):
        part[i] *= gain * min(1.0, i / n_in, (len(part) - i) / n_out)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1",
                    "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", out],
                   input=part.tobytes(), check=True)


def main(kind, folder=None):
    src = os.path.join(ROOT, "art_src", "mostri", folder or kind)
    out = os.path.join(ROOT, "assets", "characters", "monsters", kind, "suoni")
    with open(os.path.join(ROOT, "tools", "arte", "mostri", folder or kind, "suoni.json")) as f:
        table = json.load(f)
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(out)
    for name, (clip, start, end, peak_db, *skip) in table.items():
        cut(os.path.join(src, clip), start, end, peak_db, os.path.join(out, name + ".ogg"), *skip)
        print(f"{name}: {(end - start) / CLIP_FPS:.2f} s")


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    main(*sys.argv[1:])

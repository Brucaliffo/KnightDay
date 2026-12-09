"""The prologue's voices into the game (docs/prologo_voci.md): every ElevenLabs take
art_src/prologo2/voci/<lang>/<id>.mp3 becomes assets/audio/prologo2/voci/<lang>/<id>.ogg, with the silence before and
after the words cut (very low threshold, so soft final consonants stay), loudness evened out, mono 44.1 kHz.
    python3 -P tools/voci_prologo.py [only these ids, or a takes folder such as art_src/prologo/voci...]
The takes stay out of git; the .ogg go in."""
import pathlib
import subprocess
import sys
import tempfile

# (takes, game folder): the second prologue, and the first one (teatro_locanda.gd, the YouTube video), whose
# chosen takes are copied from art_src/prologo/voci/prese/<id>_<a|b>.mp3 to art_src/prologo/voci/<lang>/<id>.mp3.
PAIRS = [(pathlib.Path("art_src/prologo2/voci"), pathlib.Path("assets/audio/prologo2/voci")),
         (pathlib.Path("art_src/prologo/voci"), pathlib.Path("assets/audio/prologo/voci")),
         # the house mottos said on the house-selection screen (scripts/house_select.gd)
         (pathlib.Path("art_src/casate/voci"), pathlib.Path("assets/audio/casate")),
         # the Castellano in the castle alley (scripts/castellano_testi.gd); takes listed in prese.txt
         (pathlib.Path("art_src/castellano/voci"), pathlib.Path("assets/audio/castellano"))]
# Silence: a short lead-in and the tail go, nothing inside the line (pauses are part of the take).
TRIM = ("silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.08,"
        "areverse,silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.25,areverse")
LOUD = "loudnorm=I=-18:TP=-2:LRA=9"

only = set(sys.argv[1:])
done = 0
for SRC, OUT, mp3 in sorted((s, o, m) for s, o in PAIRS for m in s.glob("*/*.mp3") if m.parent.name != "prese"):
    if only and mp3.stem not in only and str(SRC) not in only:
        continue
    out = OUT / mp3.parent.name / (mp3.stem + ".ogg")
    out.parent.mkdir(parents=True, exist_ok=True)
    # Two passes: ffmpeg 7.1 aborts ("Assertion best_input >= 0") on areverse followed by loudnorm in one graph.
    with tempfile.TemporaryDirectory() as tmp:
        wav = pathlib.Path(tmp) / "trim.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(mp3), "-af", TRIM, str(wav)], check=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-af", LOUD,
                        "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", str(out)], check=True)
    dur = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(out)],
                         capture_output=True, text=True).stdout.strip()
    print(f"{out}  {float(dur):.2f} s")
    done += 1
print(done, "voci pronte" if done else "nessuna voce trovata")

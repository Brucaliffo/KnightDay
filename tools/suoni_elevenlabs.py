"""The sound effects made with ElevenLabs (text to sound v3) into the game. The takes stay out of git in
art_src/suoni/elevenlabs/<name>.mp3 (the prompts are in docs/suoni_candidati.md, "ElevenLabs"); each one
becomes an .ogg where the game looks for it: the silence around it cut, loudness evened out, mono 44.1 kHz.
A loop gets its tail cross-faded into its head, so it wraps without a click.
    python3 -P tools/suoni_elevenlabs.py [only these outputs...]
"""
import json
import pathlib
import subprocess
import sys
import tempfile

SRC = pathlib.Path("art_src/suoni/elevenlabs")
KNIGHT = "assets/characters/knight_sprites/suoni/"
# output -> (take, loudness LUFS, loop)
SOUNDS = {
    # The finale (scripts/teatro_finale.gd)
    "assets/audio/finale/macina.ogg": ("macina_a", -20, False),
    "assets/audio/finale/vento.ogg": ("vento_a", -22, True),
    "assets/audio/finale/torcia.ogg": ("torcia_a", -24, True),
    "assets/audio/finale/luce.ogg": ("luce_a", -20, False),
    "assets/audio/finale/sigillo.ogg": ("sigillo_b", -18, False),
    "assets/audio/finale/scelta.ogg": ("passo_scelta_a", -22, False),
    # The knight in the arena (monster_voice.gd bank): the shield, and each weapon's swing and blow
    KNIGHT + "parata_scudo_1.ogg": ("parata_scudo_1", -16, False),
    KNIGHT + "parata_scudo_2.ogg": ("parata_scudo_2", -16, False),
    KNIGHT + "parata_scudo_3.ogg": ("parata_scudo_3", -16, False),
    KNIGHT + "colpo_ascia_1.ogg": ("colpo_ascia_1", -18, False),
    KNIGHT + "colpo_ascia_2.ogg": ("colpo_ascia_2", -18, False),
    KNIGHT + "colpo_mazza_1.ogg": ("colpo_mazza_1", -18, False),
    KNIGHT + "colpo_mazza_2.ogg": ("colpo_mazza_2", -18, False),
    KNIGHT + "colpo_spadone_1.ogg": ("colpo_spadone_1", -18, False),
    KNIGHT + "colpo_spadone_2.ogg": ("colpo_spadone_2", -18, False),
    KNIGHT + "impatto_ascia_1.ogg": ("impatto_ascia_1", -16, False),
    KNIGHT + "impatto_ascia_2.ogg": ("impatto_ascia_2", -16, False),
    KNIGHT + "impatto_mazza_1.ogg": ("impatto_mazza_1", -16, False),
    KNIGHT + "impatto_mazza_2.ogg": ("impatto_mazza_2", -16, False),
    "assets/audio/scontri/corno.ogg": ("corno_1", -20, False),
    # The map (world_view.gd)
    "assets/audio/mappa/passi.ogg": ("passi_1", -26, True),
    "assets/audio/mappa/zoccoli.ogg": ("zoccoli_1", -24, True),
    "assets/audio/mappa/nitrito.ogg": ("nitrito_1", -20, False),
    "assets/audio/mappa/sigillo.ogg": ("sigillo_preso_1", -18, False),
    "assets/audio/mappa/rinascita.ogg": ("rinascita_1", -20, False),
    "assets/audio/mappa/castello.ogg": ("castello_1", -24, True),
    "assets/audio/mappa/sparsi/foresta_picchio.ogg": ("picchio_1", -28, False),
    "assets/audio/mappa/sparsi/monti_aquila.ogg": ("aquila_1", -28, False),
    "assets/audio/mappa/sparsi/monti_sassi.ogg": ("sassi_1", -30, False),
    "assets/audio/mappa/sparsi/rovine_sciacallo.ogg": ("sciacallo_1", -28, False),
    "assets/audio/mappa/sparsi/palude_rane.ogg": ("rane_1", -28, False),
    # The interface
    "assets/audio/ui/zaino.ogg": ("zaino_1", -22, False),
    "assets/audio/ui/pozione.ogg": ("pozione_1", -20, False),
    "assets/audio/ui/errore.ogg": ("errore_1", -22, False),
    "assets/audio/ui/conferma.ogg": ("conferma_1", -24, False),
    # Second batch: steps and hooves by zone, the sword drawn on the map, the knight's dodge and broken
    # guard, the countdown's drum, the backpack and the loot, the diary, the menus, the shop door.
    **{f"assets/audio/mappa/{k}_{z}.ogg": (f"{k}_{z}_1", -26 if k == "passi" else -24, True)
       for k in ("passi", "zoccoli") for z in ("palude", "rovine", "foresta", "monti")},
    "assets/audio/mappa/sguaina.ogg": ("sguaina_1", -18, False),
    KNIGHT + "schivata_1.ogg": ("schivata_1", -18, False),
    KNIGHT + "schivata_2.ogg": ("schivata_2", -18, False),
    KNIGHT + "guardia_rotta.ogg": ("guardia_rotta_1", -15, False),
    "assets/audio/scontri/tamburo.ogg": ("tamburo_1", -18, False),
    "assets/audio/ui/scrigno.ogg": ("scrigno_1", -20, False),
    "assets/audio/ui/prendi.ogg": ("prendi_1", -24, False),
    "assets/audio/ui/posa.ogg": ("posa_1", -24, False),
    "assets/audio/ui/indossa.ogg": ("indossa_1", -20, False),
    "assets/audio/ui/pagina.ogg": ("pagina_1", -24, False),
    "assets/audio/ui/menu_muovi.ogg": ("menu_muovi_1", -28, False),
    "assets/audio/ui/menu_scegli.ogg": ("menu_scegli_1", -24, False),
    "assets/audio/citta/porta.ogg": ("porta_bottega_1", -22, False),
    # The prologue (scripts/teatro_prologo2.gd): the storm and the tavern, and the sounds over the shots
    **{f"assets/audio/prologo2/{k}.ogg": (f"prologo/{t}", l, loop) for k, t, l, loop in (
        ("pioggia_fuori", "pioggia_4", -20, True), ("locanda_notte", "interno_1", -20, True),
        ("brusio", "brusio_4", -22, True), ("camino", "camino_3", -24, True),
        ("tuono_lontano", "tuono_lontano_2", -21, False), ("tuono", "tuono_vicino_3", -19, False),
        ("porta", "porta_3", -18, False), ("boccali", "boccali_1", -19, False), ("vino", "vino_3", -22, False),
        ("passi", "passi_4", -22, False), ("fuoco", "fuoco_2", -20, False))},
    # The weather (scripts/weather_sound.gd, docs/design/clima.md): the storm's wind (ruins and mountains),
    # sand beating on stone over the ruins, the glass icing over, the owls in the forest's fog
    "assets/audio/clima/vento.ogg": ("clima/vento_tempesta_1", -22, True),
    "assets/audio/clima/sabbia.ogg": ("clima/sabbia_1", -22, True),
    "assets/audio/clima/ghiaccio.ogg": ("clima/ghiaccio_3", -24, False),
    **{f"assets/audio/clima/gufo_{n}.ogg": (f"clima/gufo_{n}", -22, False) for n in (1, 2, 3, 4)},   # owls in the fog
    # The merchants' greetings (village.gd GREET), in each language: voci/<lang>/<merchant>_<n>.ogg
    **{f"assets/audio/citta/voci/{l}/{m}_{n}.ogg": (f"mercanti/{l}_{m}_{n}", -18, False)
       for l in ("it", "en") for m in ("armaiolo", "maniscalco", "pozionista", "locanda", "taverna")
       for n in (1, 2, 3)},
    # The innkeeper at the dice table (village.gd DICE_SAY), after each hand: voci/<lang>/oste_dadi_<kind>_<n>.ogg
    **{f"assets/audio/citta/voci/{l}/oste_dadi_{k}_{n}.ogg": (f"mercanti/{l}_oste_dadi_{k}_{n}", -18, False)
       for l in ("it", "en")
       for k, count in (("vinci", 8), ("perdi", 8), ("pari", 4), ("supremo", 2), ("maledizione", 2))
       for n in range(1, count + 1)},
    # What is heard all the time in each painted arena and lair (arena_view.gd _add_loops): made as loops by
    # ElevenLabs itself ("loop" on), so they wrap untouched and stay stereo. arene/<painting>_<take>.mp3
    **{f"assets/audio/arene/{a}.ogg": (f"arene/{a}_{t}", -24, "seamless") for a, t in {
        "foresta": "a", "foresta_2": "a", "foresta_3": "a",
        "tana_foresta_1": "a", "tana_foresta_2": "a", "tana_foresta_3": "a",
        "rovine_1": "b", "rovine_2": "a", "rovine_3": "a",
        "tana_rovine_1": "a", "tana_rovine_2": "a", "tana_rovine_3": "a",
        "monti_1": "a", "monti_2": "a", "monti_3": "a",
        "tana_monti_1": "a", "tana_monti_2": "a", "tana_monti_3": "a",
        "palude_1": "a", "palude_2": "a", "palude_3": "a",
        "tana_palude_1": "a", "tana_palude_2": "b", "tana_palude_3": "a"}.items()},
}
TRIM = ("silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.02,"
        "areverse,silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.1,areverse")
XFADE = 1.5   # seconds of a loop's tail laid over its head


def run(*args: str) -> None:
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *args], check=True)


def duration(path: pathlib.Path) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                         capture_output=True, text=True).stdout
    return float(out)


only = set(sys.argv[1:])
for out, (take, lufs, loop) in SOUNDS.items():
    if only and out not in only and pathlib.Path(out).stem not in only:
        continue
    src = SRC / (take + ".mp3")
    if not src.exists():
        print("manca", src)
        continue
    dst = pathlib.Path(out)
    dst.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        a = pathlib.Path(tmp) / "a.wav"
        b = pathlib.Path(tmp) / "b.wav"
        # Two passes: ffmpeg aborts on areverse followed by loudnorm in one graph (tools/voci_prologo.py).
        run("-i", str(src), "-af", TRIM if not loop else "anull", "-ac", "2" if loop == "seamless" else "1",
            "-ar", "44100", str(a))
        if loop is True:
            d = duration(a)
            x = min(XFADE, d / 4)
            run("-i", str(a), "-filter_complex",
                f"[0]asplit=3[p][q][r];[p]atrim={x}:{d - x},asetpts=N/SR/TB[body];"
                f"[q]atrim={d - x}:{d},asetpts=N/SR/TB[tail];[r]atrim=0:{x},asetpts=N/SR/TB[head];"
                f"[tail][head]acrossfade=d={x}:c1=tri:c2=tri[seam];[body][seam]concat=n=2:v=0:a=1",
                str(b))
            a = b
        norm = f"loudnorm=I={lufs}:TP=-1.5:LRA=11"
        if loop == "seamless":   # one fixed gain, measured first: loudnorm's moving gain would break the seam
            m = json.loads(subprocess.run(
                ["ffmpeg", "-hide_banner", "-i", str(a), "-af", norm + ":print_format=json", "-f", "null", "-"],
                capture_output=True, text=True).stderr.rsplit("{", 1)[1].join(["{", ""]).split("}")[0] + "}")
            # (loudnorm's own linear mode falls back to the moving gain whenever a peak would pass TP)
            norm = f"volume={lufs - float(m['input_i']):.2f}dB,alimiter=limit=0.7:level=false:latency=true"
        run("-i", str(a), "-af", norm, "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", str(dst))
    print(f"{dst}  {duration(dst):.2f} s")

# Rebuild: python3 -I tools/suoni_scontri.py art_src/suoni/scontri_scaricati .   (sources: docs/suoni_candidati.md)
# build_voices.py SRC_DIR OUT_ROOT : builds the knight's and the 12 monsters' sound banks from the recipe.
# A sound = layers (src, start, dur, semitones, gain_db, offset, extra ffmpeg filter), mixed, faded, peak-normalised.
import sys; sys.path.insert(0, '/Users/danilomombrini/Library/Python/3.12/lib/python/site-packages')
import subprocess, numpy as np, tempfile, os, shutil, re
SRC, ROOT = sys.argv[1], sys.argv[2]
ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 else None   # e.g. "orco,troll": rebuild just those
SON = os.path.join(ROOT, "art_src/suoni/sonniss")   # Sonniss GDC 2026 (docs/suoni_candidati.md)
S = {"s_orc_attack": "mostri/Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets/CREAHmn_Designed Orc Male Attack L",
     "s_sea_pain": "mostri/Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets/CREAMnstr_Designed Sea Beast",
     "s_flutter_death": "mostri/Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets/VOXReac_Construction Kit Male Flut",
     "s_screech_breath": "mostri/Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets/HMNBrth_Construction Kit Male Scre",
     "s_exhale": "mostri/SoundBits - Vox Bestiae - Source Elements/CREAHmn_Violent Humanoid",
     "s_insect": "mostri/SoundBits - Vox Bestiae - Source Elements/CREAInsc_Insectoid Creature Tremble Attack Long 1",
     "s_werewolf": "mostri/Epic Stock Media - Halloween Game - Haunted House and Horror Audio Scare Kit/CREABeast_Creature Werewolf",
     "s_trex": "mostri/344 Audio - Dinosaurs Vol. 1/ANMLRept_T Rex",
     "s_raptor": "mostri/344 Audio - Dinosaurs Vol. 1/ANMLRept_Raptor Flair",
     "s_herbivore": "mostri/344 Audio - Dinosaurs Vol. 2/ANMLRept_Large Herbivore Roar",
     "s_eating": "mostri/344 Audio - Dinosaurs Vol. 2/ANMLRept_Dinosaur Eating Meat",
     "s_ice_crush": "mappa/Alexander Kopeikin - 100 kHz Designed Ice/ice, block of ice crushed",
     "s_ice_snap": "mappa/Alexander Kopeikin - 100 kHz Designed Ice/ice, crack, ice block",
     "s_ice_fissure": "mappa/Alexander Kopeikin - 100 kHz Designed Ice/ice, surface cracking",
     "s_ice_drift": "mappa/Alexander Kopeikin - 100 kHz Designed Ice/ice, movement",
     "s_metal_screech": "mostri/The Noisery - Moaning Metal/DSGNTonl_Designed Metal Bowed",
     "s_metal_scrape": "mostri/The Noisery - Moaning Metal/DSGNTonl_Metal Scrape Low",
     "s_metal_thud": "cavaliere/The Noisery - Moaning Metal/DSGNImpt_Metal Hit Thud",
     "s_wood_heavy": "cavaliere/344 Audio - Haunting Ambiences Vol. 3/WOODImpt_Wooden Hit",
     "s_debris": "cinema/Cinematic Sound Design - Colossal Impacts/Woosh Debris",
     "s_boom": "cinema/Federico Soler - Effective Trailer Booms Vol. 2/EffectiveTrailer_Booms_Vol2_011",
     "s_hatchling": "mostri/344 Audio - Dinosaurs Vol. 1/ANMLRept_Hatchling",
     "s_barks": "mostri/344 Audio - Dog Vocalisations Vol. 1/ANMLDog_Dog Barks",
     "s_dog_grunt": "mostri/344 Audio - Dog Vocalisations Vol. 1/ANMLDog_Dog Shuffle",
     "s_fire_growl": "mostri/Epic Stock Media - Elemental Mutation Whooshes and Impacts/FIREWhsh_Whoosh Fire Deep Growl",
     "s_flame_burn": "mappa/Epic Stock Media - Synthesized Nature Loops and Sounds/FIREBurn_Loop Elements Fire Crackling Crunchy Flame Burn",
     "s_basket_12": "mostri/InMotionAudio - Washing Basket Foley/FOLYMisc_WashingBasket_Pats&Movement12",
     "s_basket_43": "mostri/InMotionAudio - Washing Basket Foley/FOLYMisc_WashingBasket_Pats&Movement43",
     "s_creak_seat": "mostri/344 Audio - Cinema Experience Vol. 1/FOLYProp_Sitting Down, Creaky Seat",
     "s_nail": "mostri/InMotionAudio - Sinister Textures 5/GOREMisc_Cladding_NailScratch",
     "s_scratch": "mostri/InMotionAudio - Sinister Textures 5/GOREMisc_Cladding_Scratch06",
     "s_squeal": "mostri/Epic Stock Media - HD Game Materials/ICEFric_Dry Ice High Metal Squeal",
     "s_squeak": "mostri/Epic Stock Media - HD Game Materials/ICEFric_Dry Ice Squeak",
     "s_wood_roll": "mostri/Epic Stock Media - HD Game Materials/WOODFric_Wood Shaker",
     "s_airy_creak": "mostri/Cinematic Sound Design - Cartoon Impacts/Cartoon Airy Impact Creaks",
     "s_pine": "citta/Ivo Vicic - Campfire - Bonfire FX/24 Campfire, Dropping Fresh Pine",
     "s_fem_pain": "mostri/Epic Stock Media - AAA Game Character British Female Detective/VOXReac_British Detective Pain",
     "s_fem_breath": "mostri/Epic Stock Media - AAA Game Character British Female Detective/HMNBrth_British Detective Breathing",
     "s_fem_exhale": "mostri/344 Audio - Anime Fight Voices Vol. 2/VOXFem_Anime, Schoolgirl",
     "s_fem_yell": "mostri/344 Audio - Anime Fight Voices Vol. 2/VOXFem_Anime, Warrior Elf",
     "s_fem_breaths": "mostri/344 Audio - Anime Fight Voices Vol. 2/VOXFem_Anime, Adult Warrior",
     "s_laugh_f": "mostri/SoundBits - Vox Hominis - Human Effort Voices/VOXLaff_Laughing Female",
     "s_submerge": "mostri/Epic Stock Media - Elemental Mutation Whooshes and Impacts/WATRImpt",
     "s_water_hit": "mostri/344 Audio - Elemental Palette Designed Vol. 1/WATRMisc",
     "s_metal_rattle": "mostri/344 Audio - Elemental Palette Designed Vol. 1/METLMisc",
     "s_douse": "mostri/Ivo Vicic - Campfire - Bonfire FX/42 Campfire",
     "s_bubbles": "mostri/Cinematic Sound Design - Cartoon & Animation Vol 2/Cartoon Bubbles",
     "s_rattle": "mostri/Cinematic Sound Design - Cartoon Bloopers/Arrow Hit Rattle",
     "s_bones": "mostri/Epic Stock Media - Board Game - Sound Set Kit for Tabletop and Digital Games/GAMEBoard_Event Board Reset",
     "s_respirator": "mostri/344 Audio - Haunting Ambiences Vol. 5/HMNBrth_Respirator",
     "s_stick": "mostri/344 Audio - Historical Weapons Vol. 2/WEAPBlnt_Spear",
     "s_aqua": "mostri/SoundBits - Vox Bestiae - Source Elements/CREAAqua",
     "s_ethereal": "mostri/SoundBits - Vox Bestiae - Source Elements/CREAEthr_Ethereal",
     "s_whistle_dist": "mostri/InMotionAudio - The Death Whistle/CREAEthr_Aztec Death Whistle Distortion",
     "s_whistle_drone": "mostri/InMotionAudio - The Death Whistle/CREAEthr_Aztec Death Whistle Drone",
     "s_whistle_dry": "mostri/InMotionAudio - The Death Whistle/CREAEthr_Aztec Death Whistle DryPitch",
     "s_whisper": "mostri/Epic Stock Media - Halloween Game - Haunted House and Horror Audio Scare Kit/DSGNEthr_Jumpscare",
     "s_sword_slide": "cavaliere/344 Audio - Historical Weapons Vol. 2/WEAPSwrd",
     "s_shield_spin": "cavaliere/344 Audio - Historical Weapons Vol. 2/WEAPArmr",
     "s_metal_swing_hit": "cavaliere/David Dumais Audio - Melee Weapons Sound Effects Pack 2/METLImpt",
     "s_blade_scrape": "cavaliere/David Dumais Audio - Melee Weapons Sound Effects Pack 2/METLFric",
     "s_gore": "cavaliere/Epic Stock Media - Halloween Game - Haunted House and Horror Audio Scare Kit/GORESplt",
     "s_splat": "cavaliere/Epic Stock Media - Tower Defense Game/WOODImpt_Hit Blood",
     "s_magic_evil": "interfaccia/Alexander Kopeikin - Emotion and Magic/magic, action gesture, evil presence",
     "s_magic_drone": "interfaccia/Alexander Kopeikin - Emotion and Magic/magic, drone",
     "s_choke": "cavaliere/344 Audio - Cinematic Fight Vol. 1/FGHTGrab_Choking, Tension",
     "s_yell": "cavaliere/344 Audio - Anime Fight Voices Vol. 1/VOXMale_Male Adventurer, Active Yell",
     "s_pant": "cavaliere/SoundBits - Vox Hominis - Human Effort Voices/HMNBrth_Panting Male"}

def source(src):
    if src.startswith("film:"):   # the soundtrack of a monster's finisher film: "film:<m>" the one-handed
        m, _, clip = src[5:].partition("/")   # film, "film:<m>/<clip>" another one (art_src/mostri/<m>/<clip>.mp4)
        return os.path.join(ROOT, "art_src/mostri", m, (clip or "finish_1mano") + ".mp4")
    if src not in S:
        return f"{SRC}/{src}.ogg"
    d, prefix = os.path.split(os.path.join(SON, S[src]))
    return os.path.join(d, [f for f in sorted(os.listdir(d)) if f.startswith(prefix)][0])
SR = 44100
PEAK = {"verso": -9, "passo": -12, "carica": -6, "carica_forte": -4, "colpo": -3, "colpo_forte": -1.5,
        "colpito": -3, "parata": -4, "morte": -6,
        "a_terra": -5, "impatto": -3, "impatto_forte": -1.5, "esecuzione": -3, "esecuzione_colpo": -1.5,
        "stritolato": -3, "gorgoglio": -3, "agonia": -3, "crollo": -3, "ululato": -4, "fatality": -2, "sepolto": -2,
        "ruggito": -2}
LOUD = {"stritolato": -18.0, "gorgoglio": -17.0, "agonia": -13.0, "crollo": -17.0}   # LUFS, for kinds whose variants must match
ECHO = "aecho=0.8:0.6:70|140|230:0.45|0.3|0.2"
BIG = "aecho=0.8:0.5:40|90:0.3|0.15"

def layer(src, start, dur, semis=0.0, gain=0.0, off=0.0, fx=""):
    r = 2 ** (semis / 12)
    chain = [f"atrim={start}:{start + dur}", "asetpts=PTS-STARTPTS"]
    if semis: chain += [f"asetrate={int(SR * r)}", f"aresample={SR}"]
    if fx: chain.append(fx)
    raw = subprocess.run(["ffmpeg","-v","error","-i",source(src),"-ac","2","-ar",str(SR),"-af",",".join(chain),
        "-f","f32le","-"], capture_output=True).stdout
    a = np.frombuffer(raw, np.float32).reshape(-1, 2).copy()
    a[:min(220, len(a))] *= np.linspace(0, 1, min(220, len(a)))[:, None]
    return a * 10 ** (gain / 20), int(off * SR)

def build(path, kind, layers):
    parts = [layer(*l) for l in layers]
    n = max(len(a) + o for a, o in parts)
    mix = np.zeros((n, 2), np.float32)
    for a, o in parts: mix[o:o + len(a)] += a
    f = min(len(mix) // 3, int(0.25 * SR))
    mix[-f:] *= (np.linspace(1, 0, f) ** 2)[:, None]
    mix *= 10 ** (PEAK[kind] / 20) / max(1e-6, np.abs(mix).max())
    tmp = tempfile.mktemp(suffix=".f32"); mix.tofile(tmp)
    if kind in LOUD:   # variants that must sound alike: the same loudness (peak kept under -0.5 dBFS)
        r = subprocess.run(["ffmpeg","-nostats","-f","f32le","-ar",str(SR),"-ac","2","-i",tmp,"-af","ebur128","-f","null","-"],
                           capture_output=True, text=True)
        lufs = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr)[-1])
        g = min(10 ** ((LOUD[kind] - lufs) / 20), 10 ** (-0.5 / 20) / max(1e-6, np.abs(mix).max()))
        (mix * g).astype(np.float32).tofile(tmp)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i",tmp,"-ac","1","-c:a","libvorbis","-q:a","6",path], check=True)
    os.remove(tmp)

def steps(src, starts, dur, semis=0.0, fx=""):
    return [[(src, s, dur, semis, 0, 0, fx)] for s in starts]

R = {}
# --- The knight: blade, armour and a man's voice. No sound on a light wind-up.
R["knight"] = {
 "colpo": [[("k_swing", 1.80, 0.38)], [("k_whoosh3", 0.0, 0.3), ("k_attack", 0.14, 0.44, 0, -7)],
           [("k_whoosh3", 0.58, 0.5, -1)], [("k_swing", 1.80, 0.38, 1.5), ("k_attack", 1.32, 0.36, 0, -8)]],
 "carica_forte": [[("k_attack", 3.66, 0.48)], [("k_attack", 4.66, 0.46)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35), ("k_attack", 0.14, 0.44, 0, -5)],
                 [("m_swoosh_low", 0.06, 0.46, 3), ("k_swing_deep", 0.16, 0.3, -1, -4)]],
 "colpito": [[("k_impact", 0.0, 0.44), ("k_grunts", 12.68, 0.6, 0, -2, 0.04)],
             [("k_clank", 0.10, 0.25), ("k_grunts", 16.16, 0.6, 0, -2, 0.04)],
             [("k_hitbody", 0.06, 0.5), ("k_pain09", 0.0, 0.24, 0, 0, 0.05)],
             [("k_impact", 0.0, 0.44, -1), ("k_grunts", 19.28, 0.6, 0, -2, 0.04)]],
 "parata": [[("k_clash1", 0.98, 0.46)], [("k_clash3", 0.02, 0.32)], [("k_blockcombo", 0.14, 0.45)]],
 # A last groan, not a scream (the scream was too loud and too much), then the armour on the ground.
 "morte": [[("k_grunts", 21.84, 1.0, -2), ("k_impact", 0.0, 0.44, -7, -4, 0.75), ("k_clank", 0.1, 0.25, -6, -8, 0.85)],
           [("k_grunts", 10.36, 0.94, -2), ("k_impact", 0.0, 0.44, -7, -4, 0.7), ("k_clank", 0.1, 0.25, -6, -8, 0.8)]],
 "passo": steps("k_steps", [9.22, 10.56, 13.04, 22.46], 0.32),
 "impatto": [[("k_hitbody", 0.06, 0.5)], [("k_impact", 0.0, 0.44, -2)], [("k_hitbody", 0.06, 0.5, -2), ("k_clank", 0.1, 0.25, 0, -8)]],
 "impatto_forte": [[("k_hitbody", 0.06, 0.5, -4), ("k_impact", 0.0, 0.44, -5, -3)]],
 # Beaten: the blow, a long groan, and the armour hits the ground as he drops to his knees
 # (the drop lasts KNEEL_INTRO_TIME = 0.7 s, sprite_knight_view.gd).
 "a_terra": [[("k_impact", 0.0, 0.44, -1, -2), ("k_grunts", 4.88, 1.2, -1, 0, 0.05),
              ("k_impact", 0.0, 0.44, -7, -2, 0.58), ("k_clank", 0.10, 0.25, -5, -5, 0.62)],
             [("k_clank", 0.10, 0.25, 0, -2), ("k_grunts", 7.12, 1.3, -1, 0, 0.05),
              ("k_impact", 0.0, 0.44, -7, -2, 0.58), ("k_clank", 0.10, 0.25, -6, -5, 0.64)]],
 # In a monster's finisher (game.gd EXEC_VOICE). stritolato: crushed, choked, eaten, as it kills him.
 "stritolato": [[("s_choke", 0.1, 2.3, 0, 0), ("s_gore", 0.0, 0.6, 0, -6, 0.3), ("s_bones", 0.03, 0.85, -3, -9, 0.5)],
                [("s_flutter_death", 0.03, 2.2, -1), ("s_bones", 0.03, 0.85, -2, -7, 0.15), ("s_gore", 0.0, 0.6, -2, -8, 0.6)],
                [("s_choke", 0.1, 1.4, -2), ("s_gore", 0.0, 0.6, 0, -6, 0.1), ("k_grunts", 21.84, 1.0, -3, -2, 1.1)]],
 # The fallen knight's blade in his throat, from the film's first blood (game.gd EXEC_VOICE) to the
 # kill ~3.2 s on. No voice (a man's cry sounded like the knight talking): the blade going in, then
 # only blood in the throat, a wet gurgle pitched down and darkened, drowning bubbles. (A layer
 # pitched down plays longer: -6 semitones, x1.41.)
 "gorgoglio": [[("s_sword_slide", 0.15, 0.42, -2, -2), ("s_splat", 0.0, 0.33, -2, -2, 0.03), ("s_gore", 0.0, 0.6, -3, -8, 0.05),
                ("s_aqua", 0.03, 2.1, -6, -2, 0.25, "lowpass=f=1400"), ("m_drown", 0.0, 1.15, -4, -3, 0.7, "lowpass=f=2500"),
                ("m_drown", 0.0, 0.9, -6, -5, 1.9, "lowpass=f=2000"), ("s_bubbles", 0.24, 0.2, -10, -14, 1.5)],
               [("s_sword_slide", 2.26, 0.40, -2, -2), ("s_splat", 0.0, 0.33, -3, -2, 0.02), ("s_gore", 0.0, 0.6, -2, -8, 0.04),
                ("s_aqua", 0.6, 2.0, -7, -2, 0.2, "lowpass=f=1300"), ("m_drown", 0.0, 1.15, -5, -3, 0.5, "lowpass=f=2400"),
                ("m_drown", 0.0, 0.85, -7, -6, 1.8, "lowpass=f=1800"), ("s_bubbles", 0.24, 0.2, -10, -14, 2.2)]],
 # And at the kill his body drops: the thud, the armour on the stones.
 "crollo": [[("k_impact", 0.0, 0.6, -4, 0), ("k_clank", 0.1, 0.3, -3, -4, 0.08), ("s_metal_thud", 0.0, 0.9, -5, -12, 0.05),
             ("k_clank", 0.1, 0.3, -6, -9, 0.3)],
            [("k_hitbody", 0.07, 0.53, -5, 0), ("k_impact", 0.0, 0.6, -6, -3, 0.06), ("k_clank", 0.1, 0.3, -4, -5, 0.12),
             ("s_metal_thud", 0.0, 0.9, -6, -13, 0.1)]],
 # The horned one's roots burst up round him at 1.3 s and squeeze until he falls over at 3.75 s
 # (its film, from its seizing): wood creaking, two strained screams as they tighten, then the death
 # cry with bones and branches snapping. (The first version only choked: no cry was heard.)
 "agonia": [[("s_wood_roll", 0.12, 1.15, -4, -8, 1.2), ("s_creak_seat", 0.2, 3.3, -5, -6, 1.3),
             ("s_choke", 0.1, 1.0, 0, -4, 0.5), ("k_grunts", 16.45, 0.9, -1, 2, 1.6), ("k_grunts", 19.85, 0.9, -1, 2, 2.5),
             ("k_death", 0.0, 1.37, -1, 3, 3.2), ("s_bones", 0.03, 0.85, -3, -6, 3.7), ("s_basket_12", 2.30, 0.5, -3, -4, 3.8)],
            [("s_wood_roll", 1.62, 1.5, -4, -8, 1.2), ("s_creak_seat", 0.2, 3.3, -6, -6, 1.3),
             ("s_choke", 0.1, 1.0, -1, -4, 0.5), ("k_grunts", 12.60, 0.9, -1, 2, 1.7), ("k_grunts", 22.35, 0.9, -1, 2, 2.6),
             ("k_death", 0.0, 1.37, -2, 3, 3.3), ("s_bones", 0.03, 0.85, -2, -6, 3.75), ("s_basket_12", 2.30, 0.5, -2, -4, 3.85)]],
}
# --- Palude
R["mantide"] = {   # a reed mantis: a real insect's chittering tremble (s_insect), chitin scratching, wicker for the reeds
 "verso": [[("s_insect", 0.56, 0.7, 2, 0), ("s_basket_43", 0.13, 0.27, 2, -12, 0.1)],
           [("s_insect", 1.00, 0.6, 4, 0), ("s_scratch", 0.04, 0.25, 3, -12, 0.2)]],
 "carica": [[("s_insect", 0.04, 0.36, 3)], [("s_insect", 0.58, 0.3, 5), ("s_scratch", 0.04, 0.3, 2, -8)]],
 "carica_forte": [[("s_insect", 0.04, 0.38, 0), ("s_insect", 0.56, 0.8, 1, -3, 0.3), ("s_basket_12", 2.30, 0.5, 0, -10, 0.1)]],   # it rears up
 "colpo": [[("k_whoosh3", 0.58, 0.5, 3), ("s_nail", 0.03, 0.5, 2, -6, 0.15)], [("k_swing", 1.80, 0.38, 3), ("s_scratch", 0.04, 0.4, 2, -6, 0.1)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35, 1), ("k_whoosh3", 0.58, 0.5, 1, -2, 0.1), ("s_wood_heavy", 2.27, 0.5, 2, -6, 0.3)]],   # both scythes slammed down
 "colpito": [[("s_insect", 0.04, 0.25, 4), ("s_basket_43", 0.13, 0.3, 2, -8)],
             [("s_insect", 1.00, 0.3, 6, -1), ("s_scratch", 0.04, 0.3, 1, -8)],
             [("s_insect", 0.60, 0.25, 2), ("s_squeak", 0.22, 0.25, 1, -10)]],
 "a_terra": [[("s_insect", 1.30, 0.8, -1), ("s_basket_12", 2.30, 0.5, 0, -8, 0.2)]],
 # A real insect's dying tremble, a dry crack of chitin at the start, the reeds falling under it.
 # (Before: a reptile chick's hiss, which came out as a scream.)
 "morte": [[("s_insect", 0.55, 1.85, 0), ("s_scratch", 0.04, 0.3, 2, -8), ("s_wood_roll", 0.11, 0.7, 0, -14, 0.9),
            ("s_basket_12", 2.30, 0.4, -2, -14, 1.0)]],
 "passo": [[("s_basket_12", t, 0.12, 3, -4)] for t in (3.27, 3.74, 4.70)],
}
R["annegato"] = {   # drowned: wet gurgling breath, a rusty hook that rattles, swamp water thrown up
 "verso": [[("s_aqua", 0.03, 1.8, -3)], [("s_respirator", 1.52, 1.7, -4), ("s_bubbles", 0.24, 0.2, -3, -8, 0.6)]],
 "carica": [[("s_sea_pain", 0.11, 0.4, -5), ("s_bubbles", 0.24, 0.2, -4, -6, 0.1)], [("s_aqua", 2.0, 0.5, -2)]],
 "carica_forte": [[("s_aqua", 0.03, 2.0, -4), ("s_submerge", 0.03, 0.94, -2, -4, 0.8)]],
 "colpo": [[("k_whoosh3", 0.58, 0.5, -2), ("s_metal_rattle", 0.11, 0.5, -2, -6)], [("k_swing", 1.80, 0.38, -1), ("s_metal_rattle", 0.4, 0.4, -2, -6)]],
 "colpo_forte": [[("s_submerge", 0.03, 0.94), ("s_douse", 0.06, 1.0, -3, -4), ("s_aqua", 0.5, 0.7, -5, -4)]],   # it throws up swamp water
 "colpito": [[("s_water_hit", 0.14, 0.5, -3), ("s_sea_pain", 1.5, 0.4, -5, -6)], [("s_splat", 0.0, 0.26, -2), ("s_aqua", 2.5, 0.4, -3, -4)],
             [("s_sea_pain", 1.5, 0.5, -4)]],
 "a_terra": [[("s_sea_pain", 0.11, 1.3, -5), ("s_water_hit", 0.14, 0.5, -6, -2, 0.6)]],
 "morte": [[("s_flutter_death", 0.03, 2.0, -6), ("s_submerge", 0.03, 0.94, -4, -2, 0.9), ("s_bubbles", 0.24, 0.2, -5, -6, 1.6)]],
 "passo": [[("s_water_hit", 0.14, 0.2, -6)], [("s_splat", 0.0, 0.2, -4)]],
}
R["melmoide"] = {   # mud that walks: deep gurgles, squelches, and it sags into a shapeless heap
 "verso": [[("s_aqua", 0.03, 1.8, -7), ("s_bubbles", 0.24, 0.2, -7, -6, 0.9)], [("s_respirator", 6.11, 1.9, -7)]],
 "carica": [[("s_aqua", 1.0, 0.5, -6)], [("s_gore", 0.0, 0.4, -6, -4)]],
 "carica_forte": [[("s_aqua", 0.03, 1.1, -8, 0, 0, BIG)]],
 "esecuzione": [[("s_aqua", 0.03, 2.0, -8, 0, 0, BIG)]],
 "colpo": [[("k_swing_deep", 0.16, 0.35, -5), ("s_splat", 0.0, 0.26, -6, -8, 0.2)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35, -7), ("s_water_hit", 0.14, 0.5, -6, -6, 0.2)]],
 "colpito": [[("s_splat", 0.0, 0.26, -1)], [("s_gore", 0.0, 0.4, -3)], [("s_water_hit", 0.14, 0.5, -5), ("s_splat", 0.0, 0.26, -3, -4)]],
 "a_terra": [[("s_gore", 0.0, 0.6, -4), ("s_aqua", 0.5, 1.2, -8, -4, 0.2)]],
 # It sags, loses its shape and collapses into mud.
 "morte": [[("s_aqua", 0.03, 2.6, -9), ("s_gore", 0.0, 0.6, -5, -2, 0.5), ("s_submerge", 0.03, 0.94, -5, -4, 1.2), ("s_bubbles", 0.24, 0.2, -4, -6, 2.4)]],
 "passo": [[("s_splat", 0.0, 0.26, -4)], [("s_splat", 0.0, 0.26, -6)]],
}
# --- Rovine
R["scheletro"] = {   # bones: wooden pieces clattering, a rusty blade, a round shield
 "verso": [[("s_bones", 0.03, 0.85, -2)], [("s_rattle", 0.21, 0.45, -3)]],
 "carica": [[("s_rattle", 0.21, 0.45)], [("s_bones", 0.03, 0.4, 1)]],
 "carica_forte": [[("s_shield_spin", 1.59, 1.0), ("s_bones", 0.03, 0.5, 0, -6)]],   # shield back, crouching
 "colpo": [[("s_blade_scrape", 0.03, 0.37), ("s_bones", 0.03, 0.3, 0, -8)], [("k_swing", 1.80, 0.38, 1), ("s_rattle", 0.21, 0.3, 0, -8)]],
 "colpo_forte": [[("s_metal_rattle", 0.11, 0.87, -2), ("s_shield_spin", 3.83, 0.38, -2, -3, 0.5)]],   # the shield ram
 "colpito": [[("s_bones", 0.03, 0.5, -1), ("s_stick", 1.33, 0.18, 0, -4)], [("s_rattle", 0.21, 0.45, -1)],
             [("s_stick", 7.91, 0.17), ("s_bones", 0.2, 0.4, 0, -4, 0.03)]],
 "a_terra": [[("s_bones", 0.03, 0.85, -3), ("s_shield_spin", 1.18, 0.09, -2, -3, 0.4)]],
 # It falls apart: bones on the ground, the shield spinning down.
 "morte": [[("s_bones", 0.03, 0.85, -2), ("s_bones", 0.03, 0.85, -4, 0, 0.3), ("s_shield_spin", 14.62, 1.9, 0, -4, 0.5), ("s_rattle", 0.21, 0.45, -3, -6, 0.2)]],
 "passo": [[("s_stick", t, 0.1, 3, -6)] for t in (0.66, 2.00, 2.58)],
}
R["spettro"] = {   # no body: a ghost that moans and gasps, far off (echo); its sickle sings; no steps, it glides.
 # No death whistle any more (the distorted one shrieked) and no harsh whisper: a woman's breath and
 # pain pitched down sound sexless and hollow, the ghost wails (m_ghost) and the grim entity moan.
 "verso": [[("m_ghost", 25.0, 2.2, -2, 0, 0, ECHO)], [("m_ghost", 56.0, 2.0, -1, 0, 0, ECHO)],
           [("s_ethereal", 0.01, 1.56, -5, -2, 0, ECHO)]],
 "carica": [[("s_fem_breath", 0.0, 0.5, -5, 0, 0, ECHO)], [("s_fem_breaths", 0.4, 0.3, -6, 0, 0, ECHO)]],
 "carica_forte": [[("s_fem_breath", 0.0, 0.5, -6, 0, 0, ECHO), ("s_ethereal", 0.01, 1.2, -4, -4, 0.25, ECHO)]],
 "colpo": [[("s_blade_scrape", 0.03, 0.37, -2, 0, 0, BIG)], [("k_whoosh3", 0.58, 0.5, 1, 0, 0, BIG)]],
 "colpo_forte": [[("k_whoosh3", 0.58, 0.5, -3), ("k_whoosh3", 0.58, 0.5, -1, -2, 0.3), ("s_magic_evil", 1.91, 0.97, -3, -6)]],   # the spin
 "colpito": [[("s_fem_exhale", 0.0, 0.4, -6, 0, 0, ECHO)], [("s_fem_pain", 0.0, 0.4, -7, 0, 0, ECHO)],
             [("s_ethereal", 0.3, 0.5, -3, -2, 0, ECHO)]],
 "a_terra": [[("s_fem_pain", 0.0, 0.45, -7, 0, 0, ECHO), ("s_ethereal", 0.01, 1.4, -5, -4, 0.3, ECHO)]],
 "morte": [[("s_ethereal", 0.01, 1.6, -6, 0, 0, ECHO), ("m_ghost", 60.0, 2.0, -3, -4, 0.3, ECHO),
            ("s_magic_drone", 20.0, 1.8, -4, -8, 0.6)]],
}
R["cavaliere_caduto"] = {   # a dead knight: a hollow breath in the helm, a greatsword, armour that clanks
 "verso": [[("s_respirator", 6.11, 1.9, -5)], [("s_screech_breath", 0.01, 0.87, -6, 0, 0, ECHO)]],
 "carica": [[("s_orc_attack", 0.07, 0.5, -5)], [("s_exhale", 0.0, 0.37, -5)]],
 "carica_forte": [[("s_orc_attack", 0.07, 1.3, -5, 0, 0, BIG)]],
 "esecuzione": [[("s_orc_attack", 0.07, 2.42, -5, 0, 0, BIG)]],
 "colpo": [[("k_swing_deep", 0.16, 0.35, -2), ("s_blade_scrape", 0.03, 0.37, -2, -5)], [("k_swing", 1.80, 0.38, -2)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35, -4), ("s_blade_scrape", 0.03, 0.37, -4, -3)]],
 "colpito": [[("k_clank", 0.10, 0.25, -3), ("s_screech_breath", 0.01, 0.4, -5, -4, 0.03)], [("s_sword_slide", 2.26, 0.37, -2)],
             [("s_metal_swing_hit", 0.09, 0.5, -3)]],
 "a_terra": [[("s_flutter_death", 0.03, 1.0, -6), ("k_impact", 0.0, 0.44, -4, -2, 0.55), ("k_clank", 0.10, 0.25, -4, -4, 0.6)]],
 "morte": [[("s_flutter_death", 0.03, 2.4, -7, 0, 0, ECHO), ("k_impact", 0.0, 0.44, -7, -3, 1.0), ("k_clank", 0.10, 0.25, -6, -5, 1.1),
            ("s_shield_spin", 14.62, 1.5, -4, -8, 1.1)]],
 "passo": steps("k_steps", [9.22, 10.56, 13.04, 22.46], 0.32, -3),
}
# --- Foresta
R["spinoso"] = {   # small and thorny: a reptile chick's hiss, wicker for the thorns, burning pine when it breaks
 "verso": [[("s_hatchling", 0.06, 0.66, -2), ("s_basket_43", 0.13, 0.27, 0, -6, 0.1)], [("s_hatchling", 0.94, 0.68, -3)]],
 "carica": [[("s_exhale", 0.0, 0.37, 3)], [("s_hatchling", 0.94, 0.4, -1)]],
 "carica_forte": [[("s_hatchling", 0.06, 0.66, -4), ("s_wood_roll", 0.11, 1.17, 0, -4, 0.2)]],   # it curls up and rolls
 "colpo": [[("k_whoosh3", 0.58, 0.5, 2), ("s_nail", 0.03, 0.5, 0, -6, 0.15)], [("k_swing", 1.80, 0.38, 2), ("s_scratch", 0.04, 0.4, 0, -6, 0.1)]],
 "colpo_forte": [[("s_wood_roll", 1.47, 1.0), ("k_whoosh3", 0.58, 0.5, -1, -4, 0.4)]],
 "colpito": [[("s_basket_12", 2.30, 0.3), ("s_hatchling", 0.94, 0.35, 1, -4, 0.03)],
             [("s_basket_43", 0.13, 0.3), ("s_squeak", 0.22, 0.25, -2, -6)], [("s_basket_43", 1.13, 0.3, -1)]],
 "a_terra": [[("s_basket_12", 2.30, 0.5, -2), ("s_hatchling", 0.06, 0.7, -4, -2, 0.05)]],
 # It cracks and falls apart into dry branches and thorns.
 "morte": [[("s_pine", 6.30, 1.2, -2), ("s_basket_43", 0.13, 0.3, -3, -2, 0.1), ("s_basket_12", 2.30, 0.4, -4, -4, 0.5),
            ("s_hatchling", 0.94, 0.68, -5, -6)]],
 "passo": [[("s_basket_12", t, 0.15, -3)] for t in (3.27, 3.74, 4.70)],
}
R["lupo_mannaro"] = {   # the werewolf growl, dog barks pulled down, claws on wood
 "verso": [[("s_werewolf", 0.19, 2.2, -1)], [("s_werewolf", 3.0, 2.0, -2)]],
 "carica": [[("s_barks", 0.25, 0.3, -5)], [("s_barks", 1.65, 0.3, -6)], [("s_werewolf", 1.0, 0.5, -1)]],
 "carica_forte": [[("s_werewolf", 0.19, 1.6, -2), ("s_barks", 3.53, 0.3, -6, -2, 1.2)]],
 "colpo": [[("k_swing", 1.80, 0.38, 1), ("s_nail", 0.03, 0.5, -2, -5, 0.12)], [("k_whoosh3", 0.58, 0.5, 0), ("s_scratch", 0.04, 0.45, -2, -5, 0.1)]],
 "colpo_forte": [[("s_fire_growl", 0.20, 1.2, -3, 0, 0, "highpass=f=90"), ("s_barks", 4.91, 0.3, -6, -3, 0.5)]],   # the leap, jaws open
 "colpito": [[("s_barks", 3.53, 0.25, -3)], [("s_dog_grunt", 1.47, 0.44, -4)], [("s_barks", 4.91, 0.25, -2)]],
 "a_terra": [[("s_dog_grunt", 4.73, 0.5, -4), ("s_werewolf", 4.0, 1.4, -3, -4, 0.3)]],
 "morte": [[("s_barks", 1.65, 0.3, -5), ("s_werewolf", 4.0, 1.6, -5, -2, 0.2), ("s_dog_grunt", 4.73, 0.5, -6, -4, 1.4)]],
 "passo": [[("s_dog_grunt", t, 0.2, -3)] for t in (0.90, 3.60)],
 "ululato": [[("film:lupo_mannaro", 3.2, 2.8, 0, 0, 0, BIG)]],   # the howl of its own finisher film (Kling), from 3.2 s
}
R["cornuto"] = {   # a tree that walks: moaning metal pulled down for the groan, creaking wood, heavy wooden blows
 "verso": [[("s_metal_screech", 1.0, 1.5, -11), ("s_creak_seat", 0.46, 0.25, -6, -6, 0.5)],
           [("s_squeal", 0.07, 1.4, -9), ("s_herbivore", 0.21, 1.0, -9, -8)]],
 "carica": [[("s_creak_seat", 0.46, 0.6, -5)], [("s_airy_creak", 0.75, 0.45, -5), ("s_herbivore", 0.21, 0.5, -8, -6)]],
 "carica_forte": [[("s_herbivore", 0.21, 1.4, -7), ("s_creak_seat", 2.08, 0.5, -6, -3, 0.3)]],   # head down, antlers first
 "colpo": [[("k_swing_deep", 0.16, 0.35, -6), ("s_wood_roll", 0.11, 0.5, -6, -8)], [("s_debris", 0.32, 0.7, -2)]],
 "colpo_forte": [[("s_debris", 0.32, 0.7, -4), ("s_creak_seat", 0.84, 0.2, -6, -6)]],
 "colpito": [[("s_wood_heavy", 2.27, 0.4, -2), ("s_creak_seat", 0.84, 0.2, -5, -6, 0.05)],
             [("s_wood_heavy", 13.33, 0.35, -1)], [("s_airy_creak", 0.75, 0.45, -3)]],
 "a_terra": [[("s_creak_seat", 2.08, 1.4, -6), ("s_wood_heavy", 20.92, 0.55, -5, -2, 0.6)]],
 # It creaks, falls to its knees, topples over and breaks into a heap of dark wood and moss.
 "morte": [[("s_creak_seat", 0.46, 1.5, -7), ("s_wood_heavy", 27.34, 0.55, -6, 0, 0.9), ("s_wood_heavy", 37.60, 0.55, -4, -3, 1.3),
            ("s_pine", 6.30, 1.0, -5, -6, 1.3), ("s_boom", 0.27, 2.2, -4, -8, 0.9)]],
 "passo": [[("s_wood_heavy", t, 0.5, -4, -2)] for t in (49.66, 62.68, 69.18)],
 "fatality": [[("film:cornuto", 0.0, 6.0, 0, 0)]],   # its one-handed finisher film's own soundtrack (Kling): roots, his screams
 "sepolto": [[("film:cornuto/sepolto", 0.0, 6.0, 0, 0)]],   # the same for its two-handed (greatsword) film
}
# --- Monti
# Orco and troll: remade from Sonniss (docs/suoni_candidati.md), no Freesound monster sources.
# carica: the voice as the wind-up starts; colpo: the whoosh, timed to the blow; the rest from the events.
R["orco"] = {   # a brute, a man's chest: the orc voice, the sea beast's pain, the stuttered death
 "verso": [[("s_werewolf", 0.19, 1.8, -3)], [("s_screech_breath", 0.01, 0.87, -5)]],
 "carica": [[("s_orc_attack", 0.07, 0.55, -1)], [("s_exhale", 0.0, 0.37, -3)], [("s_orc_attack", 0.07, 0.5, -2.5)]],
 "carica_forte": [[("s_orc_attack", 0.07, 2.42, -1)]],
 "colpo": [[("k_swing_deep", 0.16, 0.35, -3)], [("k_whoosh3", 0.58, 0.5, -4)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35, -5), ("s_exhale", 0.0, 0.37, -4, -4)]],
 "colpito": [[("s_sea_pain", 0.11, 0.6, -2)], [("s_sea_pain", 1.5, 0.6, -3)], [("s_screech_breath", 0.01, 0.5, -4)]],
 "a_terra": [[("s_sea_pain", 0.11, 1.6, -3), ("k_impact", 0.0, 0.44, -8, -4, 0.55)]],
 "morte": [[("s_flutter_death", 0.03, 2.4, -4), ("k_impact", 0.0, 0.44, -8, -3, 1.3)]],
 "passo": steps("k_impact", [0.0], 0.3, -10),
}
R["troll"] = {   # a mountain of meat: dinosaurs, a semitone or more down
 "verso": [[("s_eating", 13.09, 1.05, -3)], [("s_eating", 4.91, 0.97, -3)], [("s_eating", 1.84, 0.9, -4)]],
 "carica": [[("s_herbivore", 0.21, 0.7, -3)], [("s_raptor", 0.02, 0.6, -8)]],
 "carica_forte": [[("s_trex", 0.15, 2.3, -2, 0, 0, BIG)]],
 "colpo": [[("k_swing_deep", 0.16, 0.35, -6)], [("k_whoosh3", 0.58, 0.5, -7)]],
 "colpo_forte": [[("k_swing_deep", 0.16, 0.35, -8), ("s_raptor", 0.02, 0.5, -9, -6)]],
 "colpito": [[("s_herbivore", 5.0, 0.8, -3)], [("s_eating", 2.95, 0.63, -4)], [("s_raptor", 0.02, 0.5, -7)]],
 "a_terra": [[("s_herbivore", 6.83, 1.7, -4), ("k_impact", 0.0, 0.44, -10, -2, 0.6)]],
 "morte": [[("s_herbivore", 6.83, 3.6, -5, 0, 0, BIG), ("k_impact", 0.0, 0.44, -11, 0, 2.2)]],
 "passo": steps("k_impact", [0.0], 0.35, -12),
}
R["guardiano"] = {   # stone: ice cracking for the rock, moaning metal for the voice, dark thuds for the weight
 "verso": [[("s_metal_scrape", 0.41, 2.0, -5), ("s_ice_drift", 20.0, 1.5, -4, -8, 0.3)],
           [("s_metal_screech", 1.0, 1.6, -7)]],
 "carica": [[("s_ice_fissure", 0.32, 0.6, -4), ("s_trex", 0.15, 0.6, -10, -6)],
            [("s_ice_snap", 0.54, 0.5, -5), ("s_metal_scrape", 0.41, 0.6, -6, -6)]],
 "carica_forte": [[("s_metal_screech", 0.16, 1.3, -6), ("s_trex", 0.15, 1.2, -9, -4, 0, BIG)]],
 "esecuzione": [[("s_metal_screech", 0.16, 2.4, -6), ("s_trex", 0.15, 2.3, -9, -4, 0, BIG)]],   # it devours: 5.9 s
 "colpo": [[("s_debris", 0.32, 0.7, -4)], [("s_debris", 0.32, 0.7, -6), ("k_swing_deep", 0.16, 0.35, -8, -6)]],
 "colpo_forte": [[("s_debris", 0.32, 0.7, -7), ("s_ice_fissure", 0.32, 0.5, -6, -6)]],
 "colpito": [[("s_ice_snap", 0.54, 0.46, -3), ("s_metal_thud", 0.01, 0.4, -2, -6)],
             [("s_ice_snap", 1.75, 0.41, -4)], [("s_ice_crush", 0.25, 0.45, -3)]],
 "a_terra": [[("s_ice_crush", 0.25, 1.33, -4), ("s_wood_heavy", 2.27, 0.6, -6, -3, 0.5)]],
 # It falls apart into a pile of stones (tools/make_prompts.py): crumbling, a grinding settle, the last block.
 "morte": [[("s_ice_crush", 0.25, 1.33, -5), ("s_ice_drift", 30.0, 1.5, -3, -4, 0.4),
            ("s_wood_heavy", 13.33, 0.55, -7, 0, 0.9), ("s_boom", 0.27, 2.5, -3, -6)]],
 "passo": [[("s_wood_heavy", t, 0.5, -6)] for t in (20.92, 27.34, 37.60)],
}

R["drago"] = {   # the Red Dragon (no Kling audio: it has music in it): dinosaurs far down and in a big space,
                 # its fire a deep fire whoosh over a burning crackle; it never walks. "ruggito": heard on the map.
 "verso": [[("s_herbivore", 6.83, 1.6, -6, 0, 0, BIG)], [("s_trex", 0.15, 1.2, -5, 0, 0, BIG)]],
 "carica": [[("s_trex", 0.15, 0.8, -4)], [("s_herbivore", 0.21, 0.7, -5)]],
 "colpo": [[("k_swing_deep", 0.16, 0.35, -9), ("s_raptor", 0.02, 0.5, -8, -4)]],
 "carica_forte": [[("s_herbivore", 0.21, 1.3, -6, 0, 0, BIG)]],
 "colpo_forte": [[("s_fire_growl", 0.0, 2.4, -3), ("s_flame_burn", 1.0, 1.8, 0, -4, 0.2), ("s_trex", 0.15, 1.6, -6, -6)]],
 "colpito": [[("s_herbivore", 5.0, 0.9, -5)], [("s_trex", 2.0, 0.8, -5)]],
 "morte": [[("s_herbivore", 6.83, 3.6, -7, 0, 0, BIG), ("s_boom", 0.27, 2.5, -4, -4, 1.6)]],
 "esecuzione": [[("s_trex", 0.15, 0.8, -5), ("s_fire_growl", 0.0, 2.4, -4, 0, 0.7), ("s_flame_burn", 2.0, 2.4, 0, -3, 0.8),
                 ("s_herbivore", 6.83, 1.6, -5, -4, 2.0, BIG)]],
 "ruggito": [[("s_trex", 0.15, 2.3, -4, 0, 0, BIG)]],
}

# A monster's finisher: its charge roar, then the blow on the knight with a touch of what it is made of.
TEXTURE = {"guardiano": ("s_ice_crush", 0.25, 0.6, -4, -3), "melmoide": ("s_splat", 0.0, 0.26, -3, -2),
           "annegato": ("s_water_hit", 0.14, 0.5, -4, -4), "scheletro": ("s_bones", 0.03, 0.4, 0, -4),
           "spettro": ("s_ethereal", 0.01, 0.6, 0, -6, 0, ECHO), "drago": ("s_flame_burn", 3.0, 0.8, 0, -3)}
for kind in list(R):
    if kind == "knight":
        continue
    R[kind].setdefault("esecuzione", R[kind]["carica_forte"])
    R[kind]["esecuzione_colpo"] = [[("k_hitbody", 0.06, 0.5, -4), ("k_impact", 0.0, 0.44, -6, -3)]
                                   + ([TEXTURE[kind]] if kind in TEXTURE else [])]

DIRS = {"knight": "assets/characters/knight_sprites/suoni"}
for kind in R:
    if ONLY and kind not in ONLY:
        continue
    out = os.path.join(ROOT, DIRS.get(kind, f"assets/characters/monsters/{kind}/suoni"))
    if os.path.isdir(out):
        for f in os.listdir(out):
            if f.endswith(".ogg"): os.remove(os.path.join(out, f))
    os.makedirs(out, exist_ok=True)
    for name, variants in R[kind].items():
        for i, v in enumerate(variants):
            fn = name if len(variants) == 1 else f"{name}_{i + 1}"
            build(os.path.join(out, fn + ".ogg"), name, v)
    print(kind, len(os.listdir(out)))

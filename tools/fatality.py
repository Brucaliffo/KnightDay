# The pre-fatality music: python3 -I tools/fatality.py art_src/suoni/fatality_scaricati <out dir> <tmp dir> <reel.mp3>
# The game uses tensione_coro (assets/audio/scontri/fatality_tensione.ogg) and colpo_impatto (fatality_colpo.ogg).
import sys; sys.path.insert(0, '/Users/danilomombrini/Library/Python/3.12/lib/python/site-packages')
import subprocess, numpy as np, os
SRC, OUT, TMP = sys.argv[1], sys.argv[2], sys.argv[3]
SR = 44100
def ld(n, st, dur, g=0.0, semis=0.0):
    af = f"atrim={st}:{st+dur},asetpts=PTS-STARTPTS" + (f",asetrate={int(SR*2**(semis/12))},aresample={SR}" if semis else "")
    a = np.frombuffer(subprocess.run(["ffmpeg","-v","error","-i",f"{SRC}/{n}.ogg","-ac","2","-ar",str(SR),"-af",af,"-f","f32le","-"],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
    return a * 10**(g/20)
def mix(layers, length):
    m = np.zeros((int(length*SR), 2), np.float32)
    for a, off in layers:
        o = int(off*SR); a = a[:len(m)-o]; m[o:o+len(a)] += a
    m[:441] *= np.linspace(0,1,441)[:,None]; f = int(0.4*SR); m[-f:] *= np.linspace(1,0,f)[:,None]**2
    return m
def norm(m, pk): return m * 10**(pk/20) / max(1e-6, np.abs(m).max())
def save(m, path):
    t = os.path.join(TMP, "x.f32"); m.astype(np.float32).tofile(t)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i",t,"-c:a","libvorbis","-q:a","6",path],check=True)
L = 5.5
T = {
 "tensione_orchestra": mix([(ld("crescendo", 1.0, 5.6), 0), (ld("cassa", 0.0, 5.5, -7), 0)], L),
 "tensione_coro": mix([(ld("coro", 0.0, 5.5, -2), 0), (ld("tamburo", 0.0, 5.5, -4, -2), 0), (ld("riser", 3.0, 5.5, -8), 0)], L),
 "tensione_riser": mix([(ld("riser", 1.5, 5.5), 0), (ld("cassa", 0.0, 5.5, -5), 0), (ld("coro", 0.0, 5.5, -10), 0)], L),
}
C = {
 "colpo_impatto": mix([(ld("impatto", 0.0, 3.5), 0)], 3.5),
 "colpo_sting": mix([(ld("impatto", 0.0, 3.5), 0), (ld("sting", 2.0, 3.5, -6), 0)], 3.5),
}
os.makedirs(OUT, exist_ok=True)
for k, m in {**T, **C}.items(): save(norm(m, -3), f"{OUT}/{k}.ogg")
# listening reel: each tension, cut by the blow 4.4 s in (an execution landing then)
def speak(t):
    f = os.path.join(TMP, "s.aiff"); subprocess.run(["say","-v","Alice","-o",f,t],check=True)
    return np.repeat(np.frombuffer(subprocess.run(["ffmpeg","-v","error","-i",f,"-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True).stdout,np.float32)[:,None],2,1)*0.5
parts = []
for i, (tk, tm) in enumerate(T.items(), 1):
    for ck, cm in C.items():
        parts.append(speak(f"Versione {i}, {ck.split('_')[1]}")); parts.append(np.zeros((int(0.5*SR),2),np.float32))
        cut = int(4.4*SR); t = norm(tm,-3)[:cut].copy(); t[-2205:] *= np.linspace(1,0,2205)[:,None]
        parts += [t, norm(cm,-3), np.zeros((int(1.0*SR),2),np.float32)]
r = os.path.join(TMP, "r.f32"); np.concatenate(parts).astype(np.float32).tofile(r)
subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i",r,"-c:a","libmp3lame","-b:a","192k",sys.argv[4]],check=True)
print("ok")

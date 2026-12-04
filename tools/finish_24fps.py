# python3 tools/finish_24fps.py WORKDIR MONSTER... (from the project folder): re-cut finishers at 24 fps (the sources' own rate), check the new even
# frames are the old ones, carry over the hand-placed data with frame numbers doubled, install.
import json, os, shutil, subprocess, sys
import numpy as np
from PIL import Image
S = sys.argv[1]
CMD = {   # each one's recorded export (art_src/mostri/<m>/clip.prompt.md), without --hit/--fps
 "cavaliere_caduto": "gola.mp4 --steel 652 --clean-edge --place 415.04,650,0.7353 --sharpen 70",
 "cornuto": "radici.mp4 --steel 652 --clean-edge --place 461.9,650,0.6173 --px 480 --sharpen 70",
 "guardiano": "pietrificazione.mp4 --steel 652 --clean-edge --place 417.68,650,0.5682 --px 480 --sharpen 70",
 "lupo_mannaro": "ululato.mp4 --steel 652 --clean-edge --place 400.88,650,0.7212 --sharpen 70",
 "melmoide": "divora_robusto_b.mp4 --steel 652 --place 407.8,650,0.7075",
 "spettro": "anima.mp4 --steel 652 --clean-edge --place 371.33,650,0.75 --sharpen 70",
}
def two(f): return f if f >= 100000 else f * 2
for m in sys.argv[2:]:
    dst = f"assets/characters/monsters/{m}/esecuzione"
    old = json.load(open(f"{dst}/anim.json"))
    assert old["fps"] == 12, m
    src, *rest = CMD[m].split()
    out = f"{S}/fin24/{m}"
    subprocess.run([sys.executable, "tools/video_to_sprites.py", f"art_src/mostri/{m}/{src}", "--name", "esecuzione",
                    "--out", out, "--fps", "24", "--start", "0", "--end", "5.99", "--hit", str(old["hit"] * 2), *rest],
                   check=True, capture_output=True)
    new_dir = f"{out}/esecuzione"
    new = json.load(open(f"{new_dir}/anim.json"))
    # The in-between frames may reach further: a bigger canvas, the anchor moves by (dx, dy).
    dx = new["anchor"][0] - old["anchor"][0]
    dy = new["anchor"][1] - old["anchor"][1]
    ox, oy = round(dx), round(dy)
    W, H = old["size"]
    worst = 0.0
    for i in range(old["frames"]):
        a = np.asarray(Image.open(f"{dst}/{i:03d}.png").convert("RGBA"), dtype=np.int16)
        b = np.asarray(Image.open(f"{new_dir}/{2 * i:03d}.png").convert("RGBA"), dtype=np.int16)[oy:oy + H, ox:ox + W]
        worst = max(worst, float(np.abs(a - b).mean()) if a.shape == b.shape else 99.0)
    assert worst < (0.5 if (ox, oy) == (0, 0) and dx == dy == 0 else 4.0), (m, worst, dx, dy)
    if "blood" in old: new["blood"] = [[two(e[0]), e[1] + dx, e[2] + dy, *e[3:]] for e in old["blood"]]
    if "gush" in old: new["gush"] = [[two(e[0]), two(e[1]), e[2] + dx, e[3] + dy] for e in old["gush"]]
    if "prey" in old: new["prey"] = [old["prey"][0] + dx, old["prey"][1] + dx, two(old["prey"][2]), two(old["prey"][3])]
    if "remains" in old: new["remains"] = [[e[0] + dx, e[1] + dy, *e[2:]] for e in old["remains"]]
    new["hit"] = old["hit"] * 2
    for f in os.listdir(dst):
        if f.endswith(".png"): os.remove(os.path.join(dst, f))
    for f in os.listdir(new_dir):
        if f.endswith(".png"): shutil.copy(os.path.join(new_dir, f), dst)
    json.dump(new, open(f"{dst}/anim.json", "w"), indent=1)
    print(m, "ok:", new["frames"], "frames at", new["fps"], "fps, size", new["size"], "anchor moved", round(dx, 2), round(dy, 2), "old frames differ by", round(worst, 3))

# Collects the game's texts for translation: python3 -I tools/testi.py ROOT [--report]
# Every Italian text in scripts/*.gd that a player can read becomes a key of assets/lingue/<code>.json
# (scripts/lingua.gd). The translations already written are kept, new texts get "" (shown in Italian
# until translated), texts no longer in the code are dropped. --report lists what is still to do.
import json, os, re, sys

ROOT = sys.argv[1]
LANGS = ["en"]
# Not for players, or translated on their own: the prologue and the finale have their own
# English (prologo_testi.gd, finale_testi.gd),
# the theatre scripts only record videos.
SKIP_FILES = {"settings.gd", "watchdog.gd", "scene_light.gd", "prologo_testi.gd", "prologo2_testi.gd", "finale_testi.gd",
              "teatro_locanda.gd", "teatro_prologo.gd", "trailer.gd", "theatre.gd", "steam_link.gd"}
SKIP_CALL = re.compile(r'(?<![.\w])(print|prints|printerr|push_warning|push_error|assert|_log|load|preload|has_method|'
                       r'get_node|call|connect|is_action|emit_signal|set_shader_parameter|get_bus_index)\s*\(|\bname\s*=\s*"')
# Short lowercase words a player reads but the filter takes for ids (they reach tr() through a variable).
EXTRA = ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic", "pronto", "ospita", "ha scelto", "bot", "forza", "vigore", "cura", "no", "ovest", "est", "armatura", "arma", "scudo",
         "Castello Malaspina", "Castello De' Ferrai", "Castello Valdieri", "Castello Roccabruna"]
# Strings the filter takes for texts but nobody reads: names, node classes, a shader, fragments of
# texts built elsewhere (the castles' full names are in EXTRA).
NOT_TEXT = {" (liv.", " (liv. ", "&list", "Master", "Danilo", "Pippo", "Prova", "Rivale", "KnightDay", "Button", "OptionButton",
            "CheckBox", "LineEdit", "Label", "Picture", "HSlider", "PanelContainer", ".tmp", ".save", "frames ", "Castello ",
            "%s · %s · %d min · %s", "MusicDirector", "N / Select", "modulate:a", "color:a", "steam:%d|%s"}
WRAPPED = re.compile(r'\b(?:tr|Lingua\.t)\("((?:[^"\\\n]|\\.)*)"\)')
STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def visible(s):
    if len(s) < 2 or re.search(r'res://|user://|\.(png|ogg|ogv|gd|tscn|json|cfg)\b', s):
        return False
    if re.fullmatch(r'[a-z0-9_]+', s) or re.fullmatch(r'[%\d\s.,:·×x/()+\-#a-f]*', s):
        return False          # ids, keys, colours, bare formats
    if " " not in s and (re.search(r'[_/]', s) or s.isupper() or s.startswith("--")):
        return False          # node names, paths, flags, constants
    return bool(re.search(r'[A-Za-zÀ-ÿ]{2,}', s))


def strip_comment(line):
    inside = False
    for i, c in enumerate(line):
        if c == '"' and (i == 0 or line[i - 1] != "\\"):
            inside = not inside
        elif c == "#" and not inside:
            return line[:i]
    return line


def texts():
    out, where = [], {}
    for f in sorted(os.listdir(os.path.join(ROOT, "scripts"))):
        if not f.endswith(".gd") or f in SKIP_FILES:
            continue
        for line in open(os.path.join(ROOT, "scripts", f), encoding="utf-8"):
            code = strip_comment(line)
            if SKIP_CALL.search(code):
                continue
            wrapped = {m.group(1) for m in WRAPPED.finditer(code)}
            for m in STRING.finditer(code):
                s = m.group(1).replace('\\n', '\n').replace('\\"', '"').replace('\\t', '\t')
                if (visible(s) or m.group(1) in wrapped) and s not in out and s not in NOT_TEXT and not s.startswith("shader_type"):
                    out.append(s)
                    where[s] = f
    for s in EXTRA:
        if s not in out:
            out.append(s)
            where[s] = "(parole brevi)"
    return out, where


keys, where = texts()
for code in LANGS:
    path = os.path.join(ROOT, "assets/lingue", code + ".json")
    old = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    new = {k: old.get(k, "") for k in keys}
    gone = [k for k in old if k not in new and old[k]]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(new, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    todo = [k for k in new if not new[k]]
    print(f"{code}: {len(new)} testi, {len(new) - len(todo)} tradotti, {len(todo)} da tradurre, {len(gone)} tolti")
    if "--report" in sys.argv:
        last = None
        for k in todo:
            if where[k] != last:
                last = where[k]
                print(last)
            print("  -", k.replace("\n", "\\n"))

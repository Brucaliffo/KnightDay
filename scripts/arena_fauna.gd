extends Node2D
## Life in the arena's painting, only for the eye (nothing travels over the network): it lives inside
## a parallax layer (arena_view.gd), so it slides with it and what stands nearer hides it in part.
## Who lives where is in ZONES ("far": far.png's layer, "mid": mid.png's), how each moves in SPECIES:
##   grazer   stands at the back of the clearing grazing, looks up now and then, at last bounds away
##            (another may come back later): deer, ibex
##   flock    a few crossing the sky now and then: sparrows (in bursts), crows, bats (erratic),
##            herons (slow), the eagle (one, soaring)
##   flutter  over the bushes: butterflies; dragonflies dart and hover
##   hopper   frogs at the water's edge, sitting and leaping
##   runner   rats scurrying along the back of the floor, stopping to sniff
##   visitor  comes out of the bushes at the back of the clearing, stops and looks at the fight, then
##            walks into the bushes again (they hide it as it walks in), back where it came from or
##            on into others, at random: the stag
## In the dark places (arena_view.gd: the lairs, and the dark paintings) pairs of red or yellow eyes
## open in the darkest corners, blink, look about and close again.
## Painted like the rest (tools/art_manifest.json "fauna_arena_*", and the map's deer and heron), shown
## a little soft (the picture shrunk below the size it is drawn at) and tinted toward the haze behind.

const ResFile = preload("res://scripts/res_file.gd")
const BG := "res://assets/backgrounds/"
const MAP := "res://assets/map/fauna/"

const ZONES := {
	"foresta": {"far": ["cervo", "passero"], "mid": ["farfalla"]},
	"palude": {"far": ["airone"], "mid": ["libellula", "rana"]},
	"rovine": {"far": ["corvo"], "mid": ["farfalla"]},
	"monti": {"far": ["aquila", "stambecco"], "mid": []},
	"osservatorio": {"far": ["corvo", "pipistrello"], "mid": []},
	"tana": {"far": ["pipistrello"], "mid": ["topo"]},
}

## Paintings whose animals are their own, not their land's (by layer).
const PAINTING_ZONES := {
	"foresta": {"far": ["passero"], "mid": ["farfalla", "cervo_visita"]},
	# (the mice on the floor layer: in the middle one they had to stand above the floor's soft edge,
	# and looked to run up the wall)
	"rovine/1": {"far": ["corvo"], "mid": ["farfalla"], "floor": ["topo_rovine"]},
	"rovine/2": {"far": ["corvo"], "mid": ["farfalla"], "floor": ["topo_rovine"]},
	"rovine/3": {"far": ["corvo"], "mid": ["farfalla"], "floor": ["topo_rovine"]},
	# (the mouse on the floor, down off the back edge: in the middle layer it ran in the air before the walls)
	"tana_foresta/1": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_foresta/2": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_foresta/3": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_rovine/1": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_palude/1": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_palude/2": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_palude/3": {"far": ["pipistrello"], "floor": ["topo"]},
	"tana_monti/3": {"far2": ["pipistrello"], "floor": ["topo"]},   # (the bats in front of the waterfall's cliffs)
}

## How far down from the back of the floor the runners go, by painting (stage px).
const RUNNER_DOWN := {"tana_foresta/1": 34.0, "tana_foresta/2": 30.0, "tana_foresta/3": 30.0, "tana_rovine/1": 26.0, "tana_monti/3": 30.0, "tana_palude/1": 30.0, "tana_palude/2": 30.0, "tana_palude/3": 30.0}

## dir: where the pictures are; h: drawn this tall (px, the whole picture: ~80% of it is the animal).
# The eagle's wingbeat (Kling clip, art_src/clips/aquila_volo_kling.mp4): the wings rise over 15
# frames and fall back the same way.
const AQUILA_BATTITO := ["aquila_battito_01", "aquila_battito_02", "aquila_battito_03", "aquila_battito_04", "aquila_battito_05", "aquila_battito_06", "aquila_battito_07", "aquila_battito_08", "aquila_battito_09", "aquila_battito_10", "aquila_battito_11", "aquila_battito_12", "aquila_battito_13", "aquila_battito_14", "aquila_battito_15", "aquila_battito_14", "aquila_battito_13", "aquila_battito_12", "aquila_battito_11", "aquila_battito_10", "aquila_battito_09", "aquila_battito_08", "aquila_battito_07", "aquila_battito_06", "aquila_battito_05", "aquila_battito_04", "aquila_battito_03", "aquila_battito_02"]

const SPECIES := {
	"cervo": {"type": "grazer", "dir": MAP, "h": 58.0, "graze": "cervo_bruca", "alert": "cervo_allerta",
		"run": ["cervo_raccolto", "cervo_salto"], "fps": 6.0, "speed": 150.0, "feet": Vector2(128, 232)},
	# Walks (a stride of 17 frames from a Kling clip, painted in Foresta 1), stops, turns its head to us.
	"cervo_visita": {"type": "visitor", "dir": BG + "foresta/fauna/", "h": 74.0, "stand": "cervo_fermo",
		"look": "cervo_guarda", "run": ["cervo_passo_01", "cervo_passo_02", "cervo_passo_03", "cervo_passo_04",
		"cervo_passo_05", "cervo_passo_06", "cervo_passo_07", "cervo_passo_08", "cervo_passo_09",
		"cervo_passo_10", "cervo_passo_11", "cervo_passo_12", "cervo_passo_13", "cervo_passo_14",
		"cervo_passo_15", "cervo_passo_16", "cervo_passo_17"], "fps": 12.0, "speed": 36.6,
		"feet": Vector2(128, 236), "first": 2.0, "every": [35.0, 70.0], "walk": [90.0, 140.0]},
	"stambecco": {"type": "grazer", "dir": BG + "monti/fauna/", "h": 54.0, "graze": "stambecco_bruca",
		"alert": "stambecco_fermo", "run": ["stambecco_salto", "stambecco_fermo"], "fps": 5.0, "speed": 130.0},
	"passero": {"type": "flock", "dir": BG + "foresta/fauna/", "flap": ["uccello_ali_su", "uccello_planata", "uccello_ali_giu", "uccello_planata"],
		"glide": "uccello_planata", "n": [3, 6], "size": [32.0, 43.0], "speed": [130.0, 190.0], "beat": 12.0, "style": "burst", "every": [14.0, 30.0]},
	"corvo": {"type": "flock", "dir": BG + "rovine/fauna/", "flap": ["corvo_su", "corvo_planata", "corvo_giu", "corvo_planata"],
		"glide": "corvo_planata", "n": [1, 4], "size": [50.0, 66.0], "speed": [110.0, 150.0], "beat": 6.0, "style": "steady", "every": [12.0, 26.0]},
	"pipistrello": {"type": "flock", "dir": BG + "_tane/fauna/", "flap": ["pipistrello_su", "pipistrello_chiuso", "pipistrello_giu", "pipistrello_chiuso"],
		"glide": "pipistrello_chiuso", "n": [2, 5], "size": [44.0, 58.0], "haze": 0.12, "speed": [150.0, 210.0], "beat": 16.0, "style": "erratic", "every": [8.0, 20.0]},
	"airone": {"type": "flock", "dir": MAP, "flap": ["airone_ali_su", "airone_ali_giu"], "glide": "airone_ali_su",
		"n": [1, 2], "size": [80.0, 100.0], "speed": [70.0, 95.0], "beat": 2.5, "style": "steady", "every": [18.0, 34.0]},
	"aquila": {"type": "flock", "dir": BG + "monti/fauna/", "flap": AQUILA_BATTITO,
		"glide": "aquila_planata", "n": [1, 1], "size": [37.0, 47.0], "speed": [55.0, 80.0], "beat": 22.0, "style": "soar", "every": [16.0, 30.0], "startle": [0, 0]},
	"farfalla": {"type": "flutter", "dir": BG + "foresta/fauna/", "frames": ["farfalla_aperta", "farfalla_mezza", "farfalla_chiusa", "farfalla_mezza"],
		"h": 20.0, "beat": 16.0, "n": [2, 4], "style": "flutter"},
	"libellula": {"type": "flutter", "dir": BG + "palude/fauna/", "frames": ["libellula_su", "libellula_piana", "libellula_giu", "libellula_piana"],
		"h": 26.0, "beat": 30.0, "n": [2, 3], "style": "dart"},
	"rana": {"type": "hopper", "dir": BG + "palude/fauna/", "sit": "rana_seduta", "jump": "rana_salto", "land": "rana_atterra",
		"h": 24.0, "n": [1, 3]},
	"topo": {"type": "runner", "dir": BG + "_tane/fauna/", "run": ["topo_corsa1", "topo_corsa2"], "stop": "topo_annusa",
		"h": 22.0, "fps": 12.0, "speed": 170.0, "every": [6.0, 16.0]},
	## Mice in the ruins: one slips out from between the stones at the back, sniffs, and dashes off the
	## stage (the nearer side, mostly); a heavy blow sends a couple scurrying at once.
	"topo_rovine": {"type": "burrow", "dir": BG + "_tane/fauna/", "run": ["topo_corsa1", "topo_corsa2"], "stop": "topo_annusa",
		"h": 36.0, "fps": 14.0, "speed": 190.0, "every": [9.0, 20.0], "peek": [0.7, 1.6]},
}

const SOFT := 0.7                 # picture pixels per stage pixel: below 1, a soft painted look
const EYES_MOST := 3              # pairs open at once, per layer
# Paintings where the eyes go only where they are told (stage points, by layer), not in the darkest
# corners found by themselves: in the Witness's observatory the dark is between the columns and
# under the door, where they do not belong, so only in the arches of the balustrade, low at the sides.
const EYE_SPOTS := {
	"osservatorio/1": {"floor": [Vector2(18, 428), Vector2(54, 430), Vector2(1248, 428)]},
	# (in the dark gaps between the thorns, behind them: found by themselves they sat on a branch)
	"tana_foresta/2": {"far2": [Vector2(1210, 200), Vector2(1155, 305)]},
	"tana_foresta/3": {"far2": [Vector2(90, 391), Vector2(207, 385)]},
	# (under the lid of the broken tomb on the left)
	"tana_rovine/1": {"far2": [Vector2(362, 350)]},
	# (none for now: found by themselves they sat in the wrong places; where, still to be chosen)
	"tana_monti/2": {"far": []},
}
# A beast in a painting's far doorway: big eyes that open high in the dark and come slowly down, as a
# huge hound lowering its head to look at the fight, then shut. By painting and layer: [from, to] in
# stage points.
const BEAST := {
	"tana_rovine/3": {"far": [Vector2(818, 338), Vector2(818, 396)]},
}
const EYE_COLORS := [Color(1.0, 0.18, 0.08), Color(1.0, 0.78, 0.15), Color(1.0, 0.45, 0.05)]

var _rng := RandomNumberGenerator.new()
var _tex := {}                    # path -> [Texture2D, shrink, feet in the picture]
var _haze := Color(0.5, 0.55, 0.62)
var _down := 0.0                 # runners this far below the back of the floor (RUNNER_DOWN)
var _ground_y := 450.0            # the back of the clearing, on the stage
var _spots: Array[float] = []     # x where an animal standing at the back can be seen
var _sky := Rect2(-200, 40, 1680, 240)
var _t := 0.0
var _kind := "far"
var _actors: Array = []           # Dictionaries, one per animal (or flock member), see _step_*
var _flocks: Array = []           # [species, next time]
var _grazers: Array = []          # [species, back at (-1: there or none)]
var _runners: Array = []          # [species, next time]
## The middle layer's alpha at a stage point (arena_view.gd): where its stones stand.
var stones: Callable
var _paint: Callable              # this layer's own colour at a stage point (setup)
var _burrows: Array = []          # [species, next time, x of the holes among the stones]
var _visitors: Array = []         # [species, next time (-1: about), bushes x]
var _dark_spots: Array[Vector2] = []
var _beast: Array = []           # [from, to]: this layer's beast in the dark (BEAST)
var _next_beast := 0.0
var _eyes: Array = []             # {pos, color, born, life, blink, look, size, gap}
var _next_eyes := 0.0
var _glow: Texture2D = null
var _calm := 0.0                 # no new fright before this (startle)


## kind: "far" or "mid". `look(x, y)` -> how much of this layer shows at a stage point (0..1);
## `paint(x, y)` -> this layer's own colour there; `haze(x, y)` the far colour there; `dark`: eyes.
func setup(location: String, kind: String, ground_y: float, look: Callable, paint: Callable, haze: Callable, dark: bool) -> bool:
	var base := location.get_slice("/", 0)
	var zone := "tana" if base.begins_with("tana_") else base
	var who: Array = (PAINTING_ZONES.get(location, ZONES.get(zone, {})) as Dictionary).get(kind, [])
	var fixed: Variant = (EYE_SPOTS.get(location, {}) as Dictionary).get(kind) if EYE_SPOTS.has(location) else null
	if kind == "floor" and fixed == null and who.is_empty():
		return false   # the floor has no animals: only eyes told to be there, or a painting's own
	if who.is_empty() and not dark:
		return false
	_kind = kind
	_down = float(RUNNER_DOWN.get(location, 0.0))
	_paint = paint
	_rng.seed = hash(location + kind)
	_ground_y = ground_y - 8.0   # a little behind the painted floor's soft back edge
	for x in range(80, 1220, 20):
		if float(look.call(float(x), _ground_y - 28.0)) > 0.7 and float(look.call(float(x), _ground_y - 4.0)) > 0.4:
			_spots.append(float(x))
	_haze = haze.call(640.0, ground_y - 80.0)
	var best := -1.0
	for y in range(60, int(_ground_y) - 110, 10):   # flocks fly where the back shows most
		var seen := 0.0
		for x in range(0, 1281, 40):
			seen += float(look.call(float(x), float(y)))
		if seen > best:
			best = seen
			_sky = Rect2(-200, y - 30, 1680, 60)
	for name: String in who:
		var sp: Dictionary = SPECIES[name]
		if not _has(sp, _first_pose(sp)):
			continue
		match str(sp["type"]):
			"grazer":
				if not _spots.is_empty():
					_grazers.append([name, 0.0 if _rng.randf() < 0.75 else _rng.randf_range(15.0, 40.0)])
			"flock":
				_flocks.append([name, _rng.randf_range(2.0, 10.0)])
			"flutter":
				for i in _rng.randi_range(int(sp["n"][0]), int(sp["n"][1])):
					var home := Vector2(_rng.randf_range(120.0, 1160.0), ground_y - _rng.randf_range(15.0, 80.0))
					var s := _sprite(sp, str(sp["frames"][0]), float(sp["h"]))
					s.position = home
					s.modulate = Color(1, 1, 1).lerp(_haze, 0.25)
					_actors.append({"sp": name, "type": "flutter", "s": s, "home": home, "to": home, "ph": _rng.randf() * TAU, "rest": 0.0})
			"hopper":
				for i in _rng.randi_range(int(sp["n"][0]), int(sp["n"][1])):
					var s := _sprite(sp, str(sp["sit"]), float(sp["h"]), true)
					s.flip_h = _rng.randf() < 0.5
					s.position = Vector2(_rng.randf_range(100.0, 1180.0), _ground_y)
					s.modulate = Color(1, 1, 1).lerp(_haze, 0.3)
					_actors.append({"sp": name, "type": "hopper", "s": s, "until": _rng.randf_range(2.0, 6.0), "jump": -1.0, "from": 0.0, "dx": 0.0})
			"runner":
				_runners.append([name, _rng.randf_range(3.0, 10.0)])
			"burrow":
				# Where stones stand at the back, right down on the ground: their cracks are the holes.
				var holes: Array[float] = []
				# (on the floor in front of them: where the floor's own ruins don't stand)
				for x in range(60, 1240, 20):
					if stones.is_valid() and float(stones.call(float(x), _ground_y - 16.0)) > 0.9 \
							and float(stones.call(float(x), _ground_y - 40.0)) > 0.9 \
							and (paint.call(float(x), _ground_y - 12.0) as Color).a < 0.5:
						holes.append(float(x))
				if not holes.is_empty():
					_burrows.append([name, _rng.randf_range(3.0, 8.0), holes])
			"visitor":
				# Where bushes stand at the back of the clearing, tall enough to hide it.
				var bushes: Array[float] = []
				for x in range(60, 1240, 20):
					if (paint.call(float(x), _ground_y - 50.0) as Color).a > 0.9 and (paint.call(float(x), _ground_y - 20.0) as Color).a > 0.9:
						bushes.append(float(x))
				if not bushes.is_empty():
					_visitors.append([name, float(sp["first"]), bushes])
	var beast: Variant = (BEAST.get(location, {}) as Dictionary).get(kind)
	if beast != null:
		_beast = beast
		_next_beast = _rng.randf_range(3.0, 7.0)
		_glow = _make_glow()
	if dark and fixed != null:
		for p: Vector2 in fixed:
			_dark_spots.append(p)
		_next_eyes = _rng.randf_range(1.0, 4.0)
		_glow = _make_glow()
	elif dark and not EYE_SPOTS.has(location):
		for y in range(110, int(_ground_y) - 6, 14):   # the darkest corners where this layer shows
			for x in range(30, 1251, 14):
				if float(look.call(float(x), float(y))) < 0.9:
					continue
				if (paint.call(float(x), float(y)) as Color).get_luminance() > 0.1:
					continue
				var ok := true
				for o: Vector2 in [Vector2(-14, 0), Vector2(14, 0), Vector2(0, -10), Vector2(0, 10)]:
					if (paint.call(x + o.x, y + o.y) as Color).get_luminance() > 0.14 or float(look.call(x + o.x, y + o.y)) < 0.85:
						ok = false
						break
				if ok:
					_dark_spots.append(Vector2(x, y))
		_next_eyes = _rng.randf_range(1.0, 4.0)
		_glow = _make_glow()
	return true


static func _first_pose(sp: Dictionary) -> String:
	for k: String in ["graze", "stand", "glide", "sit", "stop"]:
		if sp.has(k):
			return str(sp[k])
	return str((sp["frames"] as Array)[0])


func _has(sp: Dictionary, pose: String) -> bool:
	return ResFile.exists(str(sp["dir"]) + pose + ".png")


## [texture shrunk so that drawn `h` tall it is a little soft, the shrink, the feet in the picture].
func _texture(sp: Dictionary, pose: String, h: float) -> Array:
	var path := str(sp["dir"]) + pose + ".png"
	if not _tex.has(path):
		var img := ResFile.image(path)
		if img == null:
			_tex[path] = [null, 1.0, Vector2.ZERO]
		else:
			var used := img.get_used_rect()
			var feet: Vector2 = sp.get("feet", Vector2(used.get_center().x, used.end.y))
			var shrink := clampf(h * SOFT / (img.get_height() * 0.8), 0.02, 1.0)
			img.fix_alpha_edges()
			img.resize(maxi(2, int(img.get_width() * shrink)), maxi(2, int(img.get_height() * shrink)), Image.INTERPOLATE_LANCZOS)
			_tex[path] = [ImageTexture.create_from_image(img), shrink, feet]
	return _tex[path]


func _sprite(sp: Dictionary, pose: String, h: float, on_feet := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.centered = not on_feet
	s.set_meta("h", h)
	s.set_meta("feet", on_feet)
	add_child(s)
	_show(s, sp, pose)
	return s


## Puts a pose on a sprite at its size (256 px pictures, ~80% of them the animal).
func _show(s: Sprite2D, sp: Dictionary, pose: String) -> void:
	var h: float = s.get_meta("h")
	var t: Array = _texture(sp, pose, h)
	s.texture = t[0]
	if s.texture == null:
		return
	var shrink: float = t[1]
	var sc := h / (256.0 * 0.8) / shrink
	s.scale = Vector2(sc, sc)
	if bool(s.get_meta("feet")):
		var feet := (t[2] as Vector2) * shrink
		if s.flip_h:   # flipped round the picture's own middle: the feet mirror too
			feet.x = float(s.texture.get_width()) - feet.x
		s.offset = -feet


func _process(delta: float) -> void:
	_t += delta
	for g: Array in _grazers:
		if float(g[1]) >= 0.0 and _t >= float(g[1]):
			_grazer_come(str(g[0]), float(g[1]) == 0.0)
			g[1] = -1.0
	for f: Array in _flocks:
		if _t >= float(f[1]):
			var sp: Dictionary = SPECIES[f[0]]
			f[1] = _t + _rng.randf_range(float(sp["every"][0]), float(sp["every"][1]))
			_flock_come(str(f[0]))
	for r: Array in _runners:
		if _t >= float(r[1]):
			var sp: Dictionary = SPECIES[r[0]]
			r[1] = _t + _rng.randf_range(float(sp["every"][0]), float(sp["every"][1]))
			_runner_come(str(r[0]))
	for b: Array in _burrows:
		if _t >= float(b[1]):
			var sp: Dictionary = SPECIES[b[0]]
			b[1] = _t + _rng.randf_range(float(sp["every"][0]), float(sp["every"][1]))
			_burrow_come(b, true)
	for v: Array in _visitors:
		if float(v[1]) >= 0.0 and _t >= float(v[1]):
			v[1] = -1.0
			_visitor_come(v)
	for i in range(_actors.size() - 1, -1, -1):
		var a: Dictionary = _actors[i]
		var gone := false
		match str(a["type"]):
			"grazer": gone = _step_grazer(a, delta)
			"flock": gone = _step_flock(a, delta)
			"flutter": _step_flutter(a, delta)
			"hopper": _step_hopper(a)
			"runner": gone = _step_runner(a, delta)
			"visitor": gone = _step_visitor(a, delta)
			"burrow": gone = _step_burrow(a, delta)
		if gone:
			(a["s"] as Node).queue_free()
			_actors.remove_at(i)
	if _glow != null:
		_step_eyes()
		queue_redraw()


# --- Grazers ----------------------------------------------------------------------------------

func _grazer_come(name: String, from_start: bool) -> void:
	var sp: Dictionary = SPECIES[name]
	var s := _sprite(sp, str(sp["graze"]), float(sp["h"]), true)
	s.modulate = Color(1, 1, 1).lerp(_haze, 0.65).darkened(0.1)
	var a := {"sp": name, "type": "grazer", "s": s, "do": "graze", "until": 0.0, "dir": 1.0}
	if from_start:
		s.flip_h = _rng.randf() < 0.5
		s.position = Vector2(_spots[_rng.randi() % _spots.size()], _ground_y)
		_grazer_graze(a)
	else:   # bounds in from a side and stops in sight
		a["dir"] = 1.0 if _rng.randf() < 0.5 else -1.0
		s.flip_h = float(a["dir"]) < 0.0
		s.position = Vector2(-100.0 if float(a["dir"]) > 0.0 else 1380.0, _ground_y)
		a["do"] = "come"
		a["until"] = _t + 2.0
	_actors.append(a)


func _grazer_graze(a: Dictionary) -> void:
	var sp: Dictionary = SPECIES[a["sp"]]
	a["do"] = "graze"
	_show(a["s"], sp, str(sp["graze"]))
	(a["s"] as Sprite2D).position.y = _ground_y
	a["until"] = _t + _rng.randf_range(3.0, 7.0)


func _step_grazer(a: Dictionary, delta: float) -> bool:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	match str(a["do"]):
		"run", "come":
			s.position.x += float(a["dir"]) * float(sp["speed"]) * delta
			var frames: Array = sp["run"]
			var frame := int(_t * float(sp["fps"])) % frames.size()
			_show(s, sp, str(frames[frame]))
			s.position.y = _ground_y - (absf(sin(_t * float(sp["fps"]) * PI * 0.5)) * 6.0 if frame == 1 else 0.0)
			if s.position.x < -140.0 or s.position.x > 1420.0:
				if str(a["do"]) == "run":
					for g: Array in _grazers:
						if g[0] == a["sp"]:
							g[1] = _t + _rng.randf_range(25.0, 60.0)
					return true
			elif str(a["do"]) == "come" and _t >= float(a["until"]) and _spots.has(snappedf(s.position.x, 20.0)):
				_grazer_graze(a)
		"graze", "alert":
			if _t < float(a["until"]):
				return false
			if str(a["do"]) == "alert" and _rng.randf() < 0.3:   # something startled it: off it goes
				a["do"] = "run"
				a["dir"] = -1.0 if s.position.x < 640.0 else 1.0
				s.flip_h = float(a["dir"]) < 0.0
			elif str(a["do"]) == "alert":
				_grazer_graze(a)
			else:
				a["do"] = "alert"
				_show(s, sp, str(sp["alert"]))
				a["until"] = _t + _rng.randf_range(1.5, 3.5)
	return false


# --- Visitors ---------------------------------------------------------------------------------

## Its edge in the bushes: the part of it on the bush's side of `edge` (stage x) is hidden, along a
## ragged leafy line; cut is that line in the picture's own x (0 its tail .. 1 its head), keep_head
## which side of it shows.
const BUSH_SHADER := """
shader_type canvas_item;
uniform float cut = -1.0;
uniform bool keep_head = true;
float h(float n) { return fract(sin(n * 91.7) * 43758.5453); }
void fragment() {
	float y = UV.y * 18.0;
	float leaf = mix(h(floor(y)), h(floor(y) + 1.0), smoothstep(0.0, 1.0, fract(y)));
	float line = cut + (leaf - 0.5) * 0.08;
	// COLOR is already the picture with its tint towards the haze: only its alpha is cut.
	float head_side = smoothstep(line - 0.025, line + 0.025, UV.x);
	COLOR.a *= keep_head ? head_side : 1.0 - head_side;
}
"""


func _visitor_come(v: Array) -> void:
	var name := str(v[0])
	var sp: Dictionary = SPECIES[name]
	var bushes: Array = v[2]
	# Out of a bush towards the middle of the clearing, where the fight is.
	var edge := float(bushes[_rng.randi() % bushes.size()])
	var dir := 1.0 if edge < 640.0 else -1.0
	var s := _sprite(sp, str((sp["run"] as Array)[0]), float(sp["h"]), true)
	s.flip_h = dir < 0.0
	var mat := ShaderMaterial.new()
	mat.shader = _bush_shader()
	s.material = mat
	s.modulate = Color(1, 1, 1).lerp(_haze, 0.4).darkened(0.08)
	s.position = Vector2(edge - dir * 60.0, _ground_y)
	_actors.append({"sp": name, "type": "visitor", "s": s, "do": "come", "dir": dir, "edge": edge,
		"stop": edge + dir * _rng.randf_range(float(sp["walk"][0]), float(sp["walk"][1])), "until": 0.0,
		"from": 0.0, "v": v, "look_s": null})


var _bush: Shader = null
func _bush_shader() -> Shader:
	if _bush == null:
		_bush = Shader.new()
		_bush.code = BUSH_SHADER
	return _bush


func _step_visitor(a: Dictionary, delta: float) -> bool:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	var dir := float(a["dir"])
	match str(a["do"]):
		"come", "go":
			s.position.x += dir * float(sp["speed"]) * delta
			var frames: Array = sp["run"]
			_show(s, sp, str(frames[int(_t * float(sp["fps"])) % frames.size()]))
			s.position.y = _ground_y
			if str(a["do"]) == "come":
				_set_side(s, a, true)   # what is still in the bush stays hidden
				if (s.position.x - float(a["stop"])) * dir >= 0.0:
					a["do"] = "look"
					_show(s, sp, str(sp["stand"]))
					s.position.y = _ground_y
					(s.material as ShaderMaterial).set_shader_parameter("cut", -1.0)   # all of it out
					(s.material as ShaderMaterial).set_shader_parameter("keep_head", true)
					a["from"] = _t
					a["until"] = _t + _rng.randf_range(5.0, 7.0)
					# Its head turned to us: a second picture over it, faded in and out.
					var look := _sprite(sp, str(sp["look"]), float(sp["h"]), true)
					look.flip_h = s.flip_h
					_show(look, sp, str(sp["look"]))
					look.position = s.position
					look.modulate = Color(s.modulate, 0.0)
					a["look_s"] = look
			else:
				_set_side(s, a, false)
				if (s.position.x - float(a["edge"])) * dir > 90.0:
					var v: Array = a["v"]
					v[1] = _t + _rng.randf_range(float(sp["every"][0]), float(sp["every"][1]))
					return true
		"look":
			# Stops, then turns its head to the fight and watches it, then looks away again.
			var look: Sprite2D = a["look_s"]
			var t0 := float(a["from"]) + 0.7
			var t1 := float(a["until"]) - 1.0
			var k := clampf((_t - t0) / 0.45, 0.0, 1.0) * clampf((t1 - _t) / 0.45, 0.0, 1.0)
			look.modulate.a = k
			s.self_modulate.a = 1.0 - k * k
			if _t >= float(a["until"]):
				look.queue_free()
				a["look_s"] = null
				s.self_modulate.a = 1.0
				a["do"] = "go"
				# Off into the bushes: half the time on along its way, into one further on (the
				# other side of where it stood), else it turns round, back into the one it came from.
				var ahead: Array[float] = []
				for x: float in a["v"][2]:
					var d := (x - s.position.x) * dir
					if d > 120.0 and d < 320.0:
						ahead.append(x)
				if not ahead.is_empty() and _rng.randf() < 0.5:
					a["edge"] = ahead[_rng.randi() % ahead.size()]
				else:
					a["dir"] = -dir
					s.flip_h = not s.flip_h
				_show(s, sp, str((sp["run"] as Array)[0]))
	return false


## Hides the part of it inside the bush: coming out, what is still behind the bush's side; going in,
## what is already past it. The bush is on the side it came from.
func _set_side(s: Sprite2D, a: Dictionary, coming: bool) -> void:
	if s.texture == null:
		return
	var draw_u := (float(a["edge"]) - s.position.x) / s.scale.x
	draw_u = (draw_u - s.offset.x) / float(s.texture.get_width())   # the edge, 0..1 across the picture as drawn
	var tex_u := 1.0 - draw_u if s.flip_h else draw_u              # ... in the picture's own x
	# The bush lies behind it when coming out (its tail side), ahead of it going in (its head side):
	# either way the hidden part is towards the picture's tail when coming, head when going.
	var mat := s.material as ShaderMaterial
	mat.set_shader_parameter("cut", tex_u)
	mat.set_shader_parameter("keep_head", coming)


# --- Flocks -----------------------------------------------------------------------------------

func _flock_come(name: String) -> void:
	var sp: Dictionary = SPECIES[name]
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var lead := Vector2(-180.0 if dir > 0.0 else 1460.0, _rng.randf_range(_sky.position.y, _sky.end.y))
	var speed := _rng.randf_range(float(sp["speed"][0]), float(sp["speed"][1]))
	for i in _rng.randi_range(int(sp["n"][0]), int(sp["n"][1])):
		var size := _rng.randf_range(float(sp["size"][0]), float(sp["size"][1]))
		var s := _sprite(sp, str(sp["glide"]), size)
		s.flip_h = dir < 0.0
		s.modulate = Color(1, 1, 1).lerp(_haze, float(sp.get("haze", 0.35)))
		s.position = lead + Vector2(-dir * i * _rng.randf_range(size * 0.9, size * 1.6), _rng.randf_range(-24.0, 24.0))
		_actors.append({"sp": name, "type": "flock", "s": s, "v": Vector2(dir * speed * _rng.randf_range(0.92, 1.08), 0.0), "ph": _rng.randf() * TAU})


## A heavy blow in the fight: birds sitting out of sight on the ruins take off all at once, climbing
## out from behind them, and fly away. Not again for a few seconds.
func startle() -> void:
	if _t < _calm:
		return
	for b: Array in _burrows:   # the mice bolt from the stones, no sniffing
		for i in _rng.randi_range(1, 2):
			_burrow_come(b, false)
	if _flocks.is_empty():
		if not _burrows.is_empty():
			_calm = _t + 7.0
		return
	_calm = _t + 7.0
	var name := str(_flocks[0][0])
	var sp: Dictionary = SPECIES[name]
	var many: Array = sp.get("startle", [4, 7])   # how many take off (eagles don't: they sit alone, far)
	if int(many[1]) <= 0:
		return
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var x0 := _rng.randf_range(250.0, 1030.0)
	for i in _rng.randi_range(int(many[0]), int(many[1])):
		var size := _rng.randf_range(float(sp["size"][0]), float(sp["size"][1]))
		var s := _sprite(sp, str(sp["flap"][0]), size)
		s.flip_h = dir < 0.0
		s.modulate = Color(Color(1, 1, 1).lerp(_haze, 0.35), 0.0)
		s.position = Vector2(x0 + _rng.randf_range(-140.0, 140.0), _ground_y - _rng.randf_range(50.0, 190.0))
		var speed := _rng.randf_range(float(sp["speed"][0]), float(sp["speed"][1]))
		_actors.append({"sp": name, "type": "flock", "s": s, "ph": _rng.randf() * TAU, "fade": 0.0,
			"v": Vector2(dir * speed * _rng.randf_range(0.5, 0.9), -_rng.randf_range(110.0, 170.0))})


func _step_flock(a: Dictionary, delta: float) -> bool:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	var ph: float = a["ph"]
	var flap: Array = sp["flap"]
	var flapping := true
	var dy := 0.0
	match str(sp["style"]):
		"burst":   # a few beats climbing, then wings shut and a short dip (sparrows)
			flapping = fmod(_t * 1.3 + ph, 1.0) < 0.6
			dy = -14.0 if flapping else 22.0
		"erratic":   # bats: jinking up and down
			dy = sin(_t * 7.0 + ph) * 70.0 + sin(_t * 13.0 + ph * 2.0) * 40.0
		"soar":   # the eagle: long glides on a wide slow wave, a few beats now and then
			# two whole beats, starting and ending on the frame nearest the glide, so it never cuts mid-beat
			var u := fmod(_t * 0.15 + ph, 1.0) / 0.15
			flapping = u < 2.0 * float(flap.size()) / float(sp["beat"])
			if flapping:
				_show(s, sp, str(flap[int(u * float(sp["beat"])) % flap.size()]))
			dy = sin(_t * 0.6 + ph) * 12.0
		_:
			dy = sin(_t * 2.0 + ph) * 8.0
	if a.has("fade"):   # startled: coming into sight, climbing, levelling out
		a["fade"] = minf(float(a["fade"]) + delta * 6.0, 1.0)
		s.modulate.a = float(a["fade"])
		var v: Vector2 = a["v"]
		a["v"] = Vector2(v.x * (1.0 + 0.4 * delta), move_toward(v.y, -12.0, 55.0 * delta))
		flapping = true
	s.position += (a["v"] as Vector2) * delta + Vector2(0, dy * delta)
	if str(sp["style"]) != "soar" or not flapping:
		var pose: String = str(flap[int(_t * float(sp["beat"]) + ph * 3.0) % flap.size()]) if flapping else str(sp["glide"])
		_show(s, sp, pose)
	return s.position.x < -320.0 or s.position.x > 1600.0 or s.position.y < -150.0


# --- Butterflies and dragonflies ----------------------------------------------------------------

func _step_flutter(a: Dictionary, delta: float) -> void:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	var dart := str(sp["style"]) == "dart"
	if s.position.distance_to(a["to"]) < 6.0:   # a new spot to go to, near its home
		if dart:
			a["rest"] = _rng.randf_range(0.6, 2.2)   # a dragonfly hovers, then darts
		a["to"] = (a["home"] as Vector2) + Vector2(_rng.randf_range(-110, 110), _rng.randf_range(-45, 25))
	var to := ((a["to"] as Vector2) - s.position).normalized()
	if dart and float(a["rest"]) > 0.0:
		a["rest"] = float(a["rest"]) - delta
		s.position += Vector2(0, sin(_t * 9.0 + float(a["ph"])) * 6.0) * delta
	elif dart:
		s.position = s.position.move_toward(a["to"], 260.0 * delta)
	else:
		s.position += (to * 28.0 + Vector2(0, sin(_t * 5.0 + float(a["ph"])) * 24.0)) * delta
	if absf(to.x) > 0.2:
		s.flip_h = to.x < 0.0
	var frames: Array = sp["frames"]
	_show(s, sp, str(frames[int(_t * float(sp["beat"]) + float(a["ph"]) * 4.0) % frames.size()]))


# --- Frogs ------------------------------------------------------------------------------------

func _step_hopper(a: Dictionary) -> void:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	if float(a["jump"]) >= 0.0:   # in the air: a little arc
		var k := (_t - float(a["jump"])) / 0.45
		if k >= 1.0:
			a["jump"] = -1.0
			s.position = Vector2(float(a["from"]) + float(a["dx"]), _ground_y)
			_show(s, sp, str(sp["land"]))
			a["until"] = _t + 0.25
			a["landing"] = true
			return
		s.position = Vector2(float(a["from"]) + float(a["dx"]) * k, _ground_y - sin(k * PI) * 28.0)
		return
	if _t < float(a["until"]):
		return
	if a.get("landing", false):
		a["landing"] = false
		_show(s, sp, str(sp["sit"]))
		a["until"] = _t + _rng.randf_range(2.0, 7.0)
		return
	var dir := -1.0 if s.flip_h else 1.0
	if s.position.x < 120.0 or s.position.x > 1160.0 or _rng.randf() < 0.25:
		dir = -dir
		s.flip_h = dir < 0.0
	a["jump"] = _t
	a["from"] = s.position.x
	a["dx"] = dir * _rng.randf_range(40.0, 80.0)
	_show(s, sp, str(sp["jump"]))


# --- Rats -------------------------------------------------------------------------------------

func _runner_come(name: String) -> void:
	var sp: Dictionary = SPECIES[name]
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var s := Sprite2D.new()
	s.flip_h = dir < 0.0
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.centered = false
	s.set_meta("h", float(sp["h"]))
	s.set_meta("feet", true)
	add_child(s)
	_show(s, sp, str(sp["run"][0]))
	s.modulate = Color(1, 1, 1).lerp(_haze, 0.3).darkened(0.1)
	s.position = Vector2(-60.0 if dir > 0.0 else 1340.0, _ground_y + 2.0 + _down)
	_actors.append({"sp": name, "type": "runner", "s": s, "dir": dir, "stops": _rng.randi_range(0, 2), "until": _t + _rng.randf_range(1.5, 4.0), "sniff": false})


func _step_runner(a: Dictionary, delta: float) -> bool:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	if bool(a["sniff"]):
		if _t >= float(a["until"]):
			a["sniff"] = false
			a["until"] = _t + _rng.randf_range(1.5, 4.0)
			if _rng.randf() < 0.3:   # turns back
				a["dir"] = -float(a["dir"])
				s.flip_h = float(a["dir"]) < 0.0
		return false
	s.position.x += float(a["dir"]) * float(sp["speed"]) * delta
	var frames: Array = sp["run"]
	_show(s, sp, str(frames[int(_t * float(sp["fps"])) % frames.size()]))
	if int(a["stops"]) > 0 and _t >= float(a["until"]) and s.position.x > 60.0 and s.position.x < 1220.0:
		a["stops"] = int(a["stops"]) - 1
		a["sniff"] = true
		a["until"] = _t + _rng.randf_range(0.8, 2.0)
		_show(s, sp, str(sp["stop"]))
	return s.position.x < -100.0 or s.position.x > 1380.0


# --- Mice in the stones -------------------------------------------------------------------------

func _burrow_come(b: Array, peek: bool) -> void:
	var sp: Dictionary = SPECIES[b[0]]
	var holes: Array = b[2]
	var x := float(holes[_rng.randi() % holes.size()])
	var dir := -1.0 if x < 640.0 else 1.0   # the nearer edge ...
	if _rng.randf() < 0.25:
		dir = -dir                          # ... mostly
	var s := _sprite(sp, str(sp["stop"]) if peek else str(sp["run"][0]), float(sp["h"]), true)
	s.flip_h = dir < 0.0
	_show(s, sp, str(sp["stop"]) if peek else str(sp["run"][0]))
	s.modulate = Color(Color(1, 1, 1).lerp(_haze, 0.12), 0.0)
	s.position = Vector2(x, _ground_y + 16.0)   # on the floor, at the foot of the stones
	var until := _t + (_rng.randf_range(float(sp["peek"][0]), float(sp["peek"][1])) if peek else 0.0)
	# The first of this layer's own stones on its way (a ruin standing at the back of the floor): it
	# slips in behind it and is gone.
	var edge := INF
	var ex := x + dir * 12.0
	while ex > -120.0 and ex < 1400.0:
		if (_paint.call(ex, _ground_y - 12.0) as Color).a > 0.6:   # at its own height (a pile is wider at its foot)
			edge = ex
			break
		ex += dir * 4.0
	var mat := ShaderMaterial.new()
	mat.shader = _bush_shader()
	s.material = mat
	_actors.append({"sp": b[0], "type": "burrow", "s": s, "dir": dir, "until": until, "fade": 0.0, "edge": edge,
		"stop": -1.0 if _rng.randf() < 0.6 or absf(edge - x) < 160.0 else _rng.randf_range(0.5, 1.2), "sniff": 0.0})


func _step_burrow(a: Dictionary, delta: float) -> bool:
	var sp: Dictionary = SPECIES[a["sp"]]
	var s: Sprite2D = a["s"]
	a["fade"] = minf(float(a["fade"]) + delta * 4.0, 1.0)   # out of the dark crack
	s.modulate.a = float(a["fade"])
	if _t < float(a["until"]):
		return false   # sniffing at the hole, or stopped halfway
	var run := _t - float(a["until"])
	if float(a["stop"]) > 0.0 and run >= float(a["stop"]):   # one stop on the way, sniffing the air
		a["stop"] = -1.0
		a["until"] = _t + _rng.randf_range(0.5, 1.1)
		_show(s, sp, str(sp["stop"]))
		return false
	s.position.x += float(a["dir"]) * float(sp["speed"]) * delta
	var frames: Array = sp["run"]
	_show(s, sp, str(frames[int(_t * float(sp["fps"])) % frames.size()]))
	var edge := float(a["edge"])
	if edge != INF:
		_set_side(s, a, false)   # what has gone behind the stone is hidden
		var w := float(s.texture.get_width()) * s.scale.x if s.texture != null else 40.0
		if (s.position.x - edge) * float(a["dir"]) > w:
			return true          # all of it behind
	return s.position.x < -100.0 or s.position.x > 1380.0


# --- Eyes in the dark ---------------------------------------------------------------------------

func _step_eyes() -> void:
	for i in range(_eyes.size() - 1, -1, -1):
		var e: Dictionary = _eyes[i]
		if _t > float(e["born"]) + float(e["life"]):
			_eyes.remove_at(i)
	if not _beast.is_empty() and _t >= _next_beast:
		_next_beast = _t + _rng.randf_range(22.0, 40.0)
		_eyes.append({"pos": _beast[0], "to": _beast[1], "color": Color(1.0, 0.3, 0.06), "born": _t,
			"life": _rng.randf_range(7.0, 9.0), "blink": _rng.randf_range(2.0, 3.0), "look": _rng.randf() * TAU,
			"size": 5.2, "gap": 30.0})
	if _dark_spots.is_empty() or _t < _next_eyes:
		return
	_next_eyes = _t + _rng.randf_range(1.5, 5.0)
	if _eyes.size() >= EYES_MOST:
		return
	var p: Vector2 = _dark_spots[_rng.randi() % _dark_spots.size()]
	for e: Dictionary in _eyes:
		if (e["pos"] as Vector2).distance_to(p) < 60.0:
			return
	var near := 1.4 if _kind == "mid" else 1.0   # nearer, a little bigger and further apart
	_eyes.append({"pos": p, "color": EYE_COLORS[_rng.randi() % EYE_COLORS.size()], "born": _t,
		"life": _rng.randf_range(3.0, 8.0), "blink": _rng.randf_range(0.8, 2.5), "look": _rng.randf() * TAU,
		"size": _rng.randf_range(2.2, 3.0) * near, "gap": _rng.randf_range(7.0, 10.0) * near})


func _draw() -> void:
	for e: Dictionary in _eyes:
		var age := _t - float(e["born"])
		var life: float = e["life"]
		var open := clampf(minf(age / 0.5, (life - age) / 0.4), 0.0, 1.0)   # they open slowly, shut quickly
		if fmod(age, float(e["blink"]) + 1.2) > float(e["blink"]) + 1.08:   # a blink
			open *= 0.1
		var p: Vector2 = (e["pos"] as Vector2) + Vector2(sin(_t * 0.4 + float(e["look"])) * 3.0, 0)   # glancing about
		if e.has("to"):   # the beast: its head comes slowly down out of the dark, then it stays and looks
			var k := smoothstep(0.08, 0.65, age / life)
			p = (e["pos"] as Vector2).lerp(e["to"], k) + Vector2(sin(_t * 0.3 + float(e["look"])) * 5.0, sin(_t * 0.7) * 1.5)
		var c: Color = e["color"]
		var r: float = e["size"]
		for side: float in [-0.5, 0.5]:
			var q := p + Vector2(side * float(e["gap"]), 0)
			var gh := r * 8.0 * maxf(open, 0.2)
			draw_texture_rect(_glow, Rect2(q - Vector2(r * 4.0, gh * 0.5), Vector2(r * 8.0, gh)), false, Color(c.r, c.g, c.b, 0.35 * open))
			draw_set_transform(q, 0.0, Vector2(1.0, maxf(open * 0.75, 0.05)))
			draw_circle(Vector2.ZERO, r, Color(c.r, c.g, c.b, open))
			draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 0.95, 0.7, open * 0.9))
			draw_set_transform(Vector2.ZERO)


static func _make_glow() -> Texture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	g.gradient = grad
	return g

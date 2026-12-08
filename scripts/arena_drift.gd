extends Node2D
## Small things passing right in front of the camera, over the fighters: a leaf falling, a
## butterfly or a bat darting by, dust lit by the fire. Drawn soft (out of focus, they are that
## near) and in the shade, rare (one every several seconds, two at most at once), quick to cross,
## and they fade when they pass over a fighter or near the top of the screen (the health plates):
## they must never hide a blow nor make the screen look dirty.
##   foresta        leaves (<zone>/erba/foglia_secca.png), now and then a butterfly
##   palude         a dragonfly darting by (palude/fauna/libellula_*), a leaf
##   rovine         leaves, a butterfly, dust in the sun
##   monti          a few big snowflakes, a dry twig
##   osservatorio   leaves, a bat, cold specks of light
##   tane           dust in the firelight, now and then a bat (_tane/fauna/pipistrello_*)

const ResFile = preload("res://scripts/res_file.gd")
const BG := "res://assets/backgrounds/"
const ZONES := {   # what passes, and how often each against the others
	"foresta": {"leaf": 1.0, "butterfly": 0.25},
	"palude": {"dragonfly": 0.6, "leaf": 0.5},
	"rovine": {"leaf": 0.8, "butterfly": 0.3, "dust": 0.4},
	"monti": {"snow": 1.0, "leaf": 0.2},
	"osservatorio": {"leaf": 0.6, "bat": 0.3, "dust": 0.5},
	"tana": {"dust": 1.0, "bat": 1.0},
}
const DUST := {"osservatorio": Color(0.75, 0.85, 1.0)}   # its colour (else the fire's)
const FLYERS := {   # frames, flap (s), height px, speed px/s
	"butterfly": [["foresta/fauna/farfalla_aperta", "foresta/fauna/farfalla_mezza", "foresta/fauna/farfalla_chiusa", "foresta/fauna/farfalla_mezza"], 0.09, Vector2(60, 85), Vector2(380, 520)],
	"bat": [["_tane/fauna/pipistrello_su", "_tane/fauna/pipistrello_chiuso", "_tane/fauna/pipistrello_giu", "_tane/fauna/pipistrello_chiuso"], 0.045, Vector2(90, 130), Vector2(650, 850)],
	"dragonfly": [["palude/fauna/libellula_su", "palude/fauna/libellula_giu"], 0.035, Vector2(55, 75), Vector2(520, 720)],
}
const EVERY := Vector2(3.5, 8.0)       # seconds between two
const MOST := 3                        # at once
const SOFT := 4.0                      # drawn this many times the size of its shrunk picture: the blur
const SHADE := Color(0.62, 0.57, 0.53) # nearer than the light falls
const SEEN := 0.2                      # its opacity over a fighter
const HUD_Y := 130.0                   # above this it fades (the plates at the top)
const FIGHTER := Vector2(150, 300)     # a fighter's box above its feet (field pixels)

var knights: Node2D = null             # game.gd: the fighters, to fade over them
var _kinds: Dictionary = {}
var _tex: Dictionary = {}              # name -> Array[Texture2D]
var _items: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _next := 3.0
var _wind := 1.0
var _dot: Texture2D = null
var _dust := Color(1.0, 0.85, 0.6)


## Picks what passes in a place. Returns false where nothing does.
func setup(location: String) -> bool:
	var base := location.get_slice("/", 0)
	var zone := "tana" if base.begins_with("tana_") else base
	if not ZONES.has(zone):
		return false
	_rng.seed = hash(location) + 41
	_wind = 1.0 if _rng.randf() < 0.5 else -1.0
	for kind: String in ZONES[zone]:
		var paths: Array[String] = []
		if kind == "leaf":
			paths = [BG + ("_tane" if zone == "tana" else base) + "/erba/foglia_secca.png"]
		elif FLYERS.has(kind):
			for f: String in FLYERS[kind][0]:
				paths.append(BG + f + ".png")
		var texs: Array[Texture2D] = []
		for p in paths:
			var t := _soft(p)
			if t != null:
				texs.append(t)
		if kind == "dust" or kind == "snow" or not texs.is_empty():
			_kinds[kind] = float(ZONES[zone][kind])
			_tex[kind] = texs
	if _kinds.has("dust") or _kinds.has("snow"):
		_dot = _make_dot()
	_dust = DUST.get(zone, _dust)
	_next = _rng.randf_range(2.0, EVERY.y)
	return not _kinds.is_empty()


func _process(delta: float) -> void:
	if _kinds.is_empty():
		return
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(EVERY.x, EVERY.y)
		if _items.size() < MOST:
			_spawn(_pick())
	var boxes := _fighters()
	for i in range(_items.size() - 1, -1, -1):
		var it: Dictionary = _items[i]
		var s: Sprite2D = it["s"]
		it["t"] = float(it["t"]) + delta
		var done := _move(it, delta)
		# Fade over a fighter and near the plates at the top; in at its start, out at its end.
		var r := Rect2(s.position - Vector2(30, 30), Vector2(60, 60))
		var over := boxes.any(func(b: Rect2) -> bool: return b.intersects(r))
		var want := (SEEN if over else 1.0) * smoothstep(HUD_Y - 60.0, HUD_Y + 40.0, s.position.y) * float(it.get("a", 1.0))
		s.modulate.a = move_toward(s.modulate.a, want, delta * 4.0)
		if done:
			s.queue_free()
			_items.remove_at(i)


func _pick() -> String:
	var sum := 0.0
	for k: String in _kinds:
		sum += float(_kinds[k])
	var r := _rng.randf() * sum
	for k: String in _kinds:
		r -= float(_kinds[k])
		if r <= 0.0:
			return k
	return _kinds.keys()[0]


func _spawn(kind: String) -> void:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate = Color(SHADE.r, SHADE.g, SHADE.b, 0.0)
	var it := {"s": s, "kind": kind, "t": 0.0}
	var from_left := _wind > 0.0 if _rng.randf() < 0.8 else _wind < 0.0
	var dir := 1.0 if from_left else -1.0
	match kind:
		"leaf":   # falls across in a slant, swaying and turning over
			s.texture = _tex[kind][0]
			var h := _rng.randf_range(42.0, 70.0)
			it["k"] = h / s.texture.get_height()
			s.position = Vector2(_rng.randf_range(-100.0, 1100.0) if _wind > 0.0 else _rng.randf_range(180.0, 1380.0), -60.0)
			it["v"] = Vector2(_wind * _rng.randf_range(120.0, 220.0), _rng.randf_range(260.0, 360.0))
			it["sway"] = _rng.randf() * TAU
			it["spin"] = _rng.randf_range(1.5, 4.0) * _wind
			s.rotation = _rng.randf() * TAU
		"butterfly", "bat", "dragonfly":   # darts across, flapping, on a gentle arc
			var spec: Array = FLYERS[kind]
			s.texture = _tex[kind][0]
			var size: Vector2 = spec[2]
			var speed: Vector2 = spec[3]
			it["k"] = _rng.randf_range(size.x, size.y) / s.texture.get_height()
			it["dir"] = dir
			it["y0"] = _rng.randf_range(HUD_Y + 60.0, 480.0)
			it["arc"] = _rng.randf_range(-90.0, 90.0)
			it["speed"] = _rng.randf_range(speed.x, speed.y)
			it["flap"] = float(spec[1])
			s.position = Vector2(-90.0 if dir > 0.0 else 1370.0, float(it["y0"]))
			if kind == "bat":
				s.modulate = Color(0.72, 0.64, 0.6, 0.0)   # in the shade near the lens, but its painting still shows
		"snow":   # a few big flakes drifting down past the lens
			_flurry(s, it)
		"dust":   # a few specks floating up through the light, then gone
			s.texture = _dot
			var near := _rng.randf()
			it["k"] = lerpf(8.0, 22.0, near) / _dot.get_height()
			s.position = Vector2(_rng.randf_range(80.0, 1200.0), _rng.randf_range(300.0, 640.0))
			it["v"] = Vector2(_wind * _rng.randf_range(15.0, 45.0), -_rng.randf_range(20.0, 50.0))
			it["life"] = _rng.randf_range(2.5, 4.5)
			it["a"] = 0.7
			s.modulate = Color(_dust.r, _dust.g, _dust.b, 0.0)
			# more specks with it, scattered round it
			for i in 2 + _rng.randi() % 3:
				if _items.size() >= MOST + 3:
					break
				var s2 := Sprite2D.new()
				s2.texture = _dot
				s2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				s2.modulate = s.modulate
				s2.position = s.position + Vector2(_rng.randf_range(-120.0, 120.0), _rng.randf_range(-80.0, 80.0))
				var k2 := lerpf(6.0, 18.0, _rng.randf()) / _dot.get_height()
				s2.scale = Vector2(k2, k2)
				add_child(s2)
				_items.append({"s": s2, "kind": "dust", "t": 0.0, "k": k2, "life": _rng.randf_range(2.0, 4.5), "a": 0.6,
					"v": Vector2(_wind * _rng.randf_range(15.0, 45.0), -_rng.randf_range(20.0, 50.0))})
	var k: float = it["k"]
	s.scale = Vector2(k * (-1.0 if FLYERS.has(kind) and dir < 0.0 else 1.0), k)
	add_child(s)
	_items.append(it)


## Moves one along; true once it is gone.
func _move(it: Dictionary, delta: float) -> bool:
	var s: Sprite2D = it["s"]
	var t: float = it["t"]
	match str(it["kind"]):
		"leaf":
			var v: Vector2 = it["v"]
			s.position += v * delta + Vector2(cos(t * 3.0 + float(it["sway"])) * 90.0 * delta, 0.0)
			s.rotation += float(it["spin"]) * delta
			s.scale.x = float(it["k"]) * cos(t * 2.3 + float(it["sway"]))   # turning over
			return s.position.y > 800.0 or s.position.x < -150.0 or s.position.x > 1430.0
		"butterfly", "bat", "dragonfly":
			var dir: float = it["dir"]
			s.position.x += dir * float(it["speed"]) * delta
			var u := clampf((s.position.x + 90.0) / 1460.0, 0.0, 1.0)
			if dir < 0.0:
				u = 1.0 - u
			s.position.y = float(it["y0"]) + sin(u * PI) * float(it["arc"]) + sin(t * 9.0) * 8.0
			var frames: Array = _tex[it["kind"]]
			s.texture = frames[int(t / float(it["flap"])) % frames.size()]
			return s.position.x < -150.0 or s.position.x > 1430.0
		"snow":
			var v: Vector2 = it["v"]
			s.position += v * delta + Vector2(sin(t * 1.3 + float(it["sway"])) * 30.0 * delta, 0.0)
			return s.position.y > 780.0 or s.position.x < -80.0 or s.position.x > 1360.0
		"dust":
			var v: Vector2 = it["v"]
			s.position += v * delta + Vector2(sin(t * 1.7) * 10.0 * delta, 0.0)
			var life: float = it["life"]
			it["a"] = 0.65 * sin(clampf(t / life, 0.0, 1.0) * PI)
			return t >= life
	return true


## A snowflake, and two or three more with it, near the lens: big, white, very soft.
func _flurry(s: Sprite2D, it: Dictionary) -> void:
	s.texture = _dot
	var mk := func(sp: Sprite2D, d: Dictionary) -> void:
		var k := _rng.randf_range(18.0, 40.0) / _dot.get_height()
		d["k"] = k
		d["v"] = Vector2(_wind * _rng.randf_range(60.0, 140.0), _rng.randf_range(110.0, 190.0))
		d["sway"] = _rng.randf() * TAU
		d["a"] = 0.75
		sp.position = Vector2(_rng.randf_range(-60.0, 1340.0), _rng.randf_range(-80.0, -20.0))
		sp.modulate = Color(0.92, 0.95, 1.0, 0.0)
	mk.call(s, it)
	for i in 2 + _rng.randi() % 3:
		var s2 := Sprite2D.new()
		s2.texture = _dot
		s2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var d := {"s": s2, "kind": "snow", "t": 0.0}
		mk.call(s2, d)
		s2.position.y -= _rng.randf_range(0.0, 200.0)
		s2.scale = Vector2(float(d["k"]), float(d["k"]))
		add_child(s2)
		_items.append(d)


func _fighters() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if knights == null:
		return out
	for v: Node in knights.get_children():
		if v is Node2D and (v as Node2D).visible and not v.is_in_group("arena_erba"):
			var tr := (v as Node2D).get_global_transform_with_canvas()
			var size := FIGHTER * tr.get_scale().abs()
			var box := Rect2(tr.origin - Vector2(size.x * 0.5, size.y), size)
			out.append(Rect2(get_global_transform_with_canvas().affine_inverse() * box.position, size))
	return out


## The picture shrunk to a few dozen pixels: drawn large, it is out of focus.
func _soft(path: String) -> Texture2D:
	var img := ResFile.image(path)
	if img == null:
		return null
	img.fix_alpha_edges()
	var h := maxi(6, int(110.0 / SOFT))
	img.resize(maxi(4, int(img.get_width() * float(h) / img.get_height())), h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


## A soft round speck of light.
func _make_dot() -> Texture2D:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

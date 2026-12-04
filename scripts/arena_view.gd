extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
## Arena backdrop.
##
## Painted art: put PNGs in  assets/backgrounds/<location>/  (see docs/art/style-guide.md).
##   full.png                     one complete painting, floor included (no parallax), and/or
##   sky.png far.png mid.png floor.png   layers on the same canvas, back to front, with parallax
##                                (tools/strati_sfondo.py cuts them out of full.png; with both, the
##                                layers are drawn and full.png only gives the light)
##   front.png                    optional foreground drawn OVER the knights
## All files of a location share one canvas size (recommended 3072x1440). The walkable floor
## is the bottom third of the canvas. Missing files fall back to a code-drawn placeholder.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const Ink = preload("res://scripts/ink.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const SceneLight = preload("res://scripts/scene_light.gd")
const ArenaFront = preload("res://scripts/arena_front.gd")
const ArenaFauna = preload("res://scripts/arena_fauna.gd")
const ArenaDrift = preload("res://scripts/arena_drift.gd")
const DARK := 0.23      # a painting darker than this (mean light) is a dark place: eyes in the dark
const HORIZON := 0.62   # where the painted floor begins, as a share of the canvas (tools/strati_sfondo.py)

const VIEW := Vector2(1280, 720)
const CAM_DRIFT := 80.0            # how far the camera follows the fight sideways
const SHAKE_MARGIN := 30.0
const LAYERS := [["sky", 0.1], ["far", 0.3], ["mid", 0.6], ["floor", 1.0]]
const FRONT_LAYER := ["front", 1.25]

var location: String = "foresta"
var has_art: bool = false
var light: Dictionary = SceneLight.NEUTRAL   # read from the painting, for the fighters
var _ink: Ink
var front_props: ArenaFront = null   # the blurred pieces over the fighters (game.gd tells it who they are)
var front_drift: ArenaDrift = null  # small things passing right in front of the camera (game.gd: who the fighters are)
var ground_paint: Callable          # (x, y) on the stage -> the painted floor's colour there (arena_ground.gd)


## Builds the layers for a location. Returns a node for the foreground layer,
## which the caller adds above the knights.
func setup(p_location: String) -> Node2D:
	location = p_location
	_ink = Ink.new(self, 7)
	_ink.boil = false
	var dir := "res://assets/backgrounds/%s/" % location
	# Read once: its light and its fires come from the whole painting (read ahead, if prefetch was
	# told where the fight would be). With its parallax layers beside it (tools/strati_sfondo.py)
	# those are drawn instead, each sliding at its own speed as the camera drifts.
	var img := _take(dir + "full.png")
	if img != null:
		light = SceneLight.analyse(dir + "full.png", Vector2(0.5, 0.78), img)
	var lit: Sprite2D = null   # the layer that carries the painting's fires
	if ResFile.exists(dir + "floor.png"):
		var layers := {}   # name -> [Parallax2D, Image]
		for entry: Array in LAYERS:
			var limg := _take(dir + str(entry[0]) + ".png")
			if limg != null:
				add_child(_make_layer(ImageTexture.create_from_image(limg), float(entry[1])))
				lit = (get_child(get_child_count() - 1) as Node).get_child(0) as Sprite2D
				layers[entry[0]] = [get_child(get_child_count() - 1), limg]
		_add_fauna(layers, lit, location.begins_with("tana_") or (img != null and _mean_light(img) < DARK))
	elif img != null:
		add_child(_make_layer(ImageTexture.create_from_image(img), 1.0))
		lit = (get_child(get_child_count() - 1) as Node).get_child(0) as Sprite2D
	else:
		for entry: Array in LAYERS:
			var tex := _load_texture(dir + str(entry[0]) + ".png")
			if tex != null:
				add_child(_make_layer(tex, float(entry[1])))
				has_art = true
	if lit != null:
		has_art = true
		if img != null:
			SceneLight.add_lights(lit, dir + "full.png", lit.texture.get_size(), light, img)
			var size := lit.texture.get_size()
			var k := lit.scale.x
			var top_left := lit.position - size * k * 0.5
			ground_paint = func(x: float, y: float) -> Color:
				var q := (Vector2(x, y) - top_left) / k
				return img.get_pixel(clampi(int(q.x), 0, int(size.x) - 1), clampi(int(q.y), 0, int(size.y) - 1))
			light = light.duplicate()   # (analyse may hand out a shared one)
			light["floor"] = _floor_colour(img)
	var front := Node2D.new()
	front.name = "Foreground"
	var ftex := _load_texture(dir + str(FRONT_LAYER[0]) + ".png")
	if ftex != null:
		front.add_child(_make_layer(ftex, float(FRONT_LAYER[1])))
	front_props = ArenaFront.new()
	front_props.name = "Props"
	front.add_child(front_props)
	front_props.setup(location)
	front_drift = ArenaDrift.new()
	front_drift.name = "Drift"
	front.add_child(front_drift)
	front_drift.setup(location)
	print("arena '%s': %s" % [location, "painted art" if has_art else "placeholder"])
	queue_redraw()
	return front


## Animals and insects in the painting (arena_fauna.gd), each inside the layer it lives in.
func _add_fauna(layers: Dictionary, any: Sprite2D, dark: bool) -> void:
	if any == null or not layers.has("far") or not layers.has("mid"):
		return
	var size := any.texture.get_size()
	var k := any.scale.x
	var top_left := any.position - size * k * 0.5
	var px := func(x: float, y: float) -> Vector2i:   # stage point -> canvas pixel
		var q := (Vector2(x, y) - top_left) / k
		return Vector2i(clampi(int(q.x), 0, int(size.x) - 1), clampi(int(q.y), 0, int(size.y) - 1))
	var alpha := func(name: String, x: float, y: float) -> float:
		if not layers.has(name):
			return 0.0
		var p: Vector2i = px.call(x, y)
		return (layers[name][1] as Image).get_pixelv(p).a
	var haze := func(x: float, y: float) -> Color:
		var img: Image = layers["far"][1]
		var c := Color(0, 0, 0, 0)
		for dx in range(-40, 41, 20):
			for dy in range(-40, 41, 20):
				c += img.get_pixelv(px.call(x + dx, y + dy))
		return Color(c.r / 25.0, c.g / 25.0, c.b / 25.0)
	var ground := top_left.y + size.y * k * HORIZON - 2.0
	var far_look := func(x: float, y: float) -> float:
		return (1.0 - float(alpha.call("mid", x, y))) * (1.0 - float(alpha.call("floor", x, y)))
	var mid_look := func(x: float, y: float) -> float:
		return 1.0 - float(alpha.call("floor", x, y))
	for kind: String in ["far", "mid", "floor"]:
		if not layers.has(kind):
			continue
		var f := ArenaFauna.new()
		f.name = "Fauna"
		var img: Image = layers[kind][1]
		var paint := func(x: float, y: float) -> Color:
			return img.get_pixelv(px.call(x, y))
		var look: Callable = far_look if kind == "far" else mid_look if kind == "mid" else func(_x: float, _y: float) -> float: return 1.0
		if f.setup(location, kind, ground, look, paint, haze, dark):
			(layers[kind][0] as Node).add_child(f)
		else:
			f.free()


## How bright a painting is overall (0..1): below DARK, eyes shine in its darkest corners.
## The painted floor's colour where the fighters stand (the earth of a finisher film takes it).
static func _floor_colour(img: Image) -> Color:
	var sum := Color(0, 0, 0)
	var n := 0
	for fy in [0.80, 0.84, 0.88, 0.92]:
		for i in 12:
			var x := int(img.get_width() * (0.15 + 0.7 * float(i) / 11.0))
			sum += img.get_pixel(x, int(img.get_height() * fy))
			n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n)


static func _mean_light(img: Image) -> float:
	var small := img.duplicate() as Image
	small.resize(32, 15, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for y in 15:
		for x in 32:
			sum += small.get_pixel(x, y).get_luminance()
	return sum / (32.0 * 15.0)


## Paintings being read ahead on another thread: path -> [task id, [Image]].
static var _ahead := {}


## Starts reading a location's painting in the background (world.gd, while the knights draw their
## swords on the map): a 2560 px PNG takes ~35 ms, a stutter as the fight opened.
static func prefetch(p_location: String) -> void:
	for p: String in _ahead.keys():   # read for a fight that never opened: let go
		if WorkerThreadPool.is_task_completed(int(_ahead[p][0])):
			WorkerThreadPool.wait_for_task_completion(int(_ahead[p][0]))
			_ahead.erase(p)
	var dir := "res://assets/backgrounds/%s/" % p_location
	var names := ["full"]
	if ResFile.exists(dir + "floor.png"):
		for entry: Array in LAYERS:
			names.append(str(entry[0]))
	for n: String in names:
		var path := dir + n + ".png"
		if _ahead.has(path) or not ResFile.exists(path):
			continue
		var out := [null]
		var task := WorkerThreadPool.add_task(func() -> void:
			var img := ResFile.image(path)
			if img != null and img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)   # as the card takes it: no conversion as it is drawn
			out[0] = img, false, "sfondo " + p_location)
		_ahead[path] = [task, out]


## Waits for every painting still being read in the background, and lets them go (main.gd, as the
## game closes: a thread still decoding as the engine shuts down crashed it on quit).
static func drain() -> void:
	for p: String in _ahead.keys():
		WorkerThreadPool.wait_for_task_completion(int(_ahead[p][0]))
	_ahead.clear()


## The painting at `path`: the one read ahead (waited for if not done yet), or read now.
static func _take(path: String) -> Image:
	if _ahead.has(path):
		var job: Array = _ahead[path]
		_ahead.erase(path)
		WorkerThreadPool.wait_for_task_completion(int(job[0]))
		var img: Image = job[1][0]
		if img != null:
			return img
	return ResFile.image(path) if ResFile.exists(path) else null


## Read as a file (scripts/res_file.gd): with the pictures kept as they are (tools/esporta_demo.sh)
## load() returns nothing, and the arena fell back to the placeholder.
static func _load_texture(path: String) -> Texture2D:
	if not ResFile.exists(path):
		return null
	var img := ResFile.image(path)
	return ImageTexture.create_from_image(img) if img != null else null


static func _make_layer(tex: Texture2D, scroll: float) -> Parallax2D:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1.0)
	var s := Sprite2D.new()
	s.texture = tex
	var size := tex.get_size()
	var need := Vector2(VIEW.x + 2.0 * CAM_DRIFT * maxf(scroll, 1.0) + SHAKE_MARGIN, VIEW.y + SHAKE_MARGIN)
	var k := need.y / size.y
	if size.x * k < need.x:
		push_warning("background %s is too narrow (%dx%d): use about 32:15, e.g. 3072x1440. The floor will not line up."
			% [tex.resource_path, size.x, size.y])
		k = need.x / size.x
	s.scale = Vector2(k, k)
	# Bottom-anchored: the painted floor (bottom third) stays under the knights' feet.
	s.position = Vector2(VIEW.x * 0.5, VIEW.y + SHAKE_MARGIN * 0.5 - size.y * k * 0.5)
	p.add_child(s)
	return p


# --- Placeholder (no painted art yet) ------------------------------------------

func _draw() -> void:
	if has_art or _ink == null:
		return
	_ink.begin()
	var top := ArenaSim.FLOOR_TOP_Y
	# Sky as horizontal bands (fake gradient, warm at the horizon).
	var sky := [Color("e9d3a8"), Color("ecd9b2"), Color("efdfbd"), Color("f2e5c8"), Color("f3e1bc")]
	for i in sky.size():
		draw_rect(Rect2(-120, -80 + i * 120, 1520, 121), sky[i])
	_ink.ellipse(Vector2(1040, 150), 42, 42, Color("f8f0da"), 2.4, 28)

	var far := PackedVector2Array([Vector2(-120, top - 150)])
	for i in 9:
		far.append(Vector2(-120 + i * 180.0, top - 170.0 - 40.0 * sin(i * 1.3)))
	far.append_array([Vector2(1400, top - 160), Vector2(1400, top), Vector2(-120, top)])
	_ink.poly(far, Color("c3c9a4"), 1.6)
	_draw_castle(Vector2(900, top - 205))
	var mid := PackedVector2Array([Vector2(-120, top - 70)])
	for i in 8:
		mid.append(Vector2(-120 + i * 200.0, top - 80.0 - 30.0 * sin(i * 2.1 + 1.0)))
	mid.append_array([Vector2(1400, top - 60), Vector2(1400, top), Vector2(-120, top)])
	_ink.poly(mid, Color("a9bf8e"), 2.0)

	# Floor in perspective, so depth reads: rows get wider toward the viewer.
	_ink.poly(PackedVector2Array([Vector2(-120, top), Vector2(1400, top), Vector2(1400, 800),
		Vector2(-120, 800)]), Color("8fa874"), 2.4)
	var vanish := Vector2(640, top - 260)
	for i in range(-8, 9):
		var bottom := Vector2(640 + i * 190.0, 760)
		var t := (top - vanish.y) / (bottom.y - vanish.y)
		draw_line(vanish.lerp(bottom, t), bottom, Color("7d9763"), 1.5, true)
	var row_y := top
	var gap := 12.0
	while row_y < 760:
		draw_line(Vector2(-120, row_y), Vector2(1400, row_y), Color("7d9763"), 1.5, true)
		row_y += gap
		gap *= 1.35
	_draw_post(ArenaSim.ARENA_MIN - 50, KnightView.PALETTE[0])
	_draw_post(ArenaSim.ARENA_MAX + 50, KnightView.PALETTE[1])


func _draw_castle(base: Vector2) -> void:
	var stone := Color("a6b28e")
	_ink.poly(PackedVector2Array([base, base + Vector2(140, 0), base + Vector2(140, -40),
		base + Vector2(0, -40)]), stone, 2.0)
	for tx: float in [-10.0, 120.0]:
		_ink.poly(PackedVector2Array([base + Vector2(tx, 0), base + Vector2(tx + 30, 0),
			base + Vector2(tx + 30, -75), base + Vector2(tx, -75)]), stone, 2.0)
		_ink.poly(PackedVector2Array([base + Vector2(tx - 4, -75), base + Vector2(tx + 34, -75),
			base + Vector2(tx + 15, -100)]), Color("8e3b3e"), 2.0)


func _draw_post(x: float, banner: Color) -> void:
	var g := ArenaSim.FLOOR_TOP_Y + 6.0
	_ink.poly(PackedVector2Array([Vector2(x - 6, g), Vector2(x + 6, g), Vector2(x + 5, g - 190),
		Vector2(x, g - 200), Vector2(x - 5, g - 190)]), Color("8a5a2b"))
	_ink.poly(PackedVector2Array([Vector2(x + 5, g - 185), Vector2(x + 50, g - 180), Vector2(x + 41, g - 160),
		Vector2(x + 52, g - 140), Vector2(x + 5, g - 144)]), banner)

extends Node2D
## Client-only juice: blood drops, fountains, pools, sparks, floating text.
## Purely visual; never touches the simulation.
## Ground stains and pools are drawn on `floor_layer` (a node under the knights);
## flying particles are drawn on this node (above the knights).

const ArenaSim = preload("res://scripts/arena_sim.gd")

const GRAVITY := 1300.0
const MAX_STAINS := 6000   # a whole lair's fight stays on the ground; past it the oldest go
const STAIN_SIDES := 10
const BLOOD := Color("7a1414")
const DROP_SIDES := 8
const POOL_SIDES := 20
const DROP_RIM: Array[Vector2] = [Vector2(1, 0), Vector2(0.7071, 0.7071), Vector2(0, 1),
		Vector2(-0.7071, 0.7071), Vector2(-1, 0), Vector2(-0.7071, -0.7071), Vector2(0, -1),
		Vector2(0.7071, -0.7071)]

var floor_layer: Node2D = null:
	set(v):
		floor_layer = v
		if v != null:
			v.draw.connect(_draw_floor)

var _parts: Array = []      # Dictionary per particle
var _stains: Array = []     # Dictionary per ground stain
# The stains as triangles, grown as drops land (rebuilding them all every frame a drop lands
# cost more the longer a fight went on).
var _stain_pts := PackedVector2Array()
var _stain_cols := PackedColorArray()
var _stain_idx := PackedInt32Array()
var _pools: Array = []      # growing pools: {"p", "r", "max", "speed"}
var _fountains: Array = []  # active spurts: {"p", "dir", "ground", "t", "dur"}


## ground_y is the floor height under the victim, so drops land at the right depth.
## c and size: what spills and how big (a monster's dust, slime, resin or stone: Monsters.gore).
func blood(pos: Vector2, dir: int, amount: int, ground_y: float, c := BLOOD, size := 1.0) -> void:
	for i in amount:
		_parts.append({"k": "drop", "p": pos + Vector2(randf_range(-8, 8), randf_range(-10, 10)),
			"v": Vector2(dir * randf_range(60, 420), randf_range(-460, -100)),
			"g": ground_y + randf_range(-10, 12),
			"r": randf_range(2.5, 5.5) * size, "life": 2.0, "max": 2.0, "c": c})


## A few slow drops falling straight down (a wounded knight bleeding while kneeling).
func drip(pos: Vector2, ground_y: float) -> void:
	_parts.append({"k": "drop", "p": pos + Vector2(randf_range(-6, 6), 0),
		"v": Vector2(randf_range(-20, 20), randf_range(-40, 20)), "g": ground_y + randf_range(-4, 8),
		"r": randf_range(2.0, 3.5), "life": 2.0, "max": 2.0, "c": BLOOD})


## Pulsing arterial spurts from `pos` for `duration` seconds (neck after a beheading).
func fountain(pos: Vector2, dir: int, duration: float, ground_y: float) -> void:
	_fountains.append({"p": pos, "dir": dir, "ground": ground_y, "t": 0.0, "dur": duration})


## A pool that spreads on the ground up to `radius`.
func pool(pos: Vector2, radius: float) -> void:
	_pools.append({"p": pos, "r": 2.0, "max": radius, "speed": radius * 0.5})


func sparks(pos: Vector2, amount: int, color: Color) -> void:
	for i in amount:
		var life := randf_range(0.18, 0.38)
		_parts.append({"k": "spark", "p": pos, "v": Vector2.from_angle(randf() * TAU) * randf_range(220, 560),
			"life": life, "max": life, "c": color})


func float_text(pos: Vector2, text: String, color: Color) -> void:
	_parts.append({"k": "text", "p": pos, "v": Vector2(0, -70), "life": 0.9, "max": 0.9, "c": color, "t": tr(text)})


func clear_stains() -> void:
	_stains.clear()
	_pools.clear()
	_rebuild_stains()
	if floor_layer != null:
		floor_layer.queue_redraw()


func _process(delta: float) -> void:
	# Fountains: strong pulses that weaken over time.
	var keep_f: Array = []
	for f: Dictionary in _fountains:
		f["t"] = float(f["t"]) + delta
		var t: float = f["t"]
		var dur: float = f["dur"]
		var strength := (1.0 - t / dur) * (0.55 + 0.45 * maxf(0.0, sin(t * 14.0)))
		for i in int(6 * strength) + 1:
			var dir: int = f["dir"]
			_parts.append({"k": "drop", "p": f["p"] + Vector2(randf_range(-4, 4), randf_range(-4, 4)),
				"v": Vector2(dir * randf_range(20, 160), -randf_range(250, 650) * strength),
				"g": float(f["ground"]) + randf_range(-10, 14),
				"r": randf_range(2.0, 4.5), "life": 2.0, "max": 2.0, "c": BLOOD})
		if t < dur:
			keep_f.append(f)
	_fountains = keep_f

	var keep: Array = []
	var stained := false
	for p: Dictionary in _parts:
		p["life"] = float(p["life"]) - delta
		var v: Vector2 = p["v"]
		match p["k"]:
			"drop":
				v.y += GRAVITY * delta
				var pos: Vector2 = p["p"] + v * delta
				p["p"] = pos
				var gy: float = p["g"]
				if v.y > 0.0 and pos.y >= gy:
					var r: float = p["r"]
					var st := {"p": Vector2(pos.x, gy), "rx": r * 2.0, "ry": r * 0.7, "c": p["c"]}
					_stains.append(st)
					_add_stain(st)
					stained = true
					continue
			"spark":
				v *= 0.9
				p["p"] = p["p"] + v * delta
			"text":
				p["p"] = p["p"] + v * delta
		p["v"] = v
		if float(p["life"]) > 0.0:
			keep.append(p)
	_parts = keep
	if _stains.size() > MAX_STAINS:
		_stains = _stains.slice(_stains.size() - MAX_STAINS * 4 / 5)
		_rebuild_stains()

	for pl: Dictionary in _pools:
		if float(pl["r"]) < float(pl["max"]):
			pl["r"] = minf(float(pl["max"]), float(pl["r"]) + float(pl["speed"]) * delta)
			stained = true
	if stained and floor_layer != null:
		floor_layer.queue_redraw()
	queue_redraw()


func _draw_floor() -> void:
	_draw_stains(floor_layer)


## Pools, then stains, each in one draw call (one call per ellipse made a big burst of blood
## drop the frame rate). Dark and semi-transparent so
## they sit in the painted ground.
func _draw_stains(item: CanvasItem) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for pl: Dictionary in _pools:
		var r: float = pl["r"]
		_add_ellipse(pts, cols, idx, pl["p"], r * 2.2, r * 0.6, Color(BLOOD.darkened(0.45), 0.8), POOL_SIDES)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), idx, pts, cols)
	if not _stain_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _stain_idx, _stain_pts, _stain_cols)


func _add_stain(st: Dictionary) -> void:
	_add_ellipse(_stain_pts, _stain_cols, _stain_idx, st["p"], st["rx"], st["ry"],
		Color((st["c"] as Color).darkened(0.35), 0.6), STAIN_SIDES)


func _rebuild_stains() -> void:
	_stain_pts = PackedVector2Array()
	_stain_cols = PackedColorArray()
	_stain_idx = PackedInt32Array()
	for st: Dictionary in _stains:
		_add_stain(st)


static func _add_ellipse(pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array,
		at: Vector2, rx: float, ry: float, c: Color, sides: int) -> void:
	var base := pts.size()
	pts.append(at)
	for i in sides:
		var a := TAU * i / sides
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
		idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % sides])
	for i in sides + 1:
		cols.append(c)


func _draw() -> void:
	if floor_layer == null:   # no floor layer: draw stains here (old behaviour)
		_draw_stains(self)
	var font := ThemeDB.fallback_font
	_draw_drops()
	for p: Dictionary in _parts:
		var a := clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
		var c: Color = p["c"]
		match p["k"]:
			"spark":
				var v: Vector2 = p["v"]
				draw_line(p["p"], p["p"] - v * 0.035, Color(c, a), 3.0, true)
			"text":
				draw_string_outline(font, p["p"] - Vector2(100, 0), p["t"], HORIZONTAL_ALIGNMENT_CENTER, 200, 26, 6, Color(0, 0, 0, a * 0.7))
				draw_string(font, p["p"] - Vector2(100, 0), p["t"], HORIZONTAL_ALIGNMENT_CENTER, 200, 26, Color(c, a))


## Every flying drop in one draw call: a streak along its flight and a round head, no two the
## same red. Drawn one by one (a line and a circle each) a finisher's burst of ~800 drops made
## ~1700 draw calls a frame and the game dropped from 120 to ~75 frames a second.
func _draw_drops() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for p: Dictionary in _parts:
		if p["k"] != "drop":
			continue
		var r: float = p["r"]
		var w := r * 0.75
		var at: Vector2 = p["p"]
		var vel: Vector2 = p["v"]
		var shade := (p["c"] as Color).darkened(fposmod(r * 7.3, 1.0) * 0.45)
		var base := pts.size()
		var tail := at - vel * 0.022
		var side := (at - tail).orthogonal().normalized() * w * 0.5
		pts.append_array([at + side, at - side, tail - side, tail + side])
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		base += 4
		pts.append(at)
		for i in DROP_SIDES:
			pts.append(at + DROP_RIM[i] * w)
			idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % DROP_SIDES])
		for i in 5 + DROP_SIDES:
			cols.append(shade)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

extends Node2D
## The Witness's step (FighterSim "passo"): it fades into dark smoke where it stood ("step_warn"),
## a shadow spreads on the floor behind the knight it goes for, following him till it is held
## ("step_lock"), and the Witness comes back out of it in a burst of smoke ("step_appear"). game.gd
## hands it the events (on_event) and each frame (show_frame). This node is the floor shadow, under
## the knights (game.gd places it right over the floor); its child draws the smoke, over everyone.
## The Witness's own fading is its view's (SpriteKnightView._gone).

const FighterSim = preload("res://scripts/fighter_sim.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")

const SHADOW_W := 95.0      # the shadow's half-width on the floor at full size, depth scale 1
const SHADOW_H := 26.0      # ...and its half-height
const FADE := 0.45          # it fades this long once the Witness is back
const SMOKE := Color(0.06, 0.05, 0.08)

var _shadows: Array = []    # {target, by, x, z, dist, body, bounds, t, dur, locked, back (-1 till it is back)}
var _puffs: Array = []      # {p, v, r, life, age}
var _time := 0.0
var _smoke: Node2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_smoke = Node2D.new()
	_smoke.name = "StepSmoke"
	_smoke.z_index = 30
	add_child(_smoke)
	_smoke.draw.connect(_draw_smoke)


func on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"step_warn":
			_shadows.append({"target": int(e.get("target", 0)), "by": int(e.get("attacker", 0)),
				"x": float(e["x"]), "z": float(e["z"]), "dist": float(e.get("dist", 250.0)),
				"body": float(e.get("body", 80.0)), "t": 0.0,
				"bounds": Rect2(float(e.get("lo", ArenaSim.ARENA_MIN)), ArenaSim.Z_MIN,
					float(e.get("hi", ArenaSim.ARENA_MAX)) - float(e.get("lo", ArenaSim.ARENA_MIN)), ArenaSim.Z_MAX - ArenaSim.Z_MIN),
				"dur": maxf(float(e.get("flight", 1.0)), 0.1), "locked": false, "back": -1.0})
			_burst(Vector2(float(e.get("from_x", e["x"])), float(e.get("from_z", e["z"]))), 14, 1.1)
		"step_lock":
			for s: Dictionary in _shadows:
				if int(s["by"]) == int(e.get("attacker", 0)) and float(s["back"]) < 0.0:
					s["locked"] = true
					s["x"] = float(e["x"])
					s["z"] = float(e["z"])
		"step_appear":
			for s: Dictionary in _shadows:
				if int(s["by"]) == int(e.get("attacker", 0)) and float(s["back"]) < 0.0:
					s["back"] = 0.0
					s["x"] = float(e["x"])
					s["z"] = float(e["z"])
			_burst(Vector2(float(e["x"]), float(e["z"])), 22, 1.4)
		"round_start":
			_shadows.clear()
			_puffs.clear()


func show_frame(frame: Dictionary, delta: float) -> void:
	_time += delta
	for s: Dictionary in _shadows:
		s["t"] = float(s["t"]) + delta
		if float(s["back"]) >= 0.0:
			s["back"] = float(s["back"]) + delta
		var k: Dictionary = frame.get(int(s["target"]), {})
		if not bool(s["locked"]) and float(s["back"]) < 0.0 and not k.is_empty():
			var at := ArenaSim.step_spot(float(k["x"]), float(k["z"]), int(k["facing"]), float(s["dist"]),
				float(s["body"]), s["bounds"])
			s["x"] = at.x
			s["z"] = at.y
		# Wisps rise off the shadow while it waits for him.
		if float(s["back"]) < 0.0 and _rng.randf() < delta * 22.0:
			var ds := ArenaSim.depth_scale(float(s["z"]))
			var grow := clampf(float(s["t"]) / float(s["dur"]), 0.0, 1.0)
			var at := Vector2(float(s["x"]) + _rng.randf_range(-1.0, 1.0) * SHADOW_W * ds * grow * 0.8,
				ArenaSim.floor_y(float(s["z"])))
			_puffs.append({"p": at, "v": Vector2(_rng.randf_range(-8.0, 8.0), -_rng.randf_range(40.0, 90.0)) * ds,
				"r": _rng.randf_range(6.0, 12.0) * ds, "life": _rng.randf_range(0.5, 0.9), "age": 0.0})
		# Gone when the Witness gives up its step (struck down, the round over) or is back and faded.
		if float(s["back"]) < 0.0 and float(s["t"]) > float(s["dur"]) + 0.6:
			s["back"] = FADE
	_shadows = _shadows.filter(func(s: Dictionary) -> bool: return float(s["back"]) < FADE)
	for p: Dictionary in _puffs:
		p["age"] = float(p["age"]) + delta
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * delta
		p["v"] = (p["v"] as Vector2) * (1.0 - 1.5 * delta)
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return float(p["age"]) < float(p["life"]))
	queue_redraw()
	_smoke.queue_redraw()


## A cloud of dark smoke round a body standing at (x, z): fading out of sight or back into it.
func _burst(at: Vector2, n: int, power: float) -> void:
	var ds := ArenaSim.depth_scale(at.y)
	var ground := ArenaSim.floor_y(at.y)
	for i in n:
		var up := _rng.randf_range(20.0, 300.0) * ds
		_puffs.append({"p": Vector2(at.x + _rng.randf_range(-60.0, 60.0) * ds, ground - up),
			"v": Vector2(_rng.randf_range(-90.0, 90.0), _rng.randf_range(-110.0, 10.0)) * ds * power,
			"r": _rng.randf_range(14.0, 30.0) * ds, "life": _rng.randf_range(0.5, 1.0), "age": 0.0})


func _draw() -> void:
	for s: Dictionary in _shadows:
		var ds := ArenaSim.depth_scale(float(s["z"]))
		var c := Vector2(float(s["x"]), ArenaSim.floor_y(float(s["z"])))
		var grow := smoothstep(0.0, 1.0, clampf(float(s["t"]) / float(s["dur"]), 0.0, 1.0))
		var fade := 1.0 - clampf(maxf(float(s["back"]), 0.0) / FADE, 0.0, 1.0)
		var w := SHADOW_W * ds * (0.15 + 0.85 * grow)
		var h := SHADOW_H * ds * (0.15 + 0.85 * grow)
		var flick := 0.9 + 0.1 * sin(_time * 13.0)
		# Soft rings out to a dark core: a pool of shadow, its edge stirring.
		for i in 5:
			var k := 1.0 - float(i) / 5.0
			var edge := 1.0 + 0.06 * sin(_time * 7.0 + i * 1.7)
			_ellipse(c, w * k * edge, h * k * edge, Color(SMOKE, 0.2 * fade * flick * (0.4 + 0.6 * grow)))


func _draw_smoke() -> void:
	for p: Dictionary in _puffs:
		var u := float(p["age"]) / float(p["life"])
		var a := sin(u * PI) * 0.55
		var r := float(p["r"]) * (0.7 + 0.8 * u)
		# Soft-edged: wide and faint outside, denser inward.
		for i in 4:
			var k := 1.0 - float(i) * 0.22
			_smoke.draw_circle(p["p"], r * k * 1.3, Color(SMOKE, a * 0.3))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

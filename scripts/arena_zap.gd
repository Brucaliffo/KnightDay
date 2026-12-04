extends Node2D
## The Witness's lightning (FighterSim "fulmine"): its free hand crackles all its windup ("zap_warn"),
## then a stream of forked lightning leaves the hand for the knight's chest ("zap_start", till
## "zap_end"), or strikes the air ahead of it when it misses; on his guard ("zap_guard") it sprays
## sparks off him. game.gd hands it the events (on_event) and, each frame, where the hands and the
## chests are drawn (hands, chests: SpriteKnightView.hand_point, chest_point) and show_frame. Drawn
## over everyone, added as light. Whether it hurts him is the simulation's business (ArenaSim._zap).

const ArenaSim = preload("res://scripts/arena_sim.gd")

const CORE := Color(0.92, 0.96, 1.0)
const GLOW := Color(0.35, 0.55, 1.0)
const RESHAPE := 0.05          # the bolts take a new shape this often
const MISS_LEN := 420.0        # a stream that missed goes this far ahead of the hand (depth scale 1)

## The monsters' free hands on screen (global), by id; without one, reckoned from its place.
var hands := {}
## The knights' chests on screen (global), by id.
var chests := {}

var _charges: Array = []   # {by, t, dur}
var _streams: Array = []   # {by, target (-1: missed), guard, t, fx, fz, dir, bolts}
var _sparks: Array = []    # {p, v, life, age}
var _reshape := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 30
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func on_event(e: Dictionary) -> void:
	var by := int(e.get("attacker", 0))
	match str(e["type"]):
		"zap_warn":
			_charges.append({"by": by, "t": 0.0, "dur": maxf(float(e.get("flight", 0.6)), 0.1)})
		"zap_start":
			_charges = _charges.filter(func(c: Dictionary) -> bool: return int(c["by"]) != by)
			var miss := bool(e.get("miss", false))
			_streams.append({"by": by, "target": -1 if miss else int(e.get("target", 0)), "guard": false,
				"t": 0.0, "fx": float(e["x"]), "fz": float(e["z"]), "dir": int(e.get("dir", 1)), "bolts": []})
		"zap_guard":
			for s: Dictionary in _streams:
				if int(s["by"]) == by:
					s["guard"] = bool(e.get("on", false))
		"zap_end":
			_streams = _streams.filter(func(s: Dictionary) -> bool: return int(s["by"]) != by)
		"round_start":
			_charges.clear()
			_streams.clear()
			_sparks.clear()


## The knights the lightning is on this frame (their views shake).
func shaking() -> Array:
	var out: Array = []
	for s: Dictionary in _streams:
		if int(s["target"]) >= 0 and not bool(s["guard"]):
			out.append(int(s["target"]))
	return out


func show_frame(frame: Dictionary, delta: float) -> void:
	for c: Dictionary in _charges:
		c["t"] = float(c["t"]) + delta
		var h := _hand(int(c["by"]), frame)
		c["at"] = h
		if h != Vector2.INF and _rng.randf() < delta * 30.0:
			_spark(h, 0.7)
	_charges = _charges.filter(func(c: Dictionary) -> bool: return float(c["t"]) < float(c["dur"]) + 0.3)
	_reshape -= delta
	var reshape := _reshape <= 0.0
	if reshape:
		_reshape = RESHAPE
	for s: Dictionary in _streams:
		s["t"] = float(s["t"]) + delta
		var from := _hand(int(s["by"]), frame)
		if from == Vector2.INF:
			s["bolts"] = []
			continue
		var to := _target(s, from, frame)
		if reshape or (s["bolts"] as Array).is_empty():
			s["bolts"] = _bolts(from, to)
		if _rng.randf() < delta * (40.0 if bool(s["guard"]) else 18.0):
			_spark(to, 1.6 if bool(s["guard"]) else 1.0)
	for p: Dictionary in _sparks:
		p["age"] = float(p["age"]) + delta
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * delta
		p["v"] = (p["v"] as Vector2) + Vector2(0.0, 500.0) * delta
	_sparks = _sparks.filter(func(p: Dictionary) -> bool: return float(p["age"]) < float(p["life"]))
	queue_redraw()


## Its hand on this node (local): as drawn, else from its place and size.
func _hand(by: int, frame: Dictionary) -> Vector2:
	if hands.has(by):
		return to_local(hands[by])
	var f: Dictionary = frame.get(by, {})
	if f.is_empty():
		return Vector2.INF
	var ds := ArenaSim.depth_scale(float(f["z"]))
	return Vector2(float(f["x"]) + int(f["facing"]) * 120.0 * ds, ArenaSim.floor_y(float(f["z"])) - 200.0 * ds)


func _target(s: Dictionary, from: Vector2, frame: Dictionary) -> Vector2:
	var id := int(s["target"])
	if id >= 0 and chests.has(id):
		return to_local(chests[id])
	var f: Dictionary = frame.get(id, {})
	if id >= 0 and not f.is_empty():
		var ds := ArenaSim.depth_scale(float(f["z"]))
		return Vector2(float(f["x"]), ArenaSim.floor_y(float(f["z"])) - 185.0 * ds)
	var dsm := ArenaSim.depth_scale(float(s["fz"]))
	return from + Vector2(int(s["dir"]) * MISS_LEN * dsm, 60.0 * dsm)


## A volley of bolts, as from a sorcerer's fingers: BOLTS jagged ones from the hand, each to its own
## spot over him (spread up and down his body), each with a fork or two; the first is the main one.
const BOLTS := 4
const SPREAD := Vector2(26.0, 60.0)   # how far over his body they land round his chest (depth scale 1)
func _bolts(a: Vector2, b: Vector2) -> Array:
	var out: Array = []
	for n in BOLTS:
		var to := b if n == 0 else b + Vector2(_rng.randf_range(-SPREAD.x, SPREAD.x), _rng.randf_range(-SPREAD.y, SPREAD.y))
		var main := _jag(a, to, 12, _rng.randf_range(0.06, 0.13))
		out.append(main)
		for i in _rng.randi_range(1, 2):
			var at := main[_rng.randi_range(2, main.size() - 3)]
			var d := (to - a)
			var fork := at + d.rotated(_rng.randf_range(-0.7, 0.7)) * _rng.randf_range(0.12, 0.28)
			out.append(_jag(at, fork, 5, 0.15))
	return out


func _jag(a: Vector2, b: Vector2, n: int, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var d := b - a
	var side := d.orthogonal().normalized() * d.length() * amp
	for i in n + 1:
		var u := float(i) / float(n)
		var off := 0.0 if i == 0 or i == n else _rng.randf_range(-1.0, 1.0) * sin(u * PI)
		pts.append(a + d * u + side * off)
	return pts


func _spark(at: Vector2, power: float) -> void:
	for i in 3:
		_sparks.append({"p": at + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
			"v": Vector2(_rng.randf_range(-260.0, 260.0), _rng.randf_range(-260.0, 60.0)) * power,
			"life": _rng.randf_range(0.12, 0.3), "age": 0.0})


func _draw() -> void:
	for c: Dictionary in _charges:   # its hand gathers light as it charges, flickering
		var at: Vector2 = c.get("at", Vector2.INF)
		if at == Vector2.INF:
			continue
		var u := clampf(float(c["t"]) / float(c["dur"]), 0.0, 1.0)
		var flick := 0.6 + 0.4 * _rng.randf()
		draw_circle(at, 8.0 + 16.0 * u, Color(GLOW, 0.3 * flick))
		draw_circle(at, 3.0 + 4.0 * u, Color(CORE, 0.7 * flick))
		for i in 3:   # little arcs round the fingers
			var tip := at + Vector2.from_angle(_rng.randf() * TAU) * (12.0 + 22.0 * u)
			draw_polyline(_jag(at, tip, 4, 0.3), Color(CORE, 0.8 * flick), 1.5)
	for s: Dictionary in _streams:
		for b: PackedVector2Array in s["bolts"]:
			var w := 0.75 if b.size() > 8 else 0.4   # a bolt, or one of its forks
			if _rng.randf() < 0.15:
				continue   # flickering: now one, now another, out for a moment
			draw_polyline(b, Color(GLOW, 0.2), 14.0 * w)
			draw_polyline(b, Color(GLOW, 0.55), 6.0 * w)
			draw_polyline(b, CORE, 2.2 * w)
		var bolts: Array = s["bolts"]
		if not bolts.is_empty():
			var main: PackedVector2Array = bolts[0]
			draw_circle(main[0], 14.0, Color(GLOW, 0.35))
			draw_circle(main[0], 6.0, Color(CORE, 0.8))
			draw_circle(main[main.size() - 1], 18.0 if bool(s["guard"]) else 10.0, Color(GLOW, 0.4))
	for p: Dictionary in _sparks:
		var u := float(p["age"]) / float(p["life"])
		var v: Vector2 = p["v"]
		draw_line(p["p"], (p["p"] as Vector2) - v * 0.03, Color(CORE, 1.0 - u), 2.0)

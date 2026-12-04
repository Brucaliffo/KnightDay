extends Node2D
## The stone guardian's gaze (FighterSim "sguardo"): its eyes blaze orange for GAZE_WARN ("gaze_warn",
## game.gd hands it the event with the eyes' height: on_event), then a beam leaves them for each knight
## in front of it and strikes him at the chest, a moment long, fading (game.gd hands it each frame:
## show_frame). Drawn over everyone. Whether the beam turns him to stone is the simulation's business
## (FighterSim.PETRIFIED); his view greys him from the feet up.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")

const BEAM := 0.35                 # the beam lasts this long, fading
const CHEST := 0.62                # it strikes a knight this share of his height up
const KNIGHT_H := 300.0            # a knight's height on screen at depth scale 1
const CORE := Color(1.0, 0.86, 0.55)
const GLOW := Color(1.0, 0.45, 0.08)

var _gazes: Array = []   # {id, by, fx, fz, fh, t, dur, x, z, eye (where its eyes were last seen)}
## The monsters' eyes on screen (global), by id, as their clip draws them this frame
## (SpriteKnightView.eyes_point), set by game.gd: the glow and the beam follow them as it leans in.
## Without them, its eyes are reckoned from its size (fx, fz, fh).
var eyes := {}
## The knights' chests on screen (global), by id, as drawn (SpriteKnightView.chest_point), set by
## game.gd: the beam strikes there. Without them, from his place and a knight's height.
var chests := {}
var _time := 0.0


func _ready() -> void:
	z_index = 30
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD   # light, not paint
	material = mat


func on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"gaze_warn":
			_gazes.append({"id": int(e.get("target", 0)), "by": int(e.get("attacker", 0)), "fx": float(e.get("from_x", e["x"])),
				"fz": float(e.get("from_z", e["z"])), "fh": float(e.get("from_h", 260.0)),
				"x": float(e["x"]), "z": float(e["z"]), "t": 0.0,
				"dur": maxf(float(e.get("flight", FighterSim.GAZE_WARN)), 0.05)})
		"round_start":
			_gazes.clear()


func show_frame(frame: Dictionary, delta: float) -> void:
	_time += delta
	for g: Dictionary in _gazes:
		g["t"] = float(g["t"]) + delta
		if eyes.has(int(g["by"])):
			g["eye"] = to_local(eyes[int(g["by"])])
		if chests.has(int(g["id"])):
			g["chest"] = to_local(chests[int(g["id"])])
		var k: Dictionary = frame.get(int(g["id"]), {})
		if not k.is_empty() and float(g["t"]) < float(g["dur"]):   # it stares at him till the beam goes
			g["x"] = float(k["x"])
			g["z"] = float(k["z"])
	_gazes = _gazes.filter(func(g: Dictionary) -> bool: return float(g["t"]) < float(g["dur"]) + BEAM)
	queue_redraw()


func _draw() -> void:
	for g: Dictionary in _gazes:
		var t := float(g["t"])
		var dur := float(g["dur"])
		var fds := ArenaSim.depth_scale(float(g["fz"]))
		var from: Vector2 = g.get("eye", Vector2(float(g["fx"]), ArenaSim.floor_y(float(g["fz"])) - float(g["fh"]) * fds))
		var ds := ArenaSim.depth_scale(float(g["z"]))
		var to: Vector2 = g.get("chest", Vector2(float(g["x"]), ArenaSim.floor_y(float(g["z"])) - KNIGHT_H * CHEST * ds))
		# The eyes: a glow that grows till the beam goes, flickering.
		var grow := clampf(t / dur, 0.0, 1.0)
		var after := clampf((t - dur) / BEAM, 0.0, 1.0)
		var eye := (0.35 + 0.65 * grow) * (1.0 - after) * (0.85 + 0.15 * sin(_time * 40.0))
		for r: float in [26.0, 16.0, 8.0]:
			draw_circle(from, r * fds * (0.6 + 0.6 * grow), Color(GLOW, 0.22 * eye))
		draw_circle(from, 4.0 * fds, Color(CORE, 0.9 * eye))
		if t < dur:
			continue
		# The beam: it shoots out at once, then fades; a wavering edge, a bright core.
		var fade := 1.0 - after
		var reach := clampf((t - dur) / 0.06, 0.0, 1.0)
		var end := from.lerp(to, reach)
		var w := 22.0 * lerpf(fds, ds, 0.5)
		for i in 3:
			var k := 1.0 - float(i) / 3.0
			draw_line(from, end, Color(GLOW, 0.16 * fade), w * k * (1.0 + 0.15 * sin(_time * 55.0 + i)))
		draw_line(from, end, Color(CORE, 0.85 * fade), w * 0.18)
		if reach >= 1.0:   # where it strikes him: a burst
			for r: float in [34.0, 20.0]:
				draw_circle(to, r * ds * (0.7 + 0.5 * after), Color(GLOW, 0.25 * fade))

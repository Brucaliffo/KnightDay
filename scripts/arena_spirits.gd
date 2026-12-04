extends Node2D
## The fallen knight's spectres (FighterSim "spettri"): they come out of its planted sword and fly to
## each knight in front of it ("haunt_warn", game.gd hands it the event: on_event), then circle the
## body of each HAUNTED knight (game.gd hands it each frame: show_frame), two thirds his size, passing
## in front of him and behind; one who dodged them sees them fly on past and fade; when he is let go
## they fly off upwards and fade. Each circles at its own height (legs, chest, head); long flat bodies
## flying head first, they never show turning edge-on: round his sides they fade out, turn over unseen and
## fade back in going the other way. Their own flight
## (assets/characters/monsters/spettro/volo, art_src/mostri/spettro/volo.mp4), see-through. This node
## draws the ones behind him, under the knights; its child those in front, over them.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const ResFile = preload("res://scripts/res_file.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")

const FRAMES := "res://assets/characters/monsters/spettro/volo/%03d.png"
const COUNT := 3
const LENGTH := 200.0      # a spectre's frame this long on screen, head to tails: 2/3 of a knight's height
const HEIGHTS := [55.0, 140.0, 225.0]   # each circles his body this high above the floor: legs, chest, head
const ORBIT_X := 85.0      # ...this far out to his sides
const ORBIT_Y := 22.0      # ...and this much in front of him and behind (on screen)
const SPIN := 2.6          # radians a second
const RISE := 0.45         # they come up out of the ground this long
const LEAVE := 0.6         # ...and fly off this long once he is free
const ARRIVED := 0.9       # flying to a knight with his own film of them, they vanish this far into the flight
const FPS := 12.0

const GHOST := """
shader_type canvas_item;
// See-through like the spectre (monsters.gd "ghost"): more solid at the top, fading to its hem.
uniform float fade = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, vec3(0.5, 0.52, 0.56), 0.3) * 0.88;   // darker grey, as in the knights' films
	c.a *= mix(0.4, 0.95, smoothstep(0.05, 0.6, UV.x)) * fade;   // solid head, thin tails
	COLOR = c;
}
"""

var _time := 0.0
var _frames: Array[Texture2D] = []
var _haunts := {}    # knight id -> {x, z, t, leave (-1 while held)}
var _flights: Array = []   # out of the sword to a knight: {id, fx, fz, x, z, t, dur}
var _front: Node2D
var _front_list: Array = []
## Knights with their own film of the spectres round them (SpriteKnightView.films_haunt), set by
## game.gd: the spectres fly to them out of the sword, then the film takes over; they are drawn again
## flying off when he is let go.
var filmed: Array = []
var _back_list: Array = []


func _ready() -> void:
	var i := 0
	while ResFile.exists(FRAMES % i):   # read as files, as every sprite (scripts/res_file.gd)
		var img := ResFile.image(FRAMES % i)
		if img == null:
			break
		_frames.append(ImageTexture.create_from_image(img))
		i += 1
	var shader := Shader.new()
	shader.code = GHOST
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat
	_front = Node2D.new()
	_front.name = "SpiritsFront"
	_front.z_index = 30
	_front.material = mat
	add_child(_front)
	_front.draw.connect(func() -> void: _draw_list(_front, _front_list))


func on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"haunt_warn":
			_flights.append({"id": int(e.get("target", 0)), "fx": float(e.get("from_x", e["x"])),
				"fz": float(e.get("from_z", e["z"])), "x": float(e["x"]), "z": float(e["z"]), "t": 0.0,
				"dur": maxf(float(e.get("flight", FighterSim.HAUNT_WARN)), 0.1)})
		"round_start":
			_flights.clear()
			_haunts.clear()


func show_frame(frame: Dictionary, delta: float) -> void:
	_time += delta
	for f: Dictionary in _flights:
		f["t"] = float(f["t"]) + delta
		var k: Dictionary = frame.get(int(f["id"]), {})
		if not k.is_empty():
			f["x"] = float(k["x"])
			f["z"] = float(k["z"])
		# Got to him: they go on circling him (_haunts), already risen; or he dodged: on past.
		if float(f["t"]) >= float(f["dur"]) and not bool(f.get("missed", false)):
			if not k.is_empty() and int(k["state"]) == FighterSim.State.HAUNTED:
				f["done"] = true
				_haunts[int(f["id"])] = {"t": RISE, "leave": -1.0, "x": f["x"], "z": f["z"]}
			elif float(f["t"]) >= float(f["dur"]) + 0.15:
				f["missed"] = true
	_flights = _flights.filter(func(f: Dictionary) -> bool:
		return not f.get("done", false) and float(f["t"]) < float(f["dur"]) + 0.15 + LEAVE)
	for id: int in frame:
		var k: Dictionary = frame[id]
		if not str(k.get("kind", "")).is_empty():
			continue
		var held := int(k["state"]) == FighterSim.State.HAUNTED
		var h: Dictionary = _haunts.get(id, {})
		if held:
			if (h.is_empty() or float(h["leave"]) >= 0.0) and not _flying_to(id):
				h = {"t": 0.0, "leave": -1.0}
				_haunts[id] = h
			h["x"] = float(k["x"])
			h["z"] = float(k["z"])
		elif not h.is_empty() and float(h["leave"]) < 0.0:
			h["leave"] = 0.0
	for id: int in _haunts.keys():
		var h: Dictionary = _haunts[id]
		h["t"] = float(h["t"]) + delta
		if float(h["leave"]) >= 0.0:
			h["leave"] = float(h["leave"]) + delta
			if float(h["leave"]) >= LEAVE or not frame.has(id):
				_haunts.erase(id)
	_place()
	queue_redraw()
	_front.queue_redraw()


func _flying_to(id: int) -> bool:
	for f: Dictionary in _flights:
		if int(f["id"]) == id:
			return true
	return false


## Where each spectre is this frame, and on which side of him.
func _place() -> void:
	_front_list.clear()
	_back_list.clear()
	if _frames.is_empty():
		return
	for f: Dictionary in _flights:
		_place_flight(f)
	for id: int in _haunts:
		var h: Dictionary = _haunts[id]
		if id in filmed and float(h["leave"]) < 0.0:
			continue
		var t := float(h["t"])
		var z := float(h["z"])
		var ds := ArenaSim.depth_scale(z)
		var ground := ArenaSim.floor_y(z)
		var rise := smoothstep(0.0, RISE, t)
		var leave := clampf(float(h["leave"]) / LEAVE, 0.0, 1.0) if float(h["leave"]) >= 0.0 else 0.0
		for i in COUNT:
			var a := t * SPIN + TAU * i / COUNT
			var front := sin(a)
			var out := 1.0 + leave * 1.4
			var at := Vector2(float(h["x"]) + cos(a) * ORBIT_X * ds * out,
				ground - float(HEIGHTS[i]) * ds * rise + front * ORBIT_Y * ds + sin(t * 3.0 + i * 2.1) * 8.0 * ds)
			at.y -= leave * 160.0 * ds
			var size := LENGTH * ds * (0.6 + 0.4 * rise) * (1.0 + 0.1 * front)
			var tex := _frames[int(t * FPS + i * 12) % _frames.size()]
			var going := -sin(a)   # which way it moves across the screen: it faces that way
			var s := {"at": at, "size": size, "sx": _turn(going), "tex": tex,
				"alpha": rise * (1.0 - leave) * smoothstep(0.2, 0.55, absf(going)), "y": at.y}
			if front >= 0.0:
				_front_list.append(s)
			else:
				_back_list.append(s)
	_front_list.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["y"]) < float(q["y"]))
	_back_list.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["y"]) < float(q["y"]))


## Out of the sword to where each will circle him (its place at RISE in its round), in a swirling arc,
## growing; one he dodged flies on past him, up, and fades.
func _place_flight(f: Dictionary) -> void:
	var dur := float(f["dur"])
	var t := float(f["t"])
	var z := float(f["z"])
	var ds := ArenaSim.depth_scale(z)
	var from := Vector2(float(f["fx"]), ArenaSim.floor_y(float(f["fz"])) - 30.0 * ArenaSim.depth_scale(float(f["fz"])))
	for i in COUNT:
		var a := RISE * SPIN + TAU * i / COUNT
		var to := Vector2(float(f["x"]) + cos(a) * ORBIT_X * ds,
			ArenaSim.floor_y(z) - float(HEIGHTS[i]) * ds + sin(a) * ORBIT_Y * ds)
		var lag := 0.12 * i   # one after the other out of the blade
		var u := clampf((t - lag * dur * 0.5) / (dur * (1.0 - lag * 0.5)), 0.0, 1.0)
		var e := u * u   # out of the blade slowly, onto him at full speed: no stop before he is caught
		var at := from.lerp(to, e) + Vector2(0.0, -sin(e * PI) * 90.0 * ds) \
			+ Vector2(sin(e * 9.0 + i * 2.0), cos(e * 7.0 + i)) * 14.0 * ds * sin(e * PI)
		var alpha := clampf(t / 0.12, 0.0, 1.0)
		if bool(f.get("missed", false)):   # on past him, up, fading
			var past := t - dur - 0.15
			var way := signf(to.x - from.x)
			at = to + Vector2(way * past * 500.0 * ds, -past * 260.0 * ds)
			alpha = 1.0 - clampf(past / LEAVE, 0.0, 1.0)
		if u <= 0.0:
			continue
		# A knight with his own film of them: almost on him they vanish, his film takes over as he
		# is caught (on past him if he dodged).
		if int(f["id"]) in filmed and not bool(f.get("missed", false)) and t >= dur * ARRIVED:
			continue
		_front_list.append({"at": at, "size": LENGTH * ds * (0.45 + 0.55 * e), "sx": signf(to.x - from.x),
			"tex": _frames[int(_time * FPS + i * 12) % _frames.size()], "alpha": alpha, "y": at.y})


## Head first the way it goes across the screen (+1 right, -1 left), a little shorter as it nears his
## sides, where it has faded out (_place) and turns over.
static func _turn(going: float) -> float:
	return (1.0 if going >= 0.0 else -1.0) * lerpf(0.8, 1.0, absf(going))


func _draw() -> void:
	_draw_list(self, _back_list)


func _draw_list(on: CanvasItem, list: Array) -> void:
	for s: Dictionary in list:
		var tex: Texture2D = s["tex"]
		var k := float(s["size"]) / tex.get_size().x
		on.draw_set_transform(s["at"], 0.0, Vector2(k * float(s["sx"]), k))
		on.draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, float(s["alpha"])))
	on.draw_set_transform(Vector2.ZERO)

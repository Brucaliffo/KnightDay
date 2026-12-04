extends Node2D
## Animals on the map, only for the eye (each player sees their own, nothing travels over the network).
## - Flocks (FLOCKS): birds on the ground that a knight riding close sends up and away; new ones fly
##   in later and land somewhere else. Crows in the Ruins, herons in the Swamp, and in the Forest
##   little birds hidden in the grass that only show when they burst up.
## - Herds (HERDS): deer in the Forest, goats in the Mountains, grazing; they look up when a knight
##   comes near and run off if he comes closer.
## - The eagle: over the Mountains, circling high up, its shadow sliding over the ground.
## Pictures: assets/map/fauna/ (tools/art_manifest.json, "fauna_mappa" and "fauna_mappa_2"), 256 px,
## every pose of one animal at the same scale. Birds in flight are seen from above heading right, so
## they are turned toward where they fly; the rest face right and are flipped.
## This node is the sky (over the knights); the shadows lie on the ground and the animals on the
## ground are y-sorted with the props (world_view.gd _ysort).

const ResFile = preload("res://scripts/res_file.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const DIR := "res://assets/map/fauna/"

## n: birds in a flock; most: flocks round the camera; ground: poses on the ground (none: hidden in the
## grass); feet: where they stand in those pictures; fly: wing beat poses, beat per second, glide pose;
## scare: a knight this close sends them up; high: how high they fly (drawn this far up, the shadow
## stays down); arrive: new flocks may fly in and land in sight; hop: they hop about on the ground.
const FLOCKS := {
	"corvo": {"zone": "rovine", "n": [3, 6], "most": 3, "ground": ["corvo_posato", "corvo_becca"], "feet": Vector2(130, 195),
		"ground_k": 0.25, "fly": ["corvo_ali_su", "corvo_planata", "corvo_ali_giu", "corvo_planata"], "beat": 14.0,
		"glide": "corvo_planata", "fly_k": 0.32, "speed": 300.0, "high": 110.0, "scare": 240.0, "spread": 60.0,
		"ink": Color(0.62, 0.6, 0.6), "arrive": true, "hop": true},
	"airone": {"zone": "palude", "n": [1, 2], "most": 2, "ground": ["airone_posato"], "feet": Vector2(120, 230),
		"ground_k": 0.36, "fly": ["airone_ali_su", "airone_ali_giu"], "beat": 3.0, "glide": "airone_ali_su",
		"fly_k": 0.46, "speed": 160.0, "high": 120.0, "scare": 320.0, "spread": 110.0,
		"ink": Color(0.6, 0.62, 0.64), "arrive": true, "hop": false},
	"uccellini": {"zone": "foresta", "n": [6, 10], "most": 3, "ground": [], "feet": Vector2.ZERO,
		"ground_k": 0.0, "fly": ["corvo_ali_su", "corvo_ali_giu"], "beat": 20.0, "glide": "corvo_planata",
		"fly_k": 0.12, "speed": 380.0, "high": 80.0, "scare": 210.0, "spread": 70.0,
		"ink": Color(0.55, 0.42, 0.3), "arrive": false, "hop": false},
}
## graze/alert/run: poses (run: a cycle, at run_fps); look: a knight this close makes them look up,
## flee: this close they run; hops: the run is a string of jumps (one pose).
const HERDS := {
	"cervo": {"zone": "foresta", "n": [1, 3], "most": 2, "graze": "cervo_bruca", "alert": "cervo_allerta",
		"run": ["cervo_salto", "cervo_raccolto"], "run_fps": 6.0, "feet": Vector2(128, 232), "k": 0.55,
		"look": 480.0, "flee": 300.0, "speed": 430.0, "ink": Color(0.8, 0.77, 0.74), "hops": false},
	"capra": {"zone": "monti", "n": [1, 3], "most": 2, "graze": "capra", "alert": "capra",
		"run": ["capra"], "run_fps": 3.2, "feet": Vector2(128, 221), "k": 0.42,
		"look": 400.0, "flee": 250.0, "speed": 240.0, "ink": Color(0.7, 0.7, 0.72), "hops": true},
}
const EAGLE_SCALE := 0.62
const EAGLE_HIGH := 330.0
const EAGLE_SPEED := 150.0
const EAGLE_HAZE := Color(0.82, 0.8, 0.8)   # far up: a little paler and softer than what is on the ground
const SHADOW := 0.26
const SUN := Vector2(0.18, 0.1)   # shadow shift per unit of height: the light comes from the top left

var view: Node2D                  # world_view.gd
var _tex: Dictionary = {}         # name -> Texture2D
var _shadows: Node2D              # on the ground, under everything standing
var _flocks: Array = []           # {kind, node: Node2D in _ysort, birds: Array}
var _flying: Array = []           # birds in the air: {kind, pos, vel, z, t, land: Vector2 or null, flock, wait}
var _herd: Array = []             # {kind, node: Node2D in _ysort, state, flip, next, t, vel}
var _eagle: Dictionary = {}       # {c: circle centre, r, a: angle, dir, drift, flap, flap_in}
var _spawn_in := 1.0
## FAUNA_TEST=1 (or a list: corvo,cervo,aquila...): those animals right in the middle, to look at them.
var _test := OS.get_environment("FAUNA_TEST")


func _ready() -> void:
	var names := ["aquila_planata", "aquila_ali_su", "aquila_ali_giu"]
	for d: Dictionary in FLOCKS.values():
		names += d["ground"] + d["fly"] + [d["glide"]]
	for d: Dictionary in HERDS.values():
		names += [d["graze"], d["alert"]] + d["run"]
	for n: String in names:
		if not _tex.has(n):
			if not ResFile.exists(DIR + n + ".png"):
				push_warning("map_fauna: missing %s%s.png" % [DIR, n])
				_tex.clear()
				return
			_tex[n] = ImageTexture.create_from_image(ResFile.image(DIR + n + ".png"))
	z_index = 4                   # over the knights and props, under names and markers (z 5)
	_shadows = Node2D.new()
	_shadows.z_index = -1
	_shadows.draw.connect(_draw_shadows)
	view.add_child(_shadows)


func _process(delta: float) -> void:
	if _tex.is_empty() or view.world == null:
		return
	var vr := _view_rect()
	if _test != "" and Time.get_ticks_msec() > 6000:   # once the camera has settled
		_show_test(vr)
	var far := vr.grow(vr.size.x * 0.6)
	_spawn_in -= delta
	if _spawn_in <= 0.0:
		_spawn_in = randf_range(2.0, 5.0)
		_spawn(vr)
	var knights := _knight_spots()
	_update_flocks(delta, far, knights)
	for b: Dictionary in _flying.duplicate():
		_bird_in_air(b, delta, far)
	for a: Dictionary in _herd.duplicate():
		_herd_animal(a, delta, far, knights)
	_update_eagle(delta, vr)
	queue_redraw()
	_shadows.queue_redraw()
	for f: Dictionary in _flocks:
		(f["node"] as Node2D).queue_redraw()
	for a: Dictionary in _herd:
		(a["node"] as Node2D).queue_redraw()


## What the camera shows, in map units (a little more: the tilted view shows more at the top).
func _view_rect() -> Rect2:
	var cam: Camera2D = view._camera
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size).grow_individual(0, size.y * 0.25, 0, 0)


func _knight_spots() -> Array:
	var out: Array = []
	for s: Node2D in view._knights.values():
		if s.visible:
			out.append(s.position)
	return out


## Free ground in a land as painted, away from buildings, lairs and knights.
func _free_ground(p: Vector2, zone: String, room: float) -> bool:
	if p.x < 80 or p.y < 160 or p.x > WorldSim.MAP_SIZE.x - 80 or p.y > WorldSim.MAP_SIZE.y - 60:
		return false
	if view._visual_zone(p) != zone:
		return false
	if p.distance_to(WorldSim.OBSERVATORY) < WorldSim.OBSERVATORY_RADIUS + 200.0:
		return false
	for c: Vector2 in WorldSim.CASTLES:
		if p.distance_to(c) < WorldSim.CASTLE_RADIUS + 150.0:
			return false
	for t: Dictionary in view.world.towns:
		if p.distance_to(t["pos"]) < WorldSim.TOWN_RADIUS + 120.0:
			return false
	for l: Dictionary in view.world.lairs:
		if p.distance_to(l["pos"]) < WorldSim.LAIR_RADIUS + 120.0:
			return false
	for k: Vector2 in _knight_spots():
		if p.distance_to(k) < room:
			return false
	return true


## Now and then a new flock or herd somewhere round the camera, of the land it is in.
func _spawn(vr: Rect2) -> void:
	var counts := {}
	for f: Dictionary in _flocks:
		counts[f["kind"]] = int(counts.get(f["kind"], 0)) + 1
	for b: Dictionary in _flying:
		if b["land"] != null:
			counts[b["kind"]] = 99   # one flock lands at a time
	for a: Dictionary in _herd:
		counts[a["kind"]] = int(counts.get(a["kind"], 0)) + 1
	var around := vr.grow(vr.size.x * 0.3)
	for kind: String in FLOCKS:
		var d: Dictionary = FLOCKS[kind]
		if int(counts.get(kind, 0)) >= int(d["most"]):
			continue
		for _try in 12:
			var p := around.position + Vector2(randf(), randf()) * around.size
			if _free_ground(p, d["zone"], float(d["scare"]) * 1.6):
				_new_flock(kind, p, vr)
				break
	for kind: String in HERDS:
		var d: Dictionary = HERDS[kind]
		if int(counts.get(kind, 0)) >= int(d["most"]) * 2:   # most herds, of about two each
			continue
		for _try in 12:
			# Out of sight: they were there all along, the knight rides up to them.
			var p := around.position + Vector2(randf(), randf()) * around.size
			if not vr.grow(60).has_point(p) and _free_ground(p, d["zone"], float(d["look"]) * 1.2):
				_new_herd(kind, p)
				break


func _show_test(vr: Rect2) -> void:
	var want := _test.split(",")
	_test = ""
	var all := want.has("1")
	var c := vr.get_center()
	var spots := [Vector2(-320, 40), Vector2(260, 120), Vector2(-60, 200), Vector2(380, -60), Vector2(-420, 230)]
	var i := 0
	for kind: String in FLOCKS.keys() + HERDS.keys():
		if all or want.has(kind):
			var p: Vector2 = c + spots[i % spots.size()]
			i += 1
			if FLOCKS.has(kind):
				var f := _flock_node(kind, p)
				for j in (FLOCKS[kind]["n"] as Array)[1]:
					(f["birds"] as Array).append(_ground_bird(Vector2.from_angle(j * 1.3) * 40.0 * Vector2(1, 0.6)))
			else:
				_new_herd(kind, p)
	if all or want.has("aquila"):
		_eagle = {"c": c + Vector2(150, 250), "r": 260.0, "a": 0.5, "dir": 1.0, "drift": Vector2.ZERO, "flap": 0.0, "flap_in": 3.0}


# --- Flocks ---------------------------------------------------------------------------------

func _flock_node(kind: String, p: Vector2) -> Dictionary:
	var f := {"kind": kind, "node": Node2D.new(), "birds": []}
	var node: Node2D = f["node"]
	node.position = p
	node.draw.connect(_draw_flock.bind(f))
	view._ysort.add_child(node)
	_flocks.append(f)
	return f


func _new_flock(kind: String, p: Vector2, vr: Rect2) -> void:
	var d: Dictionary = FLOCKS[kind]
	var f := _flock_node(kind, p)
	var n := randi_range(int(d["n"][0]), int(d["n"][1]))
	var spread := float(d["spread"])
	var from := p + Vector2.from_angle(randf() * TAU) * vr.size.length() * 0.75
	for i in n:
		var at := Vector2.from_angle(randf() * TAU) * randf_range(10, spread) * Vector2(1.0, 0.6)
		if bool(d["arrive"]) and vr.grow(-80).has_point(p):
			# Fly in from out of sight, a little apart and one after the other.
			var start := from + Vector2(randf_range(-90, 90), randf_range(-90, 90)) + (from - p).normalized() * i * 40.0
			_flying.append({"kind": kind, "pos": start, "vel": (p + at - start).normalized() * float(d["speed"]),
				"z": float(d["high"]), "t": randf(), "land": p + at, "flock": f, "wait": 0.0})
		else:
			(f["birds"] as Array).append(_ground_bird(at))


func _ground_bird(at: Vector2) -> Dictionary:
	return {"at": at, "pose": 0, "next": randf_range(0.3, 2.0), "flip": randf() < 0.5, "hop": 0.0, "hop_from": at, "hop_to": at}


func _update_flocks(delta: float, far: Rect2, knights: Array) -> void:
	for f: Dictionary in _flocks.duplicate():
		var d: Dictionary = FLOCKS[f["kind"]]
		var node: Node2D = f["node"]
		var scared := false
		for k: Vector2 in knights:
			if k.distance_to(node.position) < float(d["scare"]):
				scared = true
				_take_off(f, k)
				break
		if scared:
			continue
		if randf() < delta / 90.0 and not (d["ground"] as Array).is_empty():   # now and then they leave on their own
			_take_off(f, node.position + Vector2.from_angle(randf() * TAU) * 100.0)
		elif not far.has_point(node.position):
			_drop_flock(f)
		else:
			for b: Dictionary in f["birds"]:
				_bird_on_ground(b, d, delta)


## On the ground: stands, pecks, now and then hops a little or turns round.
func _bird_on_ground(b: Dictionary, d: Dictionary, delta: float) -> void:
	if float(b["hop"]) > 0.0:
		b["hop"] = maxf(float(b["hop"]) - delta / 0.28, 0.0)
		b["at"] = (b["hop_to"] as Vector2).lerp(b["hop_from"], float(b["hop"]))
		return
	b["next"] = float(b["next"]) - delta
	if float(b["next"]) > 0.0:
		return
	var r := randf()
	var poses := (d["ground"] as Array).size()
	if r < 0.5 and poses > 1:
		b["pose"] = (int(b["pose"]) + 1) % poses
		b["next"] = randf_range(0.25, 0.9) if int(b["pose"]) > 0 else randf_range(0.6, 2.4)
	elif r < 0.8 and bool(d["hop"]):
		b["pose"] = 0
		var to: Vector2 = (b["at"] as Vector2) + Vector2(randf_range(8, 18) * (-1.0 if bool(b["flip"]) else 1.0), randf_range(-6, 6))
		if to.length() < float(d["spread"]) + 20.0:
			b["hop_from"] = b["at"]
			b["hop_to"] = to
			b["hop"] = 1.0
		b["next"] = randf_range(0.5, 1.6)
	else:
		b["flip"] = not bool(b["flip"])
		b["next"] = randf_range(0.6, 2.0) if bool(d["hop"]) else randf_range(3.0, 8.0)


func _take_off(f: Dictionary, from: Vector2) -> void:
	var d: Dictionary = FLOCKS[f["kind"]]
	var node: Node2D = f["node"]
	for b: Dictionary in f["birds"]:
		var p: Vector2 = node.position + (b["at"] as Vector2)
		var away := (p - from).normalized()
		if away == Vector2.ZERO:
			away = Vector2.from_angle(randf() * TAU)
		away = away.rotated(randf_range(-0.6, 0.6))
		_flying.append({"kind": f["kind"], "pos": p, "vel": away * float(d["speed"]) * randf_range(0.85, 1.15), "z": 0.0,
			"t": randf(), "land": null, "flock": null, "wait": randf_range(0.0, 0.35)})
	_drop_flock(f)


func _drop_flock(f: Dictionary) -> void:
	(f["node"] as Node).queue_free()
	_flocks.erase(f)


func _bird_in_air(b: Dictionary, delta: float, far: Rect2) -> void:
	if float(b["wait"]) > 0.0:
		b["wait"] = float(b["wait"]) - delta
		return
	var d: Dictionary = FLOCKS[b["kind"]]
	var high := float(d["high"])
	var speed := float(d["speed"])
	b["t"] = float(b["t"]) + delta
	if b["land"] != null:
		var to: Vector2 = b["land"]
		var left := to.distance_to(b["pos"])
		b["vel"] = (to - (b["pos"] as Vector2)).normalized() * minf(speed, 50.0 + left * 1.4)
		b["z"] = high * clampf(left / 420.0, 0.0, 1.0)
		if left < 6.0:
			var f: Dictionary = b["flock"]
			_flying.erase(b)
			if _flocks.has(f):
				var g := _ground_bird(to - (f["node"] as Node2D).position)
				g["flip"] = (b["vel"] as Vector2).x < 0.0
				(f["birds"] as Array).append(g)
			return
	else:
		b["z"] = minf(float(b["z"]) + delta * high * 1.3, high)
		b["vel"] = (b["vel"] as Vector2).rotated(sin(float(b["t"]) * 1.7) * delta * 0.4)   # a slight weave
		if not far.has_point(b["pos"]):
			_flying.erase(b)
			return
	b["pos"] = (b["pos"] as Vector2) + (b["vel"] as Vector2) * delta


## Wing beats: quick while climbing, a glide now and then once up; landing, wings open.
func _bird_frame(b: Dictionary) -> String:
	var d: Dictionary = FLOCKS[b["kind"]]
	var t := float(b["t"])
	var high := float(d["high"])
	if b["land"] != null and float(b["z"]) < high * 0.27:
		return d["glide"]
	if b["land"] == null and float(b["z"]) >= high and fmod(t, 2.6) > 1.9:
		return d["glide"]
	var fly: Array = d["fly"]
	return fly[int(t * float(d["beat"])) % fly.size()]


func _draw_flock(f: Dictionary) -> void:
	var d: Dictionary = FLOCKS[f["kind"]]
	var poses: Array = d["ground"]
	if poses.is_empty():
		return
	var node: Node2D = f["node"]
	var k := float(d["ground_k"])
	for b: Dictionary in f["birds"]:
		var lift := sin(float(b["hop"]) * PI) * 7.0
		node.draw_set_transform((b["at"] as Vector2) + Vector2(0, -lift), 0.0, Vector2(-k if bool(b["flip"]) else k, k))
		node.draw_texture(_tex[poses[int(b["pose"]) % poses.size()]], -(d["feet"] as Vector2), d["ink"])
	node.draw_set_transform_matrix(Transform2D.IDENTITY)


# --- Herds ----------------------------------------------------------------------------------

func _new_herd(kind: String, p: Vector2) -> void:
	var d: Dictionary = HERDS[kind]
	var flip := randf() < 0.5
	for i in randi_range(int(d["n"][0]), int(d["n"][1])):
		var a := {"kind": kind, "node": Node2D.new(), "state": "graze", "flip": flip if randf() < 0.7 else not flip,
			"next": randf_range(1.0, 5.0), "t": randf() * 3.0, "vel": Vector2.ZERO}
		var node: Node2D = a["node"]
		node.position = p + Vector2(randf_range(-90, 90), randf_range(-40, 40)) * (1.0 if i > 0 else 0.0)
		node.draw.connect(_draw_herd_animal.bind(a))
		view._ysort.add_child(node)
		_herd.append(a)


func _herd_animal(a: Dictionary, delta: float, far: Rect2, knights: Array) -> void:
	var d: Dictionary = HERDS[a["kind"]]
	var node: Node2D = a["node"]
	a["t"] = float(a["t"]) + delta
	if a["state"] == "run":
		node.position += (a["vel"] as Vector2) * delta
		if not far.has_point(node.position):
			node.queue_free()
			_herd.erase(a)
		return
	var near := INF
	var who := Vector2.ZERO
	for k: Vector2 in knights:
		if k.distance_to(node.position) < near:
			near = k.distance_to(node.position)
			who = k
	if near < float(d["flee"]) or (a["state"] == "alert" and near < float(d["flee"]) * 1.3 and randf() < delta):
		var away := (node.position - who).normalized().rotated(randf_range(-0.5, 0.5))
		a["state"] = "run"
		a["vel"] = away * float(d["speed"]) * randf_range(0.9, 1.1)
		a["flip"] = away.x < 0.0
		a["t"] = randf()
		return
	if near < float(d["look"]):
		if a["state"] != "alert":
			a["state"] = "alert"
			a["flip"] = who.x < node.position.x   # turned toward him
		return
	if not far.has_point(node.position):
		node.queue_free()
		_herd.erase(a)
		return
	# Grazing; now and then it lifts its head to look round, or turns.
	a["next"] = float(a["next"]) - delta
	if float(a["next"]) <= 0.0:
		if a["state"] == "graze" and randf() < 0.5:
			a["state"] = "look"
			a["next"] = randf_range(1.0, 2.5)
		else:
			a["state"] = "graze"
			if randf() < 0.3:
				a["flip"] = not bool(a["flip"])
			a["next"] = randf_range(3.0, 8.0)


## Height of a running animal over the ground: a bound per stride.
func _herd_lift(a: Dictionary) -> float:
	if a["state"] != "run":
		return 0.0
	var d: Dictionary = HERDS[a["kind"]]
	var phase := fmod(float(a["t"]) * float(d["run_fps"]), 1.0 if bool(d["hops"]) else 2.0)
	if bool(d["hops"]):
		return sin(phase * PI) * 26.0
	return sin(phase * 0.5 * PI) * 16.0   # highest in the leap, down while gathered


func _draw_herd_animal(a: Dictionary) -> void:
	var d: Dictionary = HERDS[a["kind"]]
	var node: Node2D = a["node"]
	var pose: String = d["graze"]
	match a["state"]:
		"alert", "look":
			pose = d["alert"]
		"run":
			var run: Array = d["run"]
			pose = run[int(float(a["t"]) * float(d["run_fps"])) % run.size()]
	var k := float(d["k"])
	node.draw_set_transform(Vector2(0, -_herd_lift(a)), 0.0, Vector2(-k if bool(a["flip"]) else k, k))
	node.draw_texture(_tex[pose], -(d["feet"] as Vector2), d["ink"])
	node.draw_set_transform_matrix(Transform2D.IDENTITY)


# --- Eagle ----------------------------------------------------------------------------------

func _update_eagle(delta: float, vr: Rect2) -> void:
	var centre := vr.get_center()
	var in_hills: bool = view._visual_zone(centre.clamp(Vector2.ZERO, WorldSim.MAP_SIZE - Vector2.ONE)) == "monti"
	if _eagle.is_empty():
		if not in_hills or randf() > delta / 4.0:
			return
		# It comes circling in from out of sight, toward the camera.
		var side := Vector2.from_angle(randf() * TAU)
		var r := randf_range(240, 360)
		var start := centre + side * (vr.size.length() * 0.5 + r)   # just out of sight
		_eagle = {"c": start, "r": r, "a": randf() * TAU, "dir": 1.0 if randf() < 0.5 else -1.0,
			"drift": -side * 90.0, "flap": 0.0, "flap_in": randf_range(2.0, 5.0)}
		return
	var e := _eagle
	e["a"] = float(e["a"]) + float(e["dir"]) * EAGLE_SPEED / float(e["r"]) * delta
	var c: Vector2 = e["c"]
	if c.distance_to(centre) > vr.size.x * 0.3:
		e["drift"] = (centre - c).normalized() * 90.0   # come round where the camera looks
	elif randf() < delta / 8.0:
		e["drift"] = Vector2.from_angle(randf() * TAU) * 30.0   # and wander there
	if not in_hills:
		e["drift"] = (c - centre).normalized() * 70.0   # the camera has left the mountains: it goes too
	e["c"] = c + (e["drift"] as Vector2) * delta
	e["flap_in"] = float(e["flap_in"]) - delta
	if float(e["flap_in"]) <= 0.0:
		e["flap_in"] = randf_range(5.0, 11.0)
		e["flap"] = 1.6                                 # a few slow beats, then the glide again
	e["flap"] = maxf(float(e["flap"]) - delta, 0.0)
	if (e["c"] as Vector2).distance_to(centre) > vr.size.length() * 1.3:
		_eagle = {}


## The eagle's point on the ground and its heading (the tangent of the circle).
func _eagle_at() -> Array:
	var e := _eagle
	var a := float(e["a"])
	var ground: Vector2 = (e["c"] as Vector2) + Vector2(cos(a), sin(a) * 0.62) * float(e["r"])
	var heading := Vector2(-sin(a), cos(a) * 0.62) * float(e["dir"])
	return [ground, heading.angle()]


func _eagle_frame() -> String:
	var f := float(_eagle["flap"])
	if f <= 0.0:
		return "aquila_planata"
	return ["aquila_ali_su", "aquila_planata", "aquila_ali_giu", "aquila_planata"][int(f * 7.0) % 4]


# --- Drawing --------------------------------------------------------------------------------

func _bird(c: CanvasItem, pose: String, at: Vector2, angle: float, k: float, col := Color.WHITE) -> void:
	var tex: Texture2D = _tex[pose]
	c.draw_set_transform(at, angle, Vector2(k, k))
	c.draw_texture(tex, -tex.get_size() * 0.5, col)


func _draw() -> void:
	for b: Dictionary in _flying:
		if float(b["wait"]) > 0.0:
			continue
		var d: Dictionary = FLOCKS[b["kind"]]
		_bird(self, _bird_frame(b), (b["pos"] as Vector2) - Vector2(0, float(b["z"])), (b["vel"] as Vector2).angle(),
			float(d["fly_k"]), d["ink"])
	if not _eagle.is_empty():
		var g: Array = _eagle_at()
		_bird(self, _eagle_frame(), (g[0] as Vector2) - Vector2(0, EAGLE_HIGH), g[1], EAGLE_SCALE, EAGLE_HAZE)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shadows() -> void:
	var c := _shadows
	for f: Dictionary in _flocks:
		var d: Dictionary = FLOCKS[f["kind"]]
		if (d["ground"] as Array).is_empty():
			continue
		var node: Node2D = f["node"]
		var r := 52.0 * float(d["ground_k"])
		for b: Dictionary in f["birds"]:
			c.draw_set_transform(node.position + (b["at"] as Vector2) + Vector2(2, 1), 0.0, Vector2(1.0, 0.35))
			c.draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.22))
	for a: Dictionary in _herd:
		var d: Dictionary = HERDS[a["kind"]]
		var lift := _herd_lift(a)
		c.draw_set_transform((a["node"] as Node2D).position + Vector2(4, 2), 0.0, Vector2(1.0, 0.28))
		c.draw_circle(Vector2.ZERO, 150.0 * float(d["k"]) * (1.0 - lift / 80.0), Color(0, 0, 0, 0.24 * (1.0 - lift / 60.0)))
	for b: Dictionary in _flying:
		if float(b["wait"]) > 0.0:
			continue
		var d: Dictionary = FLOCKS[b["kind"]]
		var z := float(b["z"])
		_bird(c, _bird_frame(b), (b["pos"] as Vector2) + SUN * z, (b["vel"] as Vector2).angle(), float(d["fly_k"]) * 0.9,
			Color(0, 0, 0, SHADOW * (1.0 - z / float(d["high"]) * 0.4)))
	if not _eagle.is_empty():
		var g: Array = _eagle_at()
		_bird(c, _eagle_frame(), (g[0] as Vector2) + SUN * EAGLE_HIGH * 0.5, g[1], EAGLE_SCALE * 0.85, Color(0, 0, 0, 0.16))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

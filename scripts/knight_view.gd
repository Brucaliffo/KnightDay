extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
## Client-side visual of one knight: painted cutout parts (assets/characters/knight/, made by
## tools/cut_knight.py) on a jointed rig, animated procedurally from the replicated combat state.
##
## How it moves:
## - every state/attack defines key POSES (joint angles); attacks go
##   guard -> anticipation -> wind-up -> strike -> follow-through -> guard, with easing;
## - each joint follows its target through a damped spring, which adds weight and overlap;
## - legs use forward kinematics and the hips drop so the standing foot stays on the ground;
## - walking is a step cycle driven by distance travelled (no sliding feet);
## - the cape is a deforming cloth mesh and the plume a bouncy spring (secondary motion).

const FighterSim = preload("res://scripts/fighter_sim.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const Ink = preload("res://scripts/ink.gd")

const PALETTE := [Color("3b6ea8"), Color("b8443f"), Color("4f8a4b"), Color("7b5ea7")]
const ART_DIR := "res://assets/characters/knight/"
const KNIGHT_PX := 240.0            # on-screen height at the middle of the floor
const SHIELD_SQUASH := 0.55         # the shield is painted face-on; squash it to read as side view
const FOOT_NEAR := Vector2(205, 1470)   # boot soles in knight.png pixels
const FOOT_FAR := Vector2(330, 1420)

# --- Poses ---------------------------------------------------------------------------------
# Angles in radians. Facing right, y down, positive = clockwise.
# thigh: negative swings the knee forward; knee: positive bends the shin back.
# shoulder: 0 = arm hanging, negative raises the arm forward; elbow: negative flexes it.
# sword: blade angle in body space (0 = pointing forward, negative = up).
# lean: torso around the hips, positive = forward. shield: 0 lowered .. 1 raised. bash: shield thrust.
const GUARD := {"lean": 0.05, "head": -0.04, "hip_n": -0.32, "knee_n": 0.55, "hip_f": 0.28, "knee_f": 0.3,
	"shoulder": -0.75, "elbow": -1.15, "sword": -0.85, "shield": 0.35, "bash": 0.0}
const BLOCK_POSE := {"lean": -0.04, "head": 0.0, "hip_n": -0.25, "knee_n": 0.7, "hip_f": 0.35, "knee_f": 0.45,
	"shoulder": -0.25, "elbow": -0.9, "sword": 0.65, "shield": 1.0, "bash": 0.0}
const HIT_POSE := {"lean": -0.28, "head": -0.3, "hip_n": -0.1, "knee_n": 0.4, "hip_f": 0.4, "knee_f": 0.5,
	"shoulder": -0.3, "elbow": -0.4, "sword": 0.9, "shield": 0.1, "bash": 0.0}
const STAGGER_POSE := {"lean": -0.32, "head": -0.25, "hip_n": 0.05, "knee_n": 0.35, "hip_f": 0.45, "knee_f": 0.6,
	"shoulder": -2.0, "elbow": -0.5, "sword": -1.1, "shield": 0.0, "bash": 0.0}
# Dodge: a low hop, knees tucked, arms out for balance (a full roll looks silly in plate armour).
const HOP_POSE := {"lean": -0.18, "head": 0.05, "hip_n": -0.75, "knee_n": 1.15, "hip_f": -0.2, "knee_f": 1.0,
	"shoulder": -1.1, "elbow": -0.7, "sword": -0.2, "shield": 0.75, "bash": 0.0}
const LAND_POSE := {"lean": 0.12, "head": -0.05, "hip_n": -0.6, "knee_n": 1.1, "hip_f": 0.35, "knee_f": 0.8,
	"shoulder": -0.8, "elbow": -1.1, "sword": -0.6, "shield": 0.5, "bash": 0.0}
const HOP_HEIGHT := 55.0           # rig pixels
const DEAD_POSE := {"lean": -0.2, "head": -0.35, "hip_n": -0.5, "knee_n": 0.5, "hip_f": -0.2, "knee_f": 0.4,
	"shoulder": 0.5, "elbow": -0.3, "sword": 1.6, "shield": 0.0, "bash": 0.0}

## Per attack: anticipation (start of wind-up), wind (top), strike (end of active frames),
## follow (overshoot early in recovery). Missing keys are taken from GUARD.
const ATTACK_POSES := {
	"fendente": {
		"anticip": {"shoulder": -0.95, "elbow": -1.5, "sword": -1.2, "lean": 0.0},
		"wind": {"shoulder": -2.75, "elbow": -0.95, "sword": -2.35, "lean": -0.12, "hip_f": 0.4, "knee_f": 0.45},
		"strike": {"shoulder": -1.15, "elbow": -0.2, "sword": 0.55, "lean": 0.22, "hip_n": -0.55, "knee_n": 0.8},
		"follow": {"shoulder": -0.7, "elbow": -0.1, "sword": 1.0, "lean": 0.26, "hip_n": -0.55, "knee_n": 0.8},
	},
	"rovescio": {
		"anticip": {"shoulder": -0.9, "elbow": -1.9, "sword": -2.0, "lean": 0.02},
		"wind": {"shoulder": -1.3, "elbow": -2.25, "sword": -3.0, "lean": -0.06, "head": -0.1},
		"strike": {"shoulder": -1.6, "elbow": -0.3, "sword": 0.05, "lean": 0.15, "hip_n": -0.45, "knee_n": 0.7},
		"follow": {"shoulder": -1.45, "elbow": -0.65, "sword": 0.55, "lean": 0.12},
	},
	"affondo": {
		"anticip": {"shoulder": -0.4, "elbow": -1.7, "sword": -0.15, "lean": -0.04},
		"wind": {"shoulder": 0.35, "elbow": -1.95, "sword": -0.05, "lean": -0.15, "hip_n": -0.1, "knee_n": 0.75, "hip_f": 0.38, "knee_f": 0.5},
		"strike": {"shoulder": -1.55, "elbow": -0.05, "sword": -0.02, "lean": 0.32, "hip_n": -0.8, "knee_n": 0.9, "hip_f": 0.6, "knee_f": 0.1},
		"follow": {"shoulder": -1.5, "elbow": -0.12, "sword": 0.08, "lean": 0.34, "hip_n": -0.8, "knee_n": 0.9, "hip_f": 0.6, "knee_f": 0.1},
	},
	"pesante": {
		"anticip": {"shoulder": -3.0, "elbow": -0.6, "sword": -1.8, "lean": -0.22, "knee_n": 0.75, "knee_f": 0.6},
		"wind": {"shoulder": -3.05, "elbow": -0.5, "sword": -1.75, "lean": -0.24, "knee_n": 0.8, "knee_f": 0.65},
		"strike": {"shoulder": -0.95, "elbow": -0.1, "sword": 1.25, "lean": 0.4, "hip_n": -0.7, "knee_n": 1.0, "hip_f": 0.5, "knee_f": 0.5},
		"follow": {"shoulder": -0.8, "elbow": -0.05, "sword": 1.35, "lean": 0.44, "hip_n": -0.7, "knee_n": 1.0, "hip_f": 0.5, "knee_f": 0.5},
	},
	"spallata": {
		"anticip": {"lean": -0.08, "shield": 0.7, "shoulder": 0.1, "elbow": -1.0, "sword": 0.35},
		"wind": {"lean": -0.14, "shield": 1.0, "bash": -0.35, "shoulder": 0.25, "elbow": -1.1, "sword": 0.35, "hip_f": 0.45, "knee_f": 0.5},
		"strike": {"lean": 0.38, "shield": 1.0, "bash": 1.0, "shoulder": 0.25, "elbow": -1.1, "sword": 0.35, "hip_n": -0.75, "knee_n": 0.85, "hip_f": 0.55},
		"follow": {"lean": 0.32, "shield": 1.0, "bash": 0.8, "shoulder": 0.2, "elbow": -1.0, "sword": 0.4, "hip_n": -0.7, "knee_n": 0.85},
	},
}

## Spring stiffness (angular frequency) and damping per channel. Low damping = overshoot.
const SPRINGS := {
	"lean": [16.0, 0.7], "head": [11.0, 0.45], "hip_n": [24.0, 0.85], "knee_n": [24.0, 0.85],
	"hip_f": [24.0, 0.85], "knee_f": [24.0, 0.85], "shoulder": [20.0, 0.75], "elbow": [22.0, 0.75],
	"sword": [22.0, 0.75], "shield": [18.0, 0.8], "bash": [26.0, 0.8],
}
const ATTACK_ARM_OMEGA := 46.0      # arms snap tighter while attacking, so timing stays readable

var display_name: String = ""
var is_local: bool = false
var facing: int = 1
var state: int = FighterSim.State.IDLE
var anim_t: float = 0.0
var hp: float = FighterSim.MAX_HP
var color_index: int = -1
var attack: String = ""

static var _rig: Dictionary = {}
static var _textures: Dictionary = {}

var _body: Node2D          # facing flip, whole-body tilt and roll; origin at the feet
var _hips: Node2D          # moved up/down to keep the standing foot on the ground
var _cape_holder: Node2D
var _cape: Polygon2D
var _thigh_n: Node2D
var _shin_n: Node2D
var _thigh_f: Node2D
var _shin_f: Node2D
var _torso: Node2D
var _torso_sprite: Sprite2D
var _shield: Node2D
var _shield_sprite: Sprite2D
var _head: Node2D
var _plume: Node2D
var _plume_sprite: Sprite2D
var _upper: Node2D
var _fore: Node2D
var _sword: Node2D
var _overlay: Node2D

var _s: float = 0.4
var _height_px: float = 590.0
var _P: Dictionary = {}           # pivots in rig space (origin at the feet, part pixels)
var _sword_len: float = 0.0
var _shield_rest: Vector2
var _shield_block: Vector2
var _cape_rest: PackedVector2Array
var _cape_cols: int = 4
var _cape_rows: int = 7
var _cape_size: Vector2

var _x: Dictionary = {}           # current joint values
var _v: Dictionary = {}           # joint velocities
var _plume_a: float = 0.0
var _plume_v: float = 0.0
var _cape_a: float = 0.0
var _cape_v: float = 0.0
var _walk_phase: float = 0.0
var _walk_amount: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _vel: Vector2 = Vector2.ZERO
var _flash: float = 0.0
var _time: float = 0.0
var _trail: Array[Vector2] = []


# --- Assets ----------------------------------------------------------------------------------

static func _load_rig() -> void:
	if not _rig.is_empty():
		return
	var f := FileAccess.open(ART_DIR + "rig.json", FileAccess.READ)
	_rig = JSON.parse_string(f.get_as_text())


static func _tex(file_name: String) -> Texture2D:
	if _textures.has(file_name):
		return _textures[file_name]
	var path := ART_DIR + file_name + ".png"
	var tex: Texture2D = null
	var img := ResFile.image(path)
	if img != null:
		img.generate_mipmaps()   # parts are drawn at ~40% size: mipmaps keep them smooth
		tex = ImageTexture.create_from_image(img)
	_textures[file_name] = tex
	return tex


static func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


# --- Build -------------------------------------------------------------------------------------

func _ready() -> void:
	_load_rig()
	_s = float(_rig["scale"])
	_height_px = float(_rig["height"]) * _s
	var feet := _vec(_rig["feet"])
	for k: String in _rig["pivots"]:
		_P[k] = (_vec(_rig["pivots"][k]) - feet) * _s
	_P["foot_n"] = (FOOT_NEAR - feet) * _s
	_P["foot_f"] = (FOOT_FAR - feet) * _s
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var parts: Dictionary = _rig["parts"]

	_body = Node2D.new()
	add_child(_body)
	_hips = Node2D.new()
	_hips.position = _P["hips"]
	_body.add_child(_hips)

	_cape_holder = Node2D.new()
	_hips.add_child(_cape_holder)
	_build_cape(parts["cape"])

	_thigh_f = _joint(_hips, "thigh_far", parts["thigh_far"], "hip_far", "hips")
	_shin_f = _joint(_thigh_f, "shin_far", parts["shin_far"], "knee_far", "hip_far")
	_thigh_n = _joint(_hips, "thigh_near", parts["thigh_near"], "hip_near", "hips")
	_shin_n = _joint(_thigh_n, "shin_near", parts["shin_near"], "knee_near", "hip_near")

	_torso = Node2D.new()
	_hips.add_child(_torso)
	_shield = Node2D.new()
	_shield_rest = _P["shield_hold"] - _P["hips"]
	_shield_block = _shield_rest + Vector2(22, -75)
	_torso.add_child(_shield)
	_shield_sprite = Sprite2D.new()
	_shield_sprite.scale = Vector2(SHIELD_SQUASH, 1.0)
	_shield.add_child(_shield_sprite)
	_torso_sprite = _sprite(_torso, "torso_0", parts["torso"], "hips")

	_head = _joint(_torso, "head", parts["head"], "neck", "hips")
	_plume = _joint(_head, "plume_0", parts["plume"], "plume", "neck")
	_plume_sprite = _plume.get_child(0)
	_head.move_child(_plume, 0)   # plume behind the helm

	_upper = _joint(_torso, "upper_arm", parts["upper_arm"], "shoulder", "hips")
	_fore = _joint(_upper, "forearm", parts["forearm"], "elbow", "shoulder")
	_sword = Node2D.new()
	_sword.position = _P["hand"] - _P["elbow"]
	_sword.show_behind_parent = true   # the gauntlet closes over the grip
	_fore.add_child(_sword)
	var blade := Sprite2D.new()
	blade.texture = _tex("sword")
	blade.centered = false
	var grip := _vec(_rig["sword"]["grip"])
	blade.offset = -grip
	_sword_len = blade.texture.get_width() - grip.x
	_sword.add_child(blade)

	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	for k: String in GUARD:
		_x[k] = float(GUARD[k])
		_v[k] = 0.0


## A sprite whose pivot node sits at `pivot`, positioned relative to the parent's pivot.
func _joint(parent: Node2D, file_name: String, origin: Array, pivot: String, parent_pivot: String) -> Node2D:
	var j := Node2D.new()
	j.position = _P[pivot] - _P[parent_pivot]
	parent.add_child(j)
	_sprite(j, file_name, origin, pivot)
	return j


func _sprite(parent: Node2D, file_name: String, origin: Array, pivot: String) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _tex(file_name)
	sp.centered = false
	var feet := _vec(_rig["feet"])
	sp.offset = (_vec(origin) - feet) * _s - _P[pivot]
	parent.add_child(sp)
	return sp


## The cape is a textured grid; its lower rows are displaced every frame like hanging cloth.
func _build_cape(origin: Array) -> void:
	var tex := _tex("cape")
	_cape_size = tex.get_size()
	var feet := _vec(_rig["feet"])
	var top_left: Vector2 = (_vec(origin) - feet) * _s - _P["hips"]
	_cape = Polygon2D.new()
	_cape.texture = tex
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for r in _cape_rows + 1:
		for c in _cape_cols + 1:
			var uv := Vector2(_cape_size.x * c / _cape_cols, _cape_size.y * r / _cape_rows)
			uvs.append(uv)
			verts.append(top_left + uv)
	var polys: Array = []
	for r in _cape_rows:
		for c in _cape_cols:
			var i := r * (_cape_cols + 1) + c
			polys.append(PackedInt32Array([i, i + 1, i + _cape_cols + 2, i + _cape_cols + 1]))
	_cape.polygon = verts
	_cape.uv = uvs
	_cape.polygons = polys
	_cape_rest = verts
	_cape_holder.add_child(_cape)


func _set_colour(idx: int) -> void:
	if idx == color_index:
		return
	color_index = idx
	var i := idx % PALETTE.size()
	_torso_sprite.texture = _tex("torso_%d" % i)
	_plume_sprite.texture = _tex("plume_%d" % i)
	_shield_sprite.texture = _tex("shield_%d" % i)


# --- Update -------------------------------------------------------------------------------------

func apply(f: Dictionary, delta: float) -> void:
	var new_state: int = f["state"]
	var st: float = f["state_t"]
	var new_attack: String = f.get("attack", "")
	if new_state != state or new_attack != attack or absf(st - anim_t) > 0.15:
		anim_t = st
	else:
		anim_t += delta
	state = new_state
	attack = new_attack
	facing = f["facing"]
	hp = f["hp"]
	_set_colour(int(f["color"]))
	_time += delta

	var nz: float = f["z"]
	var pos := Vector2(float(f["x"]), ArenaSim.floor_y(nz))
	if _last_pos == Vector2.INF:
		_last_pos = pos
	var step := pos - _last_pos
	_last_pos = pos
	if delta > 0.0:
		_vel = _vel.lerp(step / delta, 1.0 - exp(-12.0 * delta))
	position = pos
	var k := KNIGHT_PX / _height_px * ArenaSim.depth_scale(nz)
	scale = Vector2(k, k)

	# Step cycle from distance travelled (forward = toward facing; depth counts too).
	var moving := state == FighterSim.State.IDLE or state == FighterSim.State.BLOCK
	var dist := step.x * facing + absf(step.y) * 1.4 * (1.0 if step.x * facing >= 0.0 else -1.0)
	_walk_phase += dist * 0.055
	var speed := _vel.length()
	_walk_amount = move_toward(_walk_amount, clampf(speed / 160.0, 0.0, 1.0) if moving else 0.0, delta * 5.0)

	_flash = maxf(0.0, _flash - delta)
	var dodging := state == FighterSim.State.DODGE and anim_t < FighterSim.DODGE_IFRAMES
	modulate = Color(1.0, 0.55, 0.5) if _flash > 0.0 else Color(1, 1, 1, 0.7 if dodging else 1.0)

	_animate(delta)
	queue_redraw()
	_overlay.queue_redraw()


## Called on a received hit: a flash plus a jolt through the springs (whiplash and cloth).
func flash() -> void:
	_flash = 0.14
	_v["lean"] -= 7.0
	_v["head"] -= 14.0
	_v["shoulder"] += 6.0
	_plume_v += 18.0
	_cape_v -= 6.0


func _target_pose() -> Dictionary:
	var pose := GUARD.duplicate()
	var poses: Dictionary = ATTACK_POSES.get(attack, ATTACK_POSES["fendente"])
	var data: Dictionary = FighterSim.ATTACKS.get(attack, FighterSim.ATTACKS["fendente"])
	match state:
		FighterSim.State.IDLE:
			_add_walk(pose)
			pose["lean"] += sin(_time * 2.2) * 0.015           # breathing
			pose["sword"] += sin(_time * 2.2 + 0.8) * 0.03
		FighterSim.State.BLOCK:
			pose = _blend(pose, BLOCK_POSE, 1.0)
			_add_walk(pose)
		FighterSim.State.WINDUP:
			var t := clampf(anim_t / float(data["windup"]), 0.0, 1.0)
			if attack == "pesante":
				pose = _blend(_with_guard(poses["wind"]), _with_guard(poses["strike"]), _ease_in(t) * 0.12)
			elif t < 0.3:
				pose = _blend(pose, _with_guard(poses["anticip"]), _smooth(t / 0.3))
			else:
				pose = _blend(_with_guard(poses["anticip"]), _with_guard(poses["wind"]), _smooth((t - 0.3) / 0.7))
		FighterSim.State.CHARGE:
			pose = _with_guard(ATTACK_POSES["pesante"]["wind"])
			var tremble := sin(anim_t * 42.0) * 0.05 * clampf(anim_t / FighterSim.CHARGE_MIN, 0.0, 1.0)
			pose["shoulder"] += tremble
			pose["sword"] += tremble
		FighterSim.State.ACTIVE:
			var t := clampf(anim_t / float(data["active"]), 0.0, 1.0)
			pose = _blend(_with_guard(poses["wind"]), _with_guard(poses["strike"]), 1.0 - pow(1.0 - t, 3.0))
		FighterSim.State.RECOVER:
			var t := clampf(anim_t / float(data["recover"]), 0.0, 1.0)
			if t < 0.35:
				pose = _blend(_with_guard(poses["strike"]), _with_guard(poses["follow"]), _ease_out(t / 0.35))
			else:
				pose = _blend(_with_guard(poses["follow"]), pose, _smooth((t - 0.35) / 0.65))
		FighterSim.State.HIT:
			pose = _blend(HIT_POSE, pose, _smooth(clampf(anim_t / FighterSim.HIT_TIME, 0.0, 1.0)) * 0.5)
		FighterSim.State.STAGGER:
			pose = STAGGER_POSE.duplicate()
			pose["lean"] += sin(anim_t * 16.0) * 0.06
			pose["shoulder"] += sin(anim_t * 11.0) * 0.3
		FighterSim.State.DODGE:
			var t := clampf(anim_t / FighterSim.DODGE_TIME, 0.0, 1.0)
			pose = HOP_POSE.duplicate() if t < 0.7 else _blend(HOP_POSE, LAND_POSE, _smooth((t - 0.7) / 0.3))
		FighterSim.State.DEAD:
			pose = DEAD_POSE.duplicate()
	return pose


func _add_walk(pose: Dictionary) -> void:
	var w := _walk_amount
	if w <= 0.001:
		return
	var s := sin(_walk_phase)
	var c := cos(_walk_phase)
	pose["hip_n"] += -s * 0.42 * w
	pose["hip_f"] += s * 0.42 * w
	pose["knee_n"] += maxf(0.0, c) * 0.45 * w     # lift the swinging leg
	pose["knee_f"] += maxf(0.0, -c) * 0.45 * w
	pose["lean"] += 0.06 * w
	pose["head"] += -sin(_walk_phase * 2.0) * 0.02 * w


func _with_guard(partial: Dictionary) -> Dictionary:
	var p := GUARD.duplicate()
	for k: String in partial:
		p[k] = partial[k]
	return p


static func _blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k: String in a:
		out[k] = lerpf(float(a[k]), float(b.get(k, a[k])), t)
	return out


static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.0)


static func _ease_in(t: float) -> float:
	return pow(clampf(t, 0.0, 1.0), 2.0)


func _animate(delta: float) -> void:
	var target := _target_pose()
	var attacking := state == FighterSim.State.WINDUP or state == FighterSim.State.ACTIVE \
		or state == FighterSim.State.CHARGE
	# Body velocity leans the torso a little into the movement.
	var vf := _vel.x * facing
	target["lean"] += clampf(vf * 0.0006, -0.12, 0.12)

	var dt := minf(delta, 1.0 / 30.0) * 0.5
	for i in 2:   # two sub-steps keep the stiff springs stable
		for k: String in target:
			var spec: Array = SPRINGS[k]
			var omega: float = spec[0]
			if attacking and (k == "shoulder" or k == "elbow" or k == "sword"):
				omega = ATTACK_ARM_OMEGA
			var zeta: float = spec[1]
			var x: float = _x[k]
			var v: float = _v[k]
			v += (-2.0 * zeta * omega * v - omega * omega * (x - float(target[k]))) * dt
			_x[k] = x + v * dt
			_v[k] = v
		# Plume: driven by the head's motion and by the body's speed, very little damping.
		var drive: float = -float(_v["head"]) * 0.08 - vf * 0.0012
		_plume_v += (-2.0 * 0.22 * 9.0 * _plume_v - 81.0 * (_plume_a - drive)) * dt
		_plume_a += _plume_v * dt
		# Cape: trails behind movement and swings with the lean.
		var cape_target: float = -clampf(vf * 0.0016, -0.6, 0.6) + float(_x["lean"]) * 0.4
		_cape_v += (-2.0 * 0.3 * 6.0 * _cape_v - 36.0 * (_cape_a - cape_target)) * dt
		_cape_a += _cape_v * dt

	_apply_pose()


func _apply_pose() -> void:
	var p := _x
	# Whole-body tilt: a fall when dead (knees give way first, then the body topples).
	var tilt := 0.0
	if state == FighterSim.State.DEAD:
		tilt = -_smooth(clampf((anim_t - 0.15) / 0.45, 0.0, 1.0)) * PI * 0.5
	var t := Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2.ZERO)
	t = t * Transform2D(tilt, Vector2.ZERO)
	_body.transform = t

	_thigh_n.rotation = p["hip_n"]
	_shin_n.rotation = p["knee_n"]
	_thigh_f.rotation = p["hip_f"]
	_shin_f.rotation = p["knee_f"]

	# Forward kinematics of both legs; drop the hips so the lower foot touches the ground.
	var up_n := _foot_lift(_P["hip_near"], _P["knee_near"], _P["foot_n"], p["hip_n"], p["knee_n"])
	var up_f := _foot_lift(_P["hip_far"], _P["knee_far"], _P["foot_f"], p["hip_f"], p["knee_f"])
	var drop := minf(up_n, up_f)
	if state == FighterSim.State.DODGE:
		# Airborne: an arc over the first 70% of the dodge, then the landing.
		var hop := clampf(anim_t / (FighterSim.DODGE_TIME * 0.7), 0.0, 1.0)
		drop -= sin(hop * PI) * HOP_HEIGHT
	_hips.position = _P["hips"] + Vector2(0.0, drop)

	_torso.rotation = p["lean"]
	_cape_holder.rotation = p["lean"] * 0.85
	_head.rotation = p["head"] - p["lean"] * 0.35   # the head stays a bit more upright
	_plume.rotation = _plume_a
	_upper.rotation = p["shoulder"]
	_fore.rotation = p["elbow"]
	_sword.rotation = p["sword"] - p["lean"] - p["shoulder"] - p["elbow"]

	var raise := clampf(maxf(p["shield"], absf(p["bash"])), 0.0, 1.2)
	_shield.position = _shield_rest.lerp(_shield_block, clampf(raise, 0.0, 1.0)) + Vector2(p["bash"] * 30.0, 0.0)
	_shield.rotation = lerpf(0.0, -0.15, clampf(raise, 0.0, 1.0))
	var want := _torso_sprite.get_index() + 1 if raise > 0.55 else _torso_sprite.get_index()
	if _shield.get_index() != want:
		_torso.move_child(_shield, want)

	_deform_cape()


## How far a foot rises above its rest height for the given leg angles (rig pixels, positive = up).
static func _foot_lift(hip: Vector2, knee: Vector2, foot: Vector2, a: float, b: float) -> float:
	var k2 := hip + (knee - hip).rotated(a)
	var f2 := k2 + (foot - knee).rotated(a + b)
	return foot.y - f2.y


func _deform_cape() -> void:
	var verts := _cape_rest.duplicate()
	var flutter := clampf(absf(_vel.x) / 200.0, 0.0, 1.0)
	for r in _cape_rows + 1:
		var v := float(r) / _cape_rows
		var w := pow(v, 1.5)
		for c in _cape_cols + 1:
			var i := r * (_cape_cols + 1) + c
			var dx := _cape_a * w * _cape_size.y * 0.45
			dx += sin(_time * 7.0 + v * 5.0 + c * 0.7) * 4.0 * w * flutter
			var dy := -absf(_cape_a) * w * _cape_size.y * 0.12
			verts[i] = verts[i] + Vector2(dx, dy)
	_cape.polygon = verts


# --- Drawing ------------------------------------------------------------------------------------

func _draw() -> void:
	# Ground shadow (under the parts, unaffected by body rotation).
	var w := _height_px * 0.2
	draw_colored_polygon(Ink.ellipse_points(Vector2.ZERO, w, w * 0.18), Color(0.12, 0.08, 0.05, 0.45))


func _glint(at: Vector2, size: float, color: Color) -> void:
	_overlay.draw_line(at - Vector2(size, 0), at + Vector2(size, 0), color, 3.0, true)
	_overlay.draw_line(at - Vector2(0, size), at + Vector2(0, size), color, 3.0, true)
	var d := size * 0.45
	_overlay.draw_line(at - Vector2(d, d), at + Vector2(d, d), Color(color, color.a * 0.6), 2.0, true)
	_overlay.draw_line(at - Vector2(d, -d), at + Vector2(d, -d), Color(color, color.a * 0.6), 2.0, true)


## Drawn above the parts and in screen scale: windup glint, swing trail, name.
func _draw_overlay() -> void:
	var inv := Vector2.ONE / scale
	_overlay.draw_set_transform(Vector2.ZERO, 0.0, inv)
	var tip := _overlay.to_local(_sword.to_global(Vector2(_sword_len, 0))) * scale

	# Telegraph: a glint on the blade tip that grows through the windup.
	# A charging heavy blow glows red and pulses, so everyone knows to get out of the way.
	if state == FighterSim.State.WINDUP and attack != "spallata":
		var data: Dictionary = FighterSim.ATTACKS.get(attack, FighterSim.ATTACKS["fendente"])
		var k := clampf(anim_t / float(data["windup"]), 0.0, 1.0)
		_glint(tip, 6.0 + 16.0 * k, Color(1.0, 0.93, 0.55, 0.45 + 0.55 * k))
	elif state == FighterSim.State.CHARGE:
		var k := clampf(anim_t / FighterSim.CHARGE_MIN, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(anim_t * 18.0)
		_glint(tip, 14.0 + 14.0 * k + 6.0 * pulse, Color(1.0, 0.35 + 0.4 * (1.0 - k), 0.2, 0.6 + 0.4 * pulse))
		_overlay.draw_circle(tip, 6.0 + 6.0 * k, Color(1.0, 0.5, 0.3, 0.35 + 0.3 * pulse))

	# Sword trail: the last tip positions, kept while the blade is swinging.
	var swinging := (state == FighterSim.State.ACTIVE or (state == FighterSim.State.RECOVER and anim_t < 0.08)) \
		and attack != "spallata"
	if swinging:
		_trail.append(_sword.to_global(Vector2(_sword_len, 0)))
		if _trail.size() > 7:
			_trail.remove_at(0)
	elif not _trail.is_empty():
		_trail.clear()
	var pts := PackedVector2Array()
	for g in _trail:
		pts.append(_overlay.to_local(g) * scale)
	for i in range(1, pts.size()):
		var a := float(i) / pts.size()
		var col := Color(1, 0.95, 0.85, 0.55 * a) if attack != "pesante" else Color(1, 0.6, 0.45, 0.7 * a)
		_overlay.draw_line(pts[i - 1], pts[i], col, 4.0 + 10.0 * a, true)

	if state == FighterSim.State.BLOCK and anim_t <= FighterSim.PARRY_WINDOW:
		var sp := _overlay.to_local(_shield.global_position) * scale
		_overlay.draw_arc(sp, 34.0, 0.0, TAU, 24, Color(1, 0.95, 0.6, 0.8), 3.0, true)

	var font := ThemeDB.fallback_font
	var top := -_height_px * scale.y - 22.0
	var label := display_name + (" (tu)" if is_local else "")
	if Engine.get_meta("riprese", false) or display_name.is_empty():   # filming the trailer: no names over the fighters; an enemy knight has none
		return
	_overlay.draw_string_outline(font, Vector2(-90, top), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, 4, Color(Ink.PARCHMENT, 0.8))
	_overlay.draw_string(font, Vector2(-90, top), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Ink.INK)
	if is_local:
		var col: Color = PALETTE[maxi(color_index, 0) % PALETTE.size()]
		_overlay.draw_colored_polygon(PackedVector2Array([Vector2(-6, top + 6), Vector2(6, top + 6), Vector2(0, top + 13)]), col)

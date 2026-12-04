extends Node3D
const ResFile = preload("res://scripts/res_file.gd")
## One die of "Il Giudizio del Custode" in 3D: a stone cube with the six painted faces
## (assets/ui/dadi/<0-5>.png, WorldSim.DICE_FACES). The result is decided elsewhere (the server);
## roll_to() throws it so that it lands with that face up: it starts from a random tumble and the
## spin runs down exactly to the orientation that shows the face, rune upright to the camera.

const FACE_DIR := "res://assets/ui/dadi/"
const SIZE := 1.0
## Where each face sits on the cube (die space) and which way its picture's top points.
## Opposite faces: Eternità-Morte, Vita-Custode, Memoria-Dominio.
const NORMALS := [Vector3.UP, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.DOWN]
const UPS := [Vector3.FORWARD, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.BACK]
const STONE := Color(0.62, 0.53, 0.40)   # the cube under the tiles: shows at the worn corners

signal landed(face: int)

var face := 0               # the face up when still
var rolling := false

var _t := 0.0
var _dur := 1.2
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _end := Quaternion.IDENTITY
var _axis := Vector3.UP
var _turns := 0.0
var _hop := 0.0
var _mats: Array = []       # the six tiles and the stone: they glow when lit (glow())

static var _faces: Array = []


static func _face_tex(i: int) -> Texture2D:
	if _faces.is_empty():
		for k in 6:
			var path := FACE_DIR + "%d.png" % k
			_faces.append(ImageTexture.create_from_image(ResFile.image(path)) if ResFile.exists(path) else null)
	return _faces[i]


func _ready() -> void:
	var core := MeshInstance3D.new()   # stone, a little inside the tiles: fills their rounded corners
	var box := BoxMesh.new()
	box.size = Vector3.ONE * SIZE * 0.985
	core.mesh = box
	var stone := StandardMaterial3D.new()
	stone.albedo_color = STONE
	stone.roughness = 0.9
	stone.emission_enabled = true
	stone.emission = Color(1.0, 0.8, 0.45)
	stone.emission_energy_multiplier = 0.0
	core.material_override = stone
	_mats.append(stone)
	add_child(core)
	for i in 6:
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * SIZE
		q.mesh = quad
		var m := StandardMaterial3D.new()
		m.albedo_texture = _face_tex(i)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 0.85
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.emission_enabled = true   # the rune itself lights up: its own picture, warm
		m.emission = Color(1.0, 0.82, 0.5)
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.0
		q.material_override = m
		_mats.append(m)
		var n: Vector3 = NORMALS[i]
		# a quad shows its +Z side: +Z along the normal, its picture's top along UPS
		var up: Vector3 = UPS[i]
		q.transform = Transform3D(Basis(up.cross(n), up, n), n * SIZE * 0.5)
		add_child(q)
	show_face(face)


## The orientation that shows `f` on top, rune upright to a camera in front (+Z), turned by `yaw`.
static func orientation_for(f: int, yaw := 0.0) -> Quaternion:
	var n: Vector3 = NORMALS[f]
	var u: Vector3 = UPS[f]
	var src := Basis(u.cross(n), u, n)                          # the face's own frame
	# lying face up, the picture's top pointing away from the camera: it reads upright
	var dst := Basis(Vector3.FORWARD.cross(Vector3.UP), Vector3.FORWARD, Vector3.UP)
	return Quaternion(Basis(Vector3.UP, yaw) * dst * src.transposed())


## Lit from within (0: off): the dice that will be thrown again.
func glow(k: float) -> void:
	for m: StandardMaterial3D in _mats:
		m.emission_energy_multiplier = k


## Still, with `f` up.
func show_face(f: int) -> void:
	face = f
	rolling = false
	quaternion = orientation_for(f)


## Throws it from `from` to land at `to` with face `f` up, after `delay` seconds.
func roll_to(f: int, from: Vector3, to: Vector3, delay := 0.0, dur := 1.2) -> void:
	face = f
	rolling = true
	_t = -delay
	_dur = dur
	_from = from
	_to = to
	# a quarter turn at random, as a real die lands: otherwise the same side would always face us
	_end = orientation_for(f, randi_range(0, 3) * PI * 0.5 + randf_range(-0.2, 0.2))
	_axis = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
	_turns = TAU * randf_range(2.5, 4.0)
	_hop = randf_range(0.9, 1.3)
	position = from
	quaternion = Quaternion(_axis, _turns) * _end


func _process(delta: float) -> void:
	if not rolling:
		return
	_t += delta
	if _t < 0.0:
		return
	var k := clampf(_t / _dur, 0.0, 1.0)
	# out of the hand in the air, it lands at 0.16 s (of 1.2), bounces once more at 0.63 s and
	# settles, slowing down (tools/suoni_dadi.py puts the clacks there); the spin runs down to the face
	var glide := 1.0 - pow(1.0 - k, 2.2)
	var p := _from.lerp(_to, glide)
	var b := absf(cos(PI * 2.5 * pow(k, 0.8))) * _hop * pow(1.0 - k, 1.2)
	p.y = _to.y + b
	position = p
	var left := pow(1.0 - k, 2.4)
	quaternion = Quaternion(_axis, _turns * left) * _end
	if k >= 1.0:
		rolling = false
		position = _to
		quaternion = _end
		landed.emit(face)

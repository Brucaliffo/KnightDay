extends SubViewport
const ResFile = preload("res://scripts/res_file.gd")
## The tavern table seen from above, where "Il Giudizio del Custode" is played (village.gd): the
## painted table (assets/ui/dadi/tavolo.png, the knight's gauntlets at the bottom edge, the
## innkeeper's hands at the top) and six stone dice (dice_3d.gd), three per player.
## The camera looks straight down at the table: a picture parallel to it is not distorted, and the
## dice show a little of their sides away from the middle, as real ones seen from a chair.
## The faces come from the server: throw() only makes the dice land on them.

const Dice3D = preload("res://scripts/dice_3d.gd")

## The tables, one per tavern in turn (use_table): same layout, the knight's gauntlets at the bottom,
## the innkeeper's hands at the top and the bare middle where the dice land.
const TABLES := ["res://assets/ui/dadi/tavolo.png", "res://assets/ui/dadi/tavolo_2.png", "res://assets/ui/dadi/tavolo_3.png",
	"res://assets/ui/dadi/tavolo_4.png", "res://assets/ui/dadi/tavolo_5.png"]
## Per table: [my row, his row] (ROW, ROW_HIS of that painting), so the dice lie in the bare
## middle, clear of the fingertips (measured on screenshots of tools/prova_tavolo.tscn).
const ROWS := [[1.0, 0.75], [1.15, 0.55], [0.95, 0.75], [0.8, 0.5], [0.75, 0.85]]
const SOUND := "res://assets/audio/citta/dado_%d.ogg"
const SOUND_DB := -6.0
const HEIGHT := 10.0       # camera above the table
const FOV := 40.0
const DIE := 0.72          # die size, table units (the camera sees 7.3 units of height)
const SPREAD := 1.3        # between two dice of a row
const ROW := 1.0           # rows: mine below the middle, his above, in the bare wood between the hands
const ROW_HIS := 0.75      # his a little nearer the middle: his fingertips reach further in
const HAND := 2.9          # where a throw starts: from the hands at the edge of the table
const ROLL := 1.2          # s from the hand to still

var _dice: Array = []      # [row][j]: row 0 mine, 1 the innkeeper's
var _cam: Camera3D
var _sounds: Array = []
var _players: Array = []
var _table_mat: StandardMaterial3D
var _row := ROW
var _row_his := ROW_HIS
var _tables: Dictionary = {}   # path -> texture, loaded the first time


func _ready() -> void:
	size = Vector2i(1280, 720)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.035, 0.02)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	_cam = Camera3D.new()
	_cam.fov = FOV
	add_child(_cam)
	_cam.look_at_from_position(Vector3(0, HEIGHT, 0), Vector3.ZERO, Vector3.FORWARD)
	var lamp := DirectionalLight3D.new()   # the candle of the painting, top left
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = 0.75
	lamp.shadow_enabled = true
	lamp.shadow_opacity = 0.75
	add_child(lamp)
	lamp.look_at_from_position(Vector3(-4, 7, -3), Vector3.ZERO)
	var table := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var h := 2.0 * HEIGHT * tan(deg_to_rad(FOV * 0.5))
	plane.size = Vector2(h * float(size.x) / float(size.y), h)
	table.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.15, 0.08)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	table.material_override = m
	_table_mat = m
	add_child(table)
	use_table(0)
	for row in 2:
		var r: Array = []
		for j in 3:
			var d := Dice3D.new()
			d.scale = Vector3.ONE * DIE
			d.visible = false
			add_child(d)
			r.append(d)
		_dice.append(r)
	for i in range(1, 4):
		var path := SOUND % i
		if ResFile.exists(path):
			_sounds.append(ResFile.ogg(path))
	for i in 6:   # one per die, so three dice sound like three
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
		p.volume_db = SOUND_DB
		add_child(p)
		_players.append(p)


## The table of tavern `n` (its shop id): they take turns among the painted ones that exist.
func use_table(n: int) -> void:
	var have: Array = TABLES.filter(func(p: String) -> bool: return ResFile.exists(p))
	if have.is_empty():
		return
	var path: String = have[posmod(n, have.size())]
	if not _tables.has(path):
		_tables[path] = ImageTexture.create_from_image(ResFile.image(path))
	_table_mat.albedo_texture = _tables[path]
	var rows: Array = ROWS[TABLES.find(path)]
	_row = rows[0]
	_row_his = rows[1]
	_table_mat.albedo_color = Color.WHITE


## Where die j of `row` rests (row 0: mine).
func spot(row: int, j: int) -> Vector3:
	return Vector3((j - 1) * SPREAD, DIE * 0.5, _row if row == 0 else -_row_his)


## Throws the dice of `row` marked in `which` so that they land on `faces`, after `delay` s.
func throw(row: int, faces: Array, which: Array, delay := 0.0) -> void:
	var n := 0
	for j in 3:
		if j >= faces.size() or not bool(which[j]):
			continue
		var d = _dice[row][j]
		d.visible = true
		var side := 1.0 if row == 0 else -1.0
		var from := Vector3((j - 1) * 0.5 + randf_range(-0.4, 0.4), DIE * 0.5, HAND * side)
		var to: Vector3 = spot(row, j) + Vector3(randf_range(-0.18, 0.18), 0, randf_range(-0.18, 0.18))
		var wait := delay + n * 0.07
		d.roll_to(int(faces[j]), from, to, wait, ROLL)
		_clack(row * 3 + j, wait)
		n += 1


func _clack(i: int, wait: float) -> void:
	if _sounds.is_empty():
		return
	var p: AudioStreamPlayer = _players[i]
	p.stream = _sounds[randi() % _sounds.size()]
	p.pitch_scale = randf_range(0.94, 1.06)
	if wait <= 0.0:
		p.play()
	else:
		get_tree().create_timer(wait).timeout.connect(p.play)


## Puts the dice of a hand straight on the table, no throw (a hand seen again).
func place(row: int, faces: Array) -> void:
	for j in mini(3, faces.size()):
		var d = _dice[row][j]
		d.visible = true
		d.position = spot(row, j)
		d.show_face(int(faces[j]))


func clear() -> void:
	for r: Array in _dice:
		for d in r:
			d.visible = false
			d.rolling = false
			d.glow(0.0)


## Lights the dice of `row` marked in `which` with `k` (dice_3d.gd glow()), the others not.
func light(row: int, which: Array, k: float) -> void:
	for j in 3:
		_dice[row][j].glow(k if j < which.size() and bool(which[j]) else 0.0)


## A die still in the air or rolling.
func busy() -> bool:
	for r: Array in _dice:
		for d in r:
			if d.rolling:
				return true
	return false


## Where die j of `row` is on the picture (pixels of this viewport, which is the screen).
func on_screen(row: int, j: int) -> Vector2:
	return _cam.unproject_position(_dice[row][j].global_position)


## Half its size on the picture, for the marks drawn round it.
func radius() -> float:
	return DIE * 0.5 * float(size.y) / (2.0 * HEIGHT * tan(deg_to_rad(FOV * 0.5))) * 1.25

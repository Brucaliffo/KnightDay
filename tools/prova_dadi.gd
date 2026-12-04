extends Node3D
## Prototype of the 3D dice for the tavern game (scripts/dice_3d.gd). Run it on its own:
##     godot --path . tools/prova_dadi.tscn
## Space throws the dice that are not kept, each to a face drawn here (in the game: the server's);
## 1, 2, 3 keep or release a die (a kept die stays where it lies, lifted a little and lit).
## --shots DIR (after --): saves a picture mid-roll and one when they have landed, then quits.

const Dice3D = preload("res://scripts/dice_3d.gd")
const Ws = preload("res://scripts/world_sim.gd")

const SPOTS := [Vector3(-1.5, 0.5, 0.0), Vector3(0.0, 0.5, 0.2), Vector3(1.5, 0.5, -0.1)]

var _dice: Array = []
var _keep := [false, false, false]
var _label: Label
var _shots := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--shots")
	if i >= 0 and i + 1 < args.size():
		_shots = args[i + 1]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.05, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.46, 0.42)
	e.ambient_light_energy = 0.45
	env.environment = e
	add_child(env)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7.0, 3.4)   # high: the faces on top read, the sides less
	cam.fov = 40.0
	add_child(cam)
	cam.look_at(Vector3(0, 0, 0.1))
	var sun := DirectionalLight3D.new()   # the tavern lamp, warm, from the upper left
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	sun.look_at_from_position(Vector3(-3, 6, 3), Vector3.ZERO)
	var table := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 10)
	table.mesh = plane
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.14, 0.09)
	wood.roughness = 0.8
	table.material_override = wood
	add_child(table)
	for j in 3:
		var d := Dice3D.new()
		d.position = SPOTS[j]
		add_child(d)
		d.show_face(j)
		d.landed.connect(func(_f: int) -> void: _refresh())
		_dice.append(d)
	var ui := CanvasLayer.new()
	add_child(ui)
	_label = Label.new()
	_label.position = Vector2(24, 18)
	_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(_label)
	_refresh()
	if not _shots.is_empty():
		_throw()
		await get_tree().create_timer(0.45).timeout
		await _shot("mid_roll")
		await get_tree().create_timer(1.3).timeout
		await _shot("landed")
		_keep = [true, false, true]
		_throw()
		await get_tree().create_timer(1.6).timeout
		await _shot("second_throw")
		get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(name + ".png"))


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	match (ev as InputEventKey).keycode:
		KEY_SPACE:
			_throw()
		KEY_1, KEY_2, KEY_3:
			var j: int = (ev as InputEventKey).keycode - KEY_1
			if not _dice[j].rolling:
				_keep[j] = not _keep[j]
				_dice[j].position.y = SPOTS[j].y + (0.15 if _keep[j] else 0.0)
				_refresh()


## Every die not kept is thrown from the near edge, one after another, to its spot.
func _throw() -> void:
	var n := 0
	for j in 3:
		if _keep[j] or _dice[j].rolling:
			continue
		var f := randi_range(0, 5)
		var from := Vector3(SPOTS[j].x * 0.4 + randf_range(-0.6, 0.6), 0.5, 3.6)
		var to: Vector3 = SPOTS[j] + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))
		_dice[j].roll_to(f, from, to, n * 0.08)
		n += 1
	_refresh()


func _refresh() -> void:
	var names: Array = []
	for j in 3:
		var what: String = "..." if _dice[j].rolling else Ws.DICE_FACES[_dice[j].face]
		names.append("%d: %s%s" % [j + 1, what, " (tenuto)" if _keep[j] else ""])
	_label.text = "Spazio: lancia   1 2 3: tieni o lascia\n" + "   ".join(names)

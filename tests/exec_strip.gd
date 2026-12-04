extends SceneTree
## Visual check of the execution: blue cuts red down to his knees, then executes him.
## Saves a filmstrip of the pair with effects (head, blood) and the dark grade.
## Needs a window:  godot --path . -s tests/exec_strip.gd -- out.png

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const Effects = preload("res://scripts/effects.gd")
const DARK_GRADE := preload("res://scripts/dark_grade.gdshader")
const DT := 1.0 / 60.0
const EVERY := 5
const COLS := 8
const ROWS := 7
const CELL := Vector2i(420, 300)

var _sim: ArenaSim
var _views := {}
var _effects: Effects
var _root2d: Node2D


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "exec_strip.png"
	root.size = Vector2i(1280, 720)
	_root2d = Node2D.new()
	root.add_child(_root2d)
	var arena := ArenaView.new()
	_root2d.add_child(arena)
	arena.setup("foresta")
	var floor := Node2D.new()
	_root2d.add_child(floor)
	var world := Node2D.new()
	world.y_sort_enabled = true
	_root2d.add_child(world)
	_effects = Effects.new()
	_root2d.add_child(_effects)
	_effects.floor_layer = floor
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var grade := ColorRect.new()
	grade.size = Vector2(1280, 720)
	var mat := ShaderMaterial.new()
	mat.shader = DARK_GRADE
	grade.material = mat
	layer.add_child(grade)

	_sim = ArenaSim.new()
	var a := _sim.add_fighter(1, "A")
	var b := _sim.add_fighter(2, "B")
	a.x = 560.0
	b.x = 640.0
	a.z = 90.0
	b.z = 90.0
	b.hp = 25.0
	for id in [1, 2]:
		var v := SpriteKnightView.new()
		world.add_child(v)
		_views[id] = v
	await process_frame

	var sheet := Image.create(CELL.x * COLS, CELL.y * ROWS, false, Image.FORMAT_RGBA8)
	var frame := 0
	var cell := 0
	var atk := 0
	while cell < COLS * ROWS:
		# blue: one cut, then (once red kneels) the execution press
		if frame == 2:
			atk += 1
		if frame == 70:
			atk += 1
		a.apply_input(0.0, 0.0, false, false, atk, 0)
		var events := _sim.step(DT)
		for e: Dictionary in events:
			_handle(e)
		for id: int in _views:
			_views[id].apply(_dict(_sim.fighters[id]), DT)
		await process_frame
		if frame >= 20 and frame % EVERY == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var cx := int((a.x + b.x) * 0.5) - CELL.x / 2
			var cy := int(ArenaSim.floor_y(a.z)) - CELL.y + 40
			sheet.blit_rect(img, Rect2i(cx, cy, CELL.x, CELL.y), Vector2i((cell % COLS) * CELL.x, (cell / COLS) * CELL.y))
			cell += 1
		frame += 1
	sheet.save_png(out)
	print("saved ", out)
	quit()


func _dict(f: FighterSim) -> Dictionary:
	var arr := f.to_array()
	return {"x": arr[1], "z": arr[2], "facing": arr[3], "state": arr[4], "state_t": arr[5],
		"hp": arr[6], "color": arr[8], "attack": FighterSim.ATTACK_NAMES[arr[10]]}


## Same reactions as game.gd for the events that matter here.
func _handle(e: Dictionary) -> void:
	var z: float = e.get("z", 0.0)
	var ground := ArenaSim.floor_y(z)
	var dir: int = e.get("dir", 1)
	var body := Vector2(float(e.get("x", 0.0)), ground - 115.0)
	print(frame_label(), e["type"])
	match e["type"]:
		"hit", "downed":
			_effects.blood(body, dir, 36, ground)
			_views[int(e["target"])].flash()
		"executed":
			var v = _views[int(e["target"])]
			var neck: Vector2 = v.neck_global()
			_root2d.add_child(v.decapitate(_effects))
			_effects.fountain(neck, -dir, 1.6, ground)
			_effects.pool(Vector2(float(e["x"]), ground), 46.0)


func frame_label() -> String:
	return "[t=%.2f] " % _sim.time

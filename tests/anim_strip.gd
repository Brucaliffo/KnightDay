extends SceneTree
## Motion check: runs the real combat simulation for a few scripted actions and saves a
## filmstrip (one row per action, ~15 fps) of the blue knight.
## Needs a window:  godot --path . -s tests/anim_strip.gd -- out.png [monster]
## With a monster type (scripts/monsters.gd), the filmed fighter is that monster, and a last
## row shows it dying.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const DT := 1.0 / 60.0
const EVERY := 4            # capture every 4th frame
const FRAMES := 12          # frames per row
const CELL := Vector2i(190, 270)

# name, input for A each frame: [move_x, move_z, block, held, attack_press, dodge_press]
var SCENARIOS := [
	["guardia", func(_f: int) -> Array: return [0.0, 0.0, false, false, false, false]],
	["vittoria", func(_f: int) -> Array: return [0.0, 0.0, false, false, false, false, "celebrate"]],
	["camminata", func(_f: int) -> Array: return [1.0, 0.0, false, false, false, false]],
	["cammina e si ferma", func(f: int) -> Array: return [1.0 if f < 20 else 0.0, 0.0, false, false, false, false]],
	["indietro", func(_f: int) -> Array: return [-1.0, 0.0, false, false, false, false]],
	["profondita", func(_f: int) -> Array: return [0.0, 1.0, false, false, false, false]],
	["rovescio", func(f: int) -> Array: return [0.0, 0.0, false, false, f in [0, 30], false]],
	["combo 3", func(f: int) -> Array: return [0.0, 0.0, false, false, f in [0, 30, 50], false]],
	["affondo", func(f: int) -> Array: return [1.0 if f < 3 else 0.0, 0.0, false, false, f == 0, false]],
	["caricato", func(f: int) -> Array: return [0.0, 0.0, false, f < 42, f == 0, false]],
	["spallata", func(f: int) -> Array: return [0.0, 0.0, f < 6, false, f == 0, false]],
	["parata", func(f: int) -> Array: return [0.0, 0.0, f < 40, false, false, false]],
	["schivata", func(f: int) -> Array: return [-1.0, 0.0, false, false, false, f == 2]],
]

var _sim: ArenaSim
var _views := {}
var _seq := {"a": 0, "d": 0}
var _monster := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "anim_strip.png"
	_monster = args[1] if args.size() > 1 else ""
	if not _monster.is_empty():
		SCENARIOS = SCENARIOS.filter(func(r: Array) -> bool: return r[0] in ["guardia", "camminata", "rovescio", "caricato", "parata", "schivata"])
	root.size = Vector2i(1280, 720)
	var arena := ArenaView.new()
	root.add_child(arena)
	arena.setup("foresta")
	await process_frame
	var extra := 2 if not _monster.is_empty() else 1
	var sheet := Image.create(CELL.x * FRAMES, CELL.y * (SCENARIOS.size() + extra), false, Image.FORMAT_RGBA8)
	for row in SCENARIOS.size():
		await _run(SCENARIOS[row][1], sheet, row)
	await _run_hit(sheet, SCENARIOS.size())
	if not _monster.is_empty():
		await _run_death(sheet, SCENARIOS.size() + 1)
	sheet.save_png(out)
	print("saved ", out)
	quit()


func _setup(dummy_x: float) -> void:
	for v in _views.values():
		(v as Node).queue_free()
	_views.clear()
	_sim = ArenaSim.new()
	var a := _sim.add_fighter(1, "A")
	var b := _sim.add_fighter(2, "B")
	a.x = 420.0
	a.z = 90.0
	b.x = dummy_x
	b.z = 90.0
	_seq = {"a": 0, "d": 0}
	if not _monster.is_empty():
		a.kind = _monster
	for id in [1, 2]:
		var v: Node2D = SpriteKnightView.new() if SpriteKnightView.available() else KnightView.new()
		if id == 1 and not _monster.is_empty():
			v.set_monster(_monster)
		root.add_child(v)
		_views[id] = v
	await process_frame


func _frame_dict(f: FighterSim) -> Dictionary:
	var arr := f.to_array()
	return {"x": arr[1], "z": arr[2], "facing": arr[3], "state": arr[4], "state_t": arr[5],
		"hp": arr[6], "color": arr[8], "attack": FighterSim.ATTACK_NAMES[arr[10]]}


func _tick() -> void:
	_sim.step(DT)
	for id: int in _views:
		_views[id].apply(_frame_dict(_sim.fighters[id]), DT)


func _capture(sheet: Image, row: int, col: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var a: FighterSim = _sim.fighters[1]
	var cx := int(a.x) - CELL.x / 2 + 30
	var cy := int(ArenaSim.floor_y(a.z)) - CELL.y + 20
	sheet.blit_rect(img, Rect2i(cx, cy, CELL.x, CELL.y), Vector2i(col * CELL.x, row * CELL.y))


func _run(script: Callable, sheet: Image, row: int) -> void:
	await _setup(1100.0)
	if script.call(0).size() > 6:
		_views[1].celebrate(true)
	for f in FRAMES * EVERY:
		var i: Array = script.call(f)
		if i[4]:
			_seq["a"] += 1
		if i[5]:
			_seq["d"] += 1
		_sim.fighters[1].apply_input(i[0], i[1], i[2], i[3], _seq["a"], _seq["d"])
		_tick()
		await process_frame
		if f % EVERY == 0:
			await _capture(sheet, row, f / EVERY)


## The blue knight gets cut by the red one standing next to it.
func _run_hit(sheet: Image, row: int) -> void:
	await _setup(500.0)
	_sim.fighters[2].apply_input(0.0, 0.0, false, false, 1, 0)
	var flashed := false
	for f in FRAMES * EVERY:
		var ev := _sim.step(DT)
		for e: Dictionary in ev:
			if e["type"] == "hit" and not flashed:
				_views[1].flash()
				flashed = true
		for id: int in _views:
			_views[id].apply(_frame_dict(_sim.fighters[id]), DT)
		await process_frame
		if f % EVERY == 0:
			await _capture(sheet, row, f / EVERY)


## The monster takes a lethal blow and plays its death.
func _run_death(sheet: Image, row: int) -> void:
	await _setup(1100.0)
	_sim.fighters[1].enter(FighterSim.State.DEAD)
	for f in FRAMES * EVERY * 2:
		_tick()
		await process_frame
		if f % (EVERY * 2) == 0:
			await _capture(sheet, row, f / (EVERY * 2))

extends SceneTree
## Still of fighters side by side in an arena, at game scale (1280x720).
## godot --path . -s tests/arena_shot.gd -- out.png <location> <kind|knight> [<kind|knight> ...]
## Each fighter stands in guard, facing right, spaced along the floor.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const ArenaView = preload("res://scripts/arena_view.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	root.size = Vector2i(1280, 720)
	var arena := ArenaView.new()
	root.add_child(arena)
	arena.setup(args[1])
	var kinds := args.slice(2)
	var sim := ArenaSim.new()
	var views := {}
	for i in kinds.size():
		var f := sim.add_fighter(i + 1, "F%d" % i)
		f.x = 260.0 + i * 1000.0 / maxf(kinds.size(), 1)
		f.z = 90.0
		var v := SpriteKnightView.new()
		if kinds[i] != "knight":
			f.kind = kinds[i]
			v.set_monster(kinds[i], kinds.slice(0, i).count(kinds[i]))   # the second of a kind: a variant
		root.add_child(v)
		views[i + 1] = v
	await process_frame
	for n in 20:
		for id: int in views:
			var f: FighterSim = sim.fighters[id]
			f.facing = 1
			var arr := f.to_array()
			views[id].apply({"x": arr[1], "z": arr[2], "facing": 1, "state": arr[4], "state_t": arr[5],
				"hp": arr[6], "color": arr[8], "attack": "fendente"}, 1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()

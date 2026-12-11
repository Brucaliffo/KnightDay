extends SceneTree
## Stills of knights on the very edges of a painting's floor, seen from further back as every
## fight is (game.gd SWARM_ZOOM, SWARM_PIN_Y): five along the back edge (ArenaSim.back_z) from
## end to end of the wide floor, four along the front one in their gaps.
## godot --path . --audio-driver Dummy -s tests/zoom_edges.gd -- <out_dir> <location> [<location>...]
## Writes <out_dir>/<location with / as _>.png at 1280x720. Optional kinds after "--kinds":
## monsters standing in the middle of the front row instead of a knight.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const Game = preload("res://scripts/game.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var locs := args.slice(1)
	var kinds: Array = []
	var k := locs.find("--kinds")
	if k >= 0:
		kinds = locs.slice(k + 1)
		locs = locs.slice(0, k)
	root.size = Vector2i(1280, 720)
	for loc: String in locs:
		var stage := Node2D.new()
		root.add_child(stage)
		var arena := ArenaView.new()
		stage.add_child(arena)
		arena.setup(loc)
		var field := Node2D.new()
		stage.add_child(field)
		var z := Game.SWARM_ZOOM
		field.scale = Vector2(z, z)
		field.position = ArenaView.VIEW * 0.5 - Vector2(640.0, Game.SWARM_PIN_Y) * z
		var world := Node2D.new()
		world.y_sort_enabled = true
		field.add_child(world)
		arena.front_props.knights = world
		arena.front_drift.knights = world
		var span := Game.wide_floor_x()
		var back := ArenaSim.back_z(loc)
		var sim := ArenaSim.new()
		var spots := []
		for i in 5:   # the back row from end to end, the front row in its gaps
			spots.append(Vector2(lerpf(span.x, span.y, i / 4.0), back))
		for i in 4:
			spots.append(Vector2(lerpf(span.x, span.y, (i + 0.5) / 4.0), ArenaSim.Z_MAX))
		var views := {}
		var id := 0
		for s: Vector2 in spots:
			id += 1
			var f := FighterSim.new(id, "F%d" % id, id % 4, s.x, s.y)
			sim.fighters[id] = f
			var v := SpriteKnightView.new()
			var front_mid := s.y == ArenaSim.Z_MAX and s.x > 640.0 and s.x < 900.0
			if front_mid and not kinds.is_empty():
				f.kind = kinds[0]
				v.set_monster(kinds[0], 0)
			world.add_child(v)
			views[id] = v
		await process_frame
		for n in 20:
			for i: int in views:
				var f: FighterSim = sim.fighters[i]
				f.facing = 1 if f.x < 640.0 else -1
				var arr := f.to_array()
				views[i].apply({"x": arr[1], "z": arr[2], "facing": f.facing, "state": arr[4], "state_t": arr[5],
					"hp": arr[6], "color": arr[8], "attack": "fendente"}, 1.0 / 60.0)
			await process_frame
		await RenderingServer.frame_post_draw
		var path := out.path_join(loc.replace("/", "_") + ".png")
		root.get_texture().get_image().save_png(path)
		print("saved ", path)
		stage.queue_free()
		await process_frame
	quit()

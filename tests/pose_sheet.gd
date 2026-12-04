extends SceneTree
## Visual check: knights in each attack's key frames on the forest background, saved as a PNG.
## Needs a window (not --headless):  godot --path . -s tests/pose_sheet.gd -- out.png

const KnightView = preload("res://scripts/knight_view.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")

const S := FighterSim.State
# label, state, state_t, attack, block amount (0/1)
const POSES := [
	["fendente carica", S.WINDUP, 0.37, "fendente"],
	["fendente colpo", S.ACTIVE, 0.11, "fendente"],
	["rovescio carica", S.WINDUP, 0.21, "rovescio"],
	["rovescio colpo", S.ACTIVE, 0.09, "rovescio"],
	["affondo carica", S.WINDUP, 0.29, "affondo"],
	["affondo colpo", S.ACTIVE, 0.13, "affondo"],
	["caricato", S.CHARGE, 0.6, "fendente"],
	["pesante colpo", S.ACTIVE, 0.13, "pesante"],
	["spallata", S.ACTIVE, 0.06, "spallata"],
	["parata", S.BLOCK, 0.4, ""],
]


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "pose_sheet.png"
	root.size = Vector2i(1280, 720)
	var arena := ArenaView.new()
	root.add_child(arena)
	arena.setup("foresta")
	var views: Array = []
	for i in POSES.size():
		var v := KnightView.new()
		v.display_name = POSES[i][0]
		root.add_child(v)
		views.append(v)
	await process_frame  # let _ready() build the rigs
	for frame in 20:     # a few frames so blocking raises the shield and trails build up
		for i in POSES.size():
			var p: Array = POSES[i]
			(views[i] as KnightView).apply({"x": 100.0 + (i % 5) * 255.0, "z": 20.0 if i < 5 else 150.0,
				"facing": 1, "state": p[1], "state_t": p[2], "hp": 100.0,
				"color": i % 4, "attack": p[3]}, 1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()

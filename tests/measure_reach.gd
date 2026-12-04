extends SceneTree
## Measures how far each monster's blow reaches on its art, for monsters.gd "hit".
## Needs a window:  godot --path . -s tests/measure_reach.gd [-- troll orco ...]
## Each fighter is drawn alone at the hit frame of its attack (and of the knight's for reference);
## the columns it covers above the floor (no shadow) give how far its weapon sticks out in front.
##   "arte": the weapon tip from its position plus the knight's back, "sim": the game's reach now.
## The knight's own blows land when the tip is about at the other's position (tip 99, reach 105):
## a monster's "hit" is its tip + 10, i.e. the RAW value printed + 10.
const ArenaView = preload("res://scripts/arena_view.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const X := 400.0

func _shot() -> Image:
	for n in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _extent(kind: String, state: int, attack: String, bg: Image) -> Array:
	var v := SpriteKnightView.new()
	if not kind.is_empty():
		v.set_monster(kind)
	root.add_child(v)
	await process_frame
	for n in 4:
		v.apply({"x": X, "z": 90.0, "facing": 1, "state": state, "state_t": 0.0,
			"hp": 100.0, "color": 0, "attack": attack}, 1.0 / 60.0)
		await process_frame
	var img: Image = await _shot()
	if OS.get_environment("SAVE_SHOT") != "":
		img.save_png("%s/shot_%s_%s.png" % [OS.get_environment("SAVE_SHOT"), kind if kind != "" else "knight", attack])
	var lo := 9999
	var hi := -9999
	for x in range(0, 1280):
		var c := 0
		for y in range(0, int(ArenaSim.floor_y(90.0)) - 30, 2):   # above the feet: no shadow
			if not img.get_pixel(x, y).is_equal_approx(bg.get_pixel(x, y)):
				c += 1
		if c >= 3:
			lo = mini(lo, x)
			hi = maxi(hi, x)
	v.queue_free()
	await process_frame
	return [lo - int(X), hi - int(X)]

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var arena := ArenaView.new()
	root.add_child(arena)
	arena.setup("foresta")
	var bg: Image = await _shot()
	var k: Array = await _extent("", FighterSim.State.IDLE, "fendente", bg)
	var kb := -float(k[0])
	print("knight back %d front %d" % [kb, k[1]])
	for atk: String in ["fendente", "affondo", "pesante"]:
		var ke: Array = await _extent("", FighterSim.State.ACTIVE, atk, bg)
		print("KNIGHT %s: arte %d sim %d" % [atk, float(ke[1]) + kb, FighterSim.ATTACKS[atk]["reach"]])
	for kind: String in (OS.get_cmdline_user_args() if not OS.get_cmdline_user_args().is_empty() else Monsters.TYPES.keys()):
		var info: Dictionary = Monsters.info(kind)
		var extra := float(info["body"]) - FighterSim.BODY_RADIUS + float(info.get("reach", 0.0))
		var out := kind
		var atks: Array = info["attacks"].duplicate()
		atks.append("pesante")
		for atk: String in atks:
			var e: Array = await _extent(kind, FighterSim.State.ACTIVE, atk, bg)
			var vis := float(e[1]) + kb
			var sim := float(FighterSim.ATTACKS[atk]["reach"]) + extra
			print("RAW ", kind, " ", atk, " ", e[1])
			out += "  %s: arte %d sim %d (%+d)" % [atk, vis, sim, sim - vis]
		print(out)
	quit()

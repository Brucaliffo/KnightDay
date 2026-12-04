extends SceneTree
## Measures monsters as the arena draws them and prints "body" and "shift" for monsters.gd.
## Needs a window:  godot --path . -s tests/measure_body.gd -- mantide annegato ...
## Each fighter is drawn alone in guard at a known position; the columns it covers (body
## rows only, thin weapons ignored) give how far it sticks out in front and behind.
##   shift: moves the sprite so it covers as much in front as behind its position
##   body:  so that monster and knight standing body to body just touch (the knight's
##          front is measured too); FIT < 1 lets rags and arms overlap a little.

const ArenaView = preload("res://scripts/arena_view.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")
const FIT := 0.95
const X := 640.0


func _shot() -> Image:
	for n in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## Screen columns (relative to X) covered by a fighter facing `face`: [min, max].
func _extent(kind: String, face: int, bg: Image) -> Array:
	var v := SpriteKnightView.new()
	if not kind.is_empty():
		v.set_monster(kind)
	root.add_child(v)
	await process_frame
	for n in 3:
		v.apply({"x": X, "z": 90.0, "facing": face, "state": FighterSim.State.IDLE, "state_t": 0.0,
			"hp": 100.0, "color": 0, "attack": "fendente"}, 1.0 / 60.0)
		await process_frame
	var img: Image = await _shot()
	var lo := 9999
	var hi := -9999
	for x in range(0, 1280):
		var c := 0
		for y in range(300, 640, 4):
			if not img.get_pixel(x, y).is_equal_approx(bg.get_pixel(x, y)):
				c += 1
		if c >= 8:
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
	var knight: Array = await _extent("", 1, bg)
	var knight_front := float(knight[1])
	print("knight: %d .. %d (front %d)" % [knight[0], knight[1], knight_front])
	for kind: String in OS.get_cmdline_user_args():
		var e: Array = await _extent(kind, 1, bg)
		var front := float(e[1])
		var back := -float(e[0])
		var shift := float(Monsters.info(kind).get("shift", 0.0)) + (front - back) / 2.0
		var half := (front + back) / 2.0
		var body := (knight_front + half) * FIT - FighterSim.BODY_RADIUS
		print('%s: front %d back %d -> "body": %.1f, "shift": %.1f' % [kind, front, back, round(body), round(shift)])
	quit()

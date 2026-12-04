extends Node
## The tavern table of the dice game (scripts/dadi_tavolo.gd) on its own: both hands thrown, then
## a second throw of some dice. godot --path . tools/prova_tavolo.tscn [-- --shots DIR]
## Space: a new hand; R: throws again my first and third die; T: the next table.
## --table N: starts on table N.

const DadiTavolo = preload("res://scripts/dadi_tavolo.gd")

var _t: DadiTavolo
var _table := 0


func _ready() -> void:
	_t = DadiTavolo.new()
	add_child(_t)
	var view := TextureRect.new()
	view.texture = _t.get_texture()
	add_child(view)
	var args := OS.get_cmdline_user_args()
	var i := args.find("--shots")
	var k := args.find("--table")
	if k >= 0 and k + 1 < args.size():
		_table = int(args[k + 1])
	_t.use_table(_table)
	_hand()
	if i >= 0 and i + 1 < args.size():
		var dir := args[i + 1]
		await get_tree().create_timer(0.5).timeout
		await _shot(dir, "tavolo_lancio")
		await get_tree().create_timer(1.5).timeout
		await _shot(dir, "tavolo_fermi")
		_t.throw(0, [5, 4, 2], [true, false, true])
		_t.throw(1, [1, 3, 3], [false, true, false], 0.3)
		await get_tree().create_timer(2.0).timeout
		await _shot(dir, "tavolo_rilancio")
		get_tree().quit()


func _hand() -> void:
	_t.clear()
	_t.throw(0, [randi_range(0, 5), randi_range(0, 5), randi_range(0, 5)], [true, true, true])
	_t.throw(1, [randi_range(0, 5), randi_range(0, 5), randi_range(0, 5)], [true, true, true], 0.35)


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if (ev as InputEventKey).keycode == KEY_SPACE:
			_hand()
		elif (ev as InputEventKey).keycode == KEY_T:
			_table += 1
			_t.use_table(_table)
		elif (ev as InputEventKey).keycode == KEY_R:
			_t.throw(0, [randi_range(0, 5), 0, randi_range(0, 5)], [true, false, true])

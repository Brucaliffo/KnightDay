extends Node2D
## The Red Dragon on the map (WorldSim._step_dragon): high in the sky over the knights, its shadow
## sliding on the ground below it. The shadow is where it takes a knight (WorldSim.DRAGON_REACH): who
## is under it, outside a castle or an outpost, is snatched into a fight. While it is only heard, a
## red mark on the edge of the screen shows where it will come from.
## The server sends where it is now and where it flies (world.gd receive_dragon); between updates it
## is moved on at its speed. Poses: assets/map/fauna/drago_<pose>.png, seen from above heading right
## (tools/arte/mostri/drago/mappa.py), turned toward where it flies.

const ResFile = preload("res://scripts/res_file.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const DIR := "res://assets/map/fauna/"
const POSES := ["drago_planata", "drago_ali_su", "drago_ali_giu", "drago_ruggito"]
const SCALE := 1.15               # 512 px pictures: a wingspan of about 450 map units
const HIGH := 380.0               # drawn this far above its shadow
const BEAT := 1.6                 # wing beats per second while it flaps
const SHADOW := Color(0, 0, 0, 0.45)
const ROAR := "res://assets/characters/monsters/drago/suoni/ruggito.ogg"
const MARK := Color(0.95, 0.22, 0.12)

var view: Node2D                  # world_view.gd
var _tex: Dictionary = {}
var _shadow: Node2D
var _t := 0.0
var _roar_left := 0.0             # seconds of the roaring pose left
var _player: AudioStreamPlayer = null


func _ready() -> void:
	for n: String in POSES:
		if not ResFile.exists(DIR + n + ".png"):
			push_warning("map_dragon: missing %s%s.png" % [DIR, n])
			return
		_tex[n] = ImageTexture.create_from_image(ResFile.image(DIR + n + ".png"))
	z_index = 6                   # in the sky, over castles, towns and names (markers are z 5)
	_shadow = Node2D.new()
	_shadow.z_index = -1
	_shadow.draw.connect(_draw_shadow)
	view.add_child(_shadow)
	var roar_sound: AudioStream = ResFile.ogg(ROAR) if ResFile.exists(ROAR) else null
	if roar_sound != null:
		_player = AudioStreamPlayer.new()
		_player.stream = roar_sound
		_player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(_player)


## The roar everyone hears when it is coming or takes someone (world.gd receive_dragon_news).
func roar() -> void:
	_roar_left = 1.4
	if _player != null:
		_player.play()


## Where it is now on the ground and where it heads ([] while it is away or only heard).
func ground() -> Array:
	var d: Dictionary = view.world.dragon if view.world != null else {}
	if d.is_empty() or not bool(d.get("on", false)):
		return []
	var to: Vector2 = d["to"]
	var at: Vector2 = d["pos"]
	var dir := (to - at).normalized()
	var moved := WorldSim.DRAGON_SPEED * maxf(0.0, float(view.world._now()) - float(view.world.dragon_at))
	return [at + dir * minf(moved, at.distance_to(to)), dir]


func _process(delta: float) -> void:
	if _tex.is_empty():
		return
	_t += delta
	_roar_left = maxf(0.0, _roar_left - delta)
	queue_redraw()
	_shadow.queue_redraw()


func _pose() -> String:
	if _roar_left > 0.0:
		return "drago_ruggito"
	var cycle := fmod(_t, 4.0)
	if cycle > 2.0:   # two seconds of slow beats, two of gliding
		return "drago_planata"
	return ["drago_ali_su", "drago_planata", "drago_ali_giu", "drago_planata"][int(cycle * BEAT * 4.0) % 4]


func _sprite(c: CanvasItem, at: Vector2, angle: float, k: float, col: Color) -> void:
	var tex: Texture2D = _tex[_pose()]
	c.draw_set_transform(at, angle, Vector2(k, k))
	c.draw_texture(tex, -tex.get_size() * 0.5, col)


func _draw() -> void:
	var g := ground()
	if not g.is_empty():
		_sprite(self, (g[0] as Vector2) - Vector2(0, HIGH), (g[1] as Vector2).angle(), SCALE, Color.WHITE)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var d: Dictionary = view.world.dragon if view.world != null else {}
	if d.is_empty():
		return
	# Only heard: a red mark on the edge of the screen, toward where it comes from, pulsing.
	var vr := _view_rect().grow(-70.0)
	var from: Vector2 = d["pos"]
	var c := vr.get_center()
	var dir := (from - c).normalized()
	var t := INF
	if absf(dir.x) > 0.001:
		t = minf(t, (vr.size.x * 0.5) / absf(dir.x))
	if absf(dir.y) > 0.001:
		t = minf(t, (vr.size.y * 0.5) / absf(dir.y))
	var at := c + dir * t
	var k: float = 1.0 / float(view._camera.zoom.x)
	var pulse := 0.6 + 0.4 * sin(_t * 7.0)
	draw_set_transform(at, dir.angle(), Vector2(k, k))
	draw_colored_polygon(PackedVector2Array([Vector2(26, 0), Vector2(-14, -20), Vector2(-6, 0), Vector2(-14, 20)]),
		Color(MARK, pulse))
	draw_circle(Vector2(-30, 0), 12.0, Color(MARK, pulse * 0.8))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shadow() -> void:
	var g := ground()
	if g.is_empty():
		return
	_sprite(_shadow, g[0], (g[1] as Vector2).angle(), SCALE * 0.92, SHADOW)
	_shadow.draw_set_transform_matrix(Transform2D.IDENTITY)


func _view_rect() -> Rect2:
	var cam: Camera2D = view._camera
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)

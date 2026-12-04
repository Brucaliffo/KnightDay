extends Node2D
## The dragon's breath in the arena (monsters.gd "fire"): a jet of flames drawn additively (black is
## nothing, the flames light what is behind them) from its mouth, while its clip says the mouth pours
## fire (sprite_knight_view.gd fire_now: the "fire" frames and "mouth" points of attacco_forte, which
## is its finisher too, monsters.gd "exec_clip", art_src/mostri/drago). A child of the monster's drawing (its _flip), so it turns and
## scales with it: the clip faces right, the jet goes right and down at the clip's "fire_angle".
## In its finisher the jet is aimed at the knight on his knees, wherever he is (view.fire_victim),
## and stretched to reach him.
## Frames: assets/characters/monsters/drago/_fuoco (Kling "fuoco" on black, jet from the middle of the
## left edge), not one of the monster's clips (the underscore keeps the set loader off it).

const ResFile = preload("res://scripts/res_file.gd")
const SOLID := preload("res://scripts/fire_solid.gdshader")
const LIGHT := 0.7                 # the additive glow over the solid flames
const DIR := "res://assets/characters/monsters/drago/_fuoco/"
const FPS := 12.0
const ORIGIN := Vector2(0, 180)    # where the jet starts in a frame (640x360)
const FADE := 0.12                 # seconds to flare up
const FADE_OUT := 0.08             # and to die down, following the mouth
const BURST := 0.55                # where the jet bursts, a share of its frame's width (aimed there)
const AIM_MIN := 0.0               # the aimed jet stays between straight ahead
const AIM_MAX := 1.2               # and steeply down (radians)

static var _shared: Array[Texture2D] = []


## The jet's frames, loaded once (burning_body.gd draws its flames with them too).
static func frames() -> Array[Texture2D]:
	if not _shared.is_empty() or not ResFile.exists(DIR + "anim.json"):
		return _shared
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "anim.json"))
	for i in int(meta["frames"]):
		var img := ResFile.image(DIR + "%03d.png" % i)
		if img != null:
			_shared.append(ImageTexture.create_from_image(img))
	return _shared

var view: Node2D                   # sprite_knight_view.gd
var _frames: Array[Texture2D] = []
var _t := 0.0
var _glow := 0.0                   # 0..1: how much of the jet shows
var _light: Node2D


func _ready() -> void:
	_frames = frames()
	# Two layers: the flames solid (they cover a bright sky too: additive alone went see-through
	# there), and over them their light, added.
	var solid := ShaderMaterial.new()
	solid.shader = SOLID
	material = solid
	_light = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.draw.connect(_draw_light)
	add_child(_light)
	z_index = 5                    # over the knight it burns


## Is the jet showing now (for the sounds and the light of the fire)?
func burning() -> bool:
	return _glow > 0.05


func _process(delta: float) -> void:
	if _frames.is_empty() or view == null:
		return
	var f: Dictionary = view.fire_now()
	_glow = move_toward(_glow, 1.0 if not f.is_empty() else 0.0, delta / (FADE if not f.is_empty() else FADE_OUT))
	if f.is_empty() and _glow <= 0.0:
		_t = 0.0
		visible = false
		return
	visible = true
	_t += delta
	if f.is_empty():
		f = view.mouth_now()   # dying down: it stays at the mouth as the head moves on
	if not f.is_empty():
		position = f["at"]
		rotation = f["angle"]
		scale = Vector2.ONE * float(f["size"])
		_aim()
	queue_redraw()   # every frame: it flickers and flares up (drawn once, it stayed faint and still)


## In the finisher: toward the middle of the kneeling knight, long enough to burst on him.
func _aim() -> void:
	var v: Node2D = view.fire_victim
	if v == null or not is_instance_valid(v) or view.finish_time() < 0.0:
		return
	var body: Vector2 = v.global_position.lerp(v.neck_global(), 0.5) if v.has_method("neck_global") else v.global_position
	var to: Vector2 = get_parent().to_local(body) - position
	rotation = clampf(to.angle(), AIM_MIN, AIM_MAX)
	scale = Vector2.ONE * clampf(to.length() / (640.0 * BURST), 0.5, 2.2)
	queue_redraw()


func _draw() -> void:
	if _frames.is_empty():
		return
	draw_texture(_frame(), -ORIGIN, Color(1, 1, 1, _glow))
	_light.queue_redraw()


func _draw_light() -> void:
	if not _frames.is_empty():
		_light.draw_texture(_frame(), -ORIGIN, Color(1, 1, 1, _glow * LIGHT))


func _frame() -> Texture2D:
	return _frames[int(_t * FPS) % _frames.size()]

extends Node2D
## A knight burning in the dragon's finisher (sprite_knight_view.gd burn): tongues of flame on his
## body and smoke rising from it while he gets up flailing, falls and lies there smouldering, still
## half alight. The flames are the dragon's jet frames (arena_fire.gd) turned upward and made small,
## drawn additively; the smoke is soft grey puffs. A child of the knight's drawing (its _flip), so x
## is forward and he stands `tall` high above y = 0. The view plays the clips on the same clock
## (RISE, FLAIL, KNEEL, then his collapse).

const ArenaFire = preload("res://scripts/arena_fire.gd")

const RISE := 0.35          # seconds to jump up from his knees as he catches fire
const FLAIL := 1.6          # flailing on his feet
const KNEEL := 0.4          # back down to his knees
const FALL := 1.1           # face down to the ground (the collapse clip, sped up)
const DOWN := RISE + FLAIL + KNEEL
const SMOULDER := 6.0       # after the fall the flames die down to small ones over this long
const LEFT := 0.3           # how much of the fire is left on the body then
const OUT := 40.0           # gone out by then (seconds from the start)
const FPS := 14.0
const TONGUE := 0.3         # a flame's height at full blaze, share of his height
const BLAZE_FROM := 330.0   # the billowing end of a jet frame (x from here to 640): a tongue of fire
const SMOKE := Color(0.16, 0.14, 0.13)
# Where the flames sit on him standing and lying face down ([x, y] in his heights, y up).
const UPRIGHT := [[0.08, 0.22], [0.12, 0.5], [0.03, 0.68], [0.1, 0.86], [0.0, 0.38]]
const LYING := [[-0.35, 0.06], [-0.05, 0.08], [0.25, 0.08], [0.55, 0.07], [0.1, 0.1]]

var tall := 300.0
var _t := 0.0
var _frames: Array[Texture2D] = []
var _flames: Node2D           # their light, added
var _solid: Node2D            # the flames themselves
var _smoke: Array = []      # {"p", "v", "r", "life", "max"}
var _puff := 0.0
var _soft: Texture2D        # a soft round puff


static func _puff_texture() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _ready() -> void:
	_frames = ArenaFire.frames()
	_soft = _puff_texture()
	# The flames solid (they show on a bright floor too), then their light added over them.
	_solid = Node2D.new()
	var solid := ShaderMaterial.new()
	solid.shader = ArenaFire.SOLID
	_solid.material = solid
	_solid.draw.connect(func() -> void: _paint(_solid, 1.0))
	add_child(_solid)
	_flames = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flames.material = mat
	_flames.draw.connect(func() -> void: _paint(_flames, ArenaFire.LIGHT))
	add_child(_flames)


## 0 standing (or kneeling: the flames are on him either way), 1 lying on the ground.
func _lying() -> float:
	return clampf((_t - DOWN) / (FALL * 0.7), 0.0, 1.0)


## How fierce the fire is now, 1 at full blaze.
func _blaze() -> float:
	var after := _t - DOWN - FALL
	if after <= 0.0:
		return minf(1.0, 0.4 + _t / RISE * 0.6)
	if after < SMOULDER:
		return lerpf(1.0, LEFT, after / SMOULDER)
	return LEFT * clampf((OUT - _t) / (OUT - DOWN - FALL - SMOULDER), 0.0, 1.0)


func _spot(i: int) -> Vector2:
	var up: Array = UPRIGHT[i]
	var low: Array = LYING[i]
	var kneel := 0.65 if _t > RISE + FLAIL or _t < RISE * 0.5 else 1.0   # on his knees he is shorter
	var a := Vector2(float(up[0]), float(up[1]) * kneel)
	var b := Vector2(float(low[0]), float(low[1]))
	var p := a.lerp(b, _lying())
	return Vector2(p.x * tall, -p.y * tall)


func _process(delta: float) -> void:
	_t += delta
	var blaze := _blaze()
	# Smoke: thick while he burns, a thin trail while he smoulders.
	_puff += delta * (16.0 * blaze + 2.0) * (1.0 if _t < OUT + 4.0 else 0.0)
	while _puff >= 1.0:
		_puff -= 1.0
		var p := _spot(randi() % UPRIGHT.size()) + Vector2(randf_range(-10, 10), -tall * 0.05)
		var life := randf_range(1.8, 3.0)
		_smoke.append({"p": p, "v": Vector2(randf_range(-14, 22), -randf_range(50, 90)),
			"r": randf_range(7.0, 12.0), "life": life, "max": life})
	var keep: Array = []
	for s: Dictionary in _smoke:
		s["life"] = float(s["life"]) - delta
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
		s["r"] = float(s["r"]) + delta * 16.0
		if float(s["life"]) > 0.0:
			keep.append(s)
	_smoke = keep
	if _t > OUT + 8.0 and _smoke.is_empty():
		queue_free()
		return
	queue_redraw()
	_flames.queue_redraw()
	_solid.queue_redraw()


func _draw() -> void:
	for s: Dictionary in _smoke:
		var k := float(s["life"]) / float(s["max"])
		var r: float = float(s["r"]) * 1.6
		draw_texture_rect(_soft, Rect2(s["p"] - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(SMOKE, 0.45 * k * minf(1.0, (1.0 - k) * 6.0)))


func _paint(c: CanvasItem, light: float) -> void:
	var blaze := _blaze()
	if _frames.is_empty() or blaze <= 0.01:
		return
	var n := _frames.size()
	for i in UPRIGHT.size():
		var at := _spot(i)
		# Each tongue flickers on its own: its own frame, height and sway.
		var flick := 0.8 + 0.2 * sin(_t * (9.0 + i * 1.7) + i * 2.1)
		var h := tall * TONGUE * (0.35 + 0.65 * blaze) * flick * (0.75 if i == 4 else 1.0)
		var len := 640.0 - BLAZE_FROM
		var k := h / len
		var sway := sin(_t * (5.0 + i) + i) * 0.12
		c.draw_set_transform(at, -PI * 0.5 + sway, Vector2(k, k * 0.8))
		var tex := _frames[(int(_t * FPS) + i * 5) % n]
		# Only the billowing end of the jet, its base on the body, rising.
		c.draw_texture_rect_region(tex, Rect2(Vector2(-len * 0.1, -180.0), Vector2(len, 360.0)),
			Rect2(BLAZE_FROM, 0.0, len, 360.0), Color(1, 1, 1, minf(1.0, blaze * 1.3) * light))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

extends PointLight2D
## A torch, brazier or lit window painted in a scene, made a real light: it lights the
## characters passing near it (only them: the painting is already lit) and flickers.

const MASK := 2            # light_mask bit of what torches light (the characters)
const HEIGHT := 160.0      # how high above the ground: higher lights the front more

var base_energy := 1.0
var _t := 0.0
var _phase := 0.0

static var _tex: Texture2D = null


static func make(color: Color, radius: float, energy := 1.6) -> PointLight2D:
	var l := (load("res://scripts/fire_light.gd") as GDScript).new() as PointLight2D
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 256
		gt.height = 256
		_tex = gt
	l.texture = _tex
	l.texture_scale = radius / 128.0
	l.color = color
	l.energy = energy
	l.set("base_energy", energy)
	l.range_item_cull_mask = MASK
	l.height = HEIGHT
	l.blend_mode = Light2D.BLEND_MODE_ADD
	return l


func _ready() -> void:
	_phase = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta
	var f := 0.82 + 0.1 * sin(_t * 7.3 + _phase) + 0.08 * sin(_t * 17.1 + _phase * 2.0)
	energy = base_energy * f

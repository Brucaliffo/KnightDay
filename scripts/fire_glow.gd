extends Node2D
## The light a painted fire throws on the room round it (arena_view.gd, PAINTING "fuoco" "luce"):
## a warm pool added over the painting at each fire, wavering as a flame does, so the walls and floor
## near it brighten and dim with it.

var _pools: Array = []   # [Sprite2D, phase, base alpha, time to next jump, target, current]
var _t := 0.0
var _flame: ShaderMaterial = null   # the painted flames of this layer (fuoco.gdshader), flickering with the light

static var _tex: Texture2D = null


## `points`: [position, reach] for each flame (a bare position reaches `radius`).
func setup(points: Array, radius: float, strength: float, color: Color, flame: ShaderMaterial = null) -> void:
	_flame = flame
	if _flame != null:
		_flame.set_shader_parameter("by_glow", true)
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		g.add_point(0.7, Color(1, 1, 1, 0.15))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 256
		gt.height = 256
		_tex = gt
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var i := 0
	for e: Variant in points:
		var p: Vector2 = e[0] if e is Array else e
		var reach := radius * (float(e[1]) if e is Array else 1.0)
		var s := Sprite2D.new()
		s.texture = _tex
		s.material = add
		s.position = p
		s.scale = Vector2(reach / 128.0, reach / 128.0 * 0.8)
		s.modulate = Color(color.r, color.g, color.b, strength)
		add_child(s)
		_pools.append([s, float(i) * 2.3 + 0.7, strength, 0.0, 0.0, 0.0])
		i += 1


func _process(delta: float) -> void:
	_t += delta
	var sum := 0.0
	for p: Array in _pools:
		# A flame's flicker is ragged, not a beat: every few hundredths of a second it jumps to a new
		# random brightness and the light chases it quickly, over a small slow drift.
		p[3] = float(p[3]) - delta
		if float(p[3]) <= 0.0:
			p[3] = randf_range(0.04, 0.13)
			p[4] = randf_range(-1.0, 1.0) + (randf_range(-1.6, -0.8) if randf() < 0.06 else 0.0)
		p[5] = lerpf(float(p[5]), float(p[4]), 1.0 - exp(-delta * 18.0))
		var f := float(p[5]) + 0.25 * sin(_t * 0.7 + float(p[1]))
		var s: Sprite2D = p[0]
		s.modulate.a = float(p[2]) * clampf(1.0 + 0.16 * f, 0.6, 1.3)
		s.offset = Vector2(0.0, -1.0 * f)
		# Dimmer, it goes a little redder.
		s.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.85, 0.7), clampf(-f * 0.3, 0.0, 1.0))
		sum += f
	if _flame != null and not _pools.is_empty():
		_flame.set_shader_parameter("flicker", sum / float(_pools.size()))

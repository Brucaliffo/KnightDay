extends RefCounted
## The weather seen up close (docs/design/clima.md), shared by the arena (game.gd) and the town
## square (village.gd): the glass over the screen (screen_weather.gdshader: drops, sand, mist, frost,
## and the heat trembling over the ruins) and the breath that smokes in the cold of the mountains.
## The map has its own (world_view.gd), at map scale.

const GLASS_SHADER := preload("res://scripts/screen_weather.gdshader")
const WeatherSound = preload("res://scripts/weather_sound.gd")
const GLASS_PARAM := {"palude": "rain", "rovine": "sand", "foresta": "fog", "monti": "frost"}
const SPARED := 0.55        # how much of it a knight of that land sees (the weather does nothing to him)
const HEAT := 1.0           # the air trembling over the ruins in a sandstorm (screen_weather "heat")
const FADE := 3.0           # seconds for it to come on
## Who breathes smoke in the cold: knights ("") and these monsters (not the stone guardian).
const BREATHERS := ["", "orco", "troll"]
## Where the mouth is in a figure's frame (share of its width, from its back, and of its height).
const MOUTH := {"": Vector2(0.66, 0.19), "orco": Vector2(0.7, 0.14), "troll": Vector2(0.72, 0.17)}
const BREATH_EVERY := Vector2(1.7, 2.6)   # seconds between two breaths (random in between)
const BREATH_TIRED := 0.5                 # out of breath: this much quicker


## The land under foul weather as this player knows it (world.gd "me"), "" if none.
static func foul(world: Node) -> String:
	if world == null or not (world.get("me") is Dictionary):
		return ""
	var w: Dictionary = world.me.get("weather", {})
	return str(w.get("zone", "")) if bool(w.get("on", false)) else ""


## How much of it this player sees: all of it if it weakens him, less if it is his own land.
static func strength(world: Node) -> float:
	return 1.0 if world != null and bool(world.me.get("weather_hits", false)) else SPARED


## The glass over everything drawn before it in `parent` (a CanvasLayer or a Control on top):
## `outdoors` false keeps only what is in the air (heat), not what falls from the sky. Returns the
## rect (null if there is nothing to show); it fades in by itself.
static func add_glass(parent: Node, zone: String, amount: float, outdoors: bool, with_heat := true) -> ColorRect:
	var params := {}
	if outdoors and GLASS_PARAM.has(zone):
		params[GLASS_PARAM[zone]] = amount
	if zone == "rovine" and with_heat:
		params["heat"] = HEAT * amount
	if params.is_empty():
		return null
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	parent.add_child(copy)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.size = Vector2(1280, 720)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = GLASS_SHADER
	rect.material = mat
	parent.add_child(rect)
	if params.has("frost"):
		WeatherSound.frost(parent, amount)   # the glass icing over, heard once
	var tw := rect.create_tween()
	for k: String in params:
		mat.set_shader_parameter(k, 0.0)
		tw.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter(k, v), 0.0, float(params[k]), FADE)
	return rect


## One breath of smoke from a mouth at `at`, blown toward `dir` (+1 right, -1 left); `size` 1 for a
## knight, more for a big monster. The puff frees itself.
static func breath(parent: Node, at: Vector2, dir: float, size: float = 1.0) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = 50
	p.one_shot = true
	p.explosiveness = 0.55
	p.amount = 14
	p.lifetime = 1.4
	p.direction = Vector2(dir, -0.25).normalized()
	p.spread = 16.0
	p.initial_velocity_min = 26.0 * size
	p.initial_velocity_max = 52.0 * size
	p.damping_min = 18.0
	p.damping_max = 30.0
	p.gravity = Vector2(0, -9.0)
	p.texture = _puff()
	p.scale_amount_min = 0.9 * size
	p.scale_amount_max = 1.4 * size
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.97, 1.0, 0.0))
	ramp.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	ramp.add_point(0.1, Color(0.95, 0.97, 1.0, 0.6))
	ramp.add_point(0.5, Color(0.92, 0.95, 1.0, 0.3))
	p.color_ramp = ramp
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Seconds until the next breath (quicker when out of breath: stamina 0..1).
static func next_breath(stamina: float = 1.0) -> float:
	return randf_range(BREATH_EVERY.x, BREATH_EVERY.y) * lerpf(BREATH_TIRED, 1.0, clampf(stamina, 0.0, 1.0))


static var _puff_tex: Texture2D = null


static func _puff() -> Texture2D:
	if _puff_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
				img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0.0, 1.0 - d), 1.8)))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex

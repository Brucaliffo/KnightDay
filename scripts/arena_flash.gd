extends Node
## Lightning far off in an arena painting (arena_air.gd PAINTING, "lampi"): now and then the depth of
## the painting lights up, as when a bolt falls somewhere behind the trees, and its thunder follows.
## In the sky (cielo.gdshader) it lights up inside a cloud, somewhere in cfg "dove" (a Rect2 in the
## sky's UV): a far bolt only there, a near one over the whole sky too.
## As the weather's lightning (weather_sound.gd): one soft glow, never a flicker (it must be safe to
## look at), at least FLASH_GAP seconds apart; a near one brighter with the crash right after it, a
## far one dimmer with the rumble later. The far layers light most, the nearer ones less, the floor
## hardly. Layers with a shader (wind, sky) take it as their "flash" uniform, the others in their
## modulate.

const WeatherSound = preload("res://scripts/weather_sound.gd")
const ResFile = preload("res://scripts/res_file.gd")
const FLASH_TINT := Vector3(0.9, 0.95, 1.1)   # a cold white
## [brightness, the thunder, when its crash comes in the file (s)], near and far.
const NEAR := [0.8, WeatherSound.THUNDER_NEAR, 0.3]
const FAR := [0.35, WeatherSound.THUNDER_FAR, 1.3]

var _layers: Array = []    # [Sprite2D, strength, sky?]
var _where := Rect2(0.35, 0.05, 0.6, 0.3)
var _near := false
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _next := 0.0
var _start := -100.0
var _power := 0.0
var _every := Vector2(8.0, 18.0)
var _thunder: AudioStreamPlayer
var _sound_at := -1.0      # when to start the thunder, and from where in it
var _sound_from := 0.0


## layers: [[Sprite2D, strength 0..1, sky? (cielo.gdshader)], ...]; cfg: "every" [min, max] seconds
## between flashes, "dove" where in the sky they light (Rect2, UV).
func setup(layers: Array, cfg: Dictionary, seed_value: int) -> void:
	_layers = layers
	_rng.seed = seed_value
	var e: Array = cfg.get("every", [8.0, 18.0])
	_where = cfg.get("dove", _where)
	_every = Vector2(maxf(float(e[0]), WeatherSound.FLASH_GAP), maxf(float(e[1]), WeatherSound.FLASH_GAP))
	_next = _rng.randf_range(2.0, 5.0)
	_thunder = AudioStreamPlayer.new()
	_thunder.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	add_child(_thunder)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _next:
		_strike(_rng.randf() < WeatherSound.NEAR_CHANCE)
		_next = _t + _rng.randf_range(_every.x, _every.y)
	if _sound_at >= 0.0 and _t >= _sound_at:
		_sound_at = -1.0
		_thunder.play(_sound_from)
	var k := _glow(_t - _start) * _power
	for l: Array in _layers:
		var s: Sprite2D = l[0]
		var v := k * float(l[1])
		if not (l.size() > 2 and bool(l[2])) and not _near:
			v *= 0.4   # a far bolt lights the clouds, hardly the land
		if s.material is ShaderMaterial:
			(s.material as ShaderMaterial).set_shader_parameter("flash", v)
		else:
			s.self_modulate = Color(1.0 + v * FLASH_TINT.x, 1.0 + v * FLASH_TINT.y, 1.0 + v * FLASH_TINT.z)


## A bolt: the glow now, its thunder when the sound gets here (lined up on the crash in the file).
func _strike(near: bool) -> void:
	var kind: Array = NEAR if near else FAR
	var delay: Vector2 = (WeatherSound.FLASH_NEAR if near else WeatherSound.FLASH_FAR)[1]
	_start = _t
	_near = near
	var at := _where.position + Vector2(_rng.randf(), _rng.randf()) * _where.size
	for l: Array in _layers:
		var s: Sprite2D = l[0]
		if l.size() > 2 and bool(l[2]) and s.material is ShaderMaterial:
			(s.material as ShaderMaterial).set_shader_parameter("flash_at", at)
			(s.material as ShaderMaterial).set_shader_parameter("flash_wide", 0.45 if near else 0.0)
	_power = float(kind[0]) * _rng.randf_range(0.8, 1.0)
	var path := str(kind[1])
	var stream: AudioStream = ResFile.ogg(path) if ResFile.exists(path) else null   # as weather_sound.gd
	if stream == null:
		return
	_thunder.stream = stream
	_thunder.volume_db = WeatherSound.THUNDER_DB - (0.0 if near else 3.0)
	var lead := _rng.randf_range(delay.x, delay.y) - float(kind[2])   # from the flash to starting the file
	_sound_at = _t + maxf(lead, 0.0)
	_sound_from = maxf(-lead, 0.0)


## How bright, `a` seconds after it struck: one soft rise and a slow fade, no flicker.
func _glow(a: float) -> float:
	if a < 0.0:
		return 0.0
	if a < WeatherSound.FLASH_RISE:
		var u := a / WeatherSound.FLASH_RISE
		return u * u * (3.0 - 2.0 * u)
	var f := clampf((a - WeatherSound.FLASH_RISE) / WeatherSound.FLASH_FALL, 0.0, 1.0)
	return (1.0 - f) * (1.0 - f)

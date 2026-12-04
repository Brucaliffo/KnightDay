extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
## Il teatro di sagome (docs/piano_lore.md): a fake 3D made of flat painted pictures. Every layer
## sits at a depth z in front of a pinhole camera (cam: x, y on the focal plane, z the dolly); a
## layer is drawn at FOCAL / (z - cam.z) times its size, so far pictures barely move while near ones
## sweep across and grow until they leave the frame. On top: living lights (glows that flicker),
## light shafts, mist, embers and dust, the figures' own animations, and the last pass
## (theatre_post.gdshader): grade, paper, grain, vignette, flash and fade. Text lines fade in over it.
## A scene extends this script and writes its shots in _run() with the helpers below.

signal finished

const SIZE := Vector2(1280, 720)
const FOCAL := 1000.0
const POST_SHADER := preload("res://scripts/theatre_post.gdshader")
const SPRITES := "res://assets/characters/knight_sprites/"
const PAPER := Color("efe1c2")
const VOICE := Color("f3d79a")
const POST_DEFAULTS := {"time": 0.0, "fade": 1.0, "flash": 0.0, "flash_color": Vector3(1.0, 0.86, 0.62),
	"grade": Vector3.ONE, "grade_amount": 0.0, "exposure": 1.0, "saturation": 0.88, "contrast": 1.08,
	"vignette": 0.85, "grain": 0.05, "paper": 0.07}

## Slows (>1) or speeds up the whole show: waits, camera moves, fades and lines all scale by it.
var pace := 1.0
var cam := Vector3.ZERO
var _layers: Array[Dictionary] = []      # {node, z, scale, pos}, drawn in the order added
var _lights: Array[Dictionary] = []      # {node, flicker, speed, phase}
var _stage: Node2D
var _post: ShaderMaterial
var _text: Label
var _say_tw: Tween
var _music: AudioStreamPlayer
var _beds := {}                          # looping sounds by name (rain, fire, the room)
var _t := 0.0
var _cam_tween: Tween
var _bounds := {}                        # the picture the camera must not see past (picture(bounds = true))
var _soft_shader: Shader
var _tex_cache := {}
var _ahead := {}          # path -> Image already read by load_ahead()
var _ahead_task := -1
var _ahead_paths := []
var _ahead_imgs := []
var _radial_tex: Texture2D
var _add_mat: CanvasItemMaterial


func _ready() -> void:
	_stage = Node2D.new()
	add_child(_stage)
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	var rect := ColorRect.new()
	rect.size = SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = POST_SHADER
	rect.material = _post
	# Every parameter set once, so tweens find them (an unset one is not a property yet).
	for k in POST_DEFAULTS:
		_post.set_shader_parameter(k, POST_DEFAULTS[k])
	top.add_child(rect)
	var words := CanvasLayer.new()
	words.layer = 11
	add_child(words)
	_text = Label.new()
	_text.position = Vector2(140, 586)
	_text.size = Vector2(1000, 100)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 30)
	_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_text.add_theme_constant_override("outline_size", 10)
	_text.modulate.a = 0.0
	words.add_child(_text)
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_start.call_deferred()


func _start() -> void:
	await _run()
	finished.emit()


## The scene's shots, overridden.
func _run() -> void:
	pass


func _process(delta: float) -> void:
	_t += delta
	_post.set_shader_parameter("time", _t)
	_keep_in_bounds()
	for l in _layers:
		var n: Node2D = l["node"]
		var d: float = float(l["z"]) - cam.z
		if d < 30.0:
			n.visible = false
			continue
		var s := FOCAL / d
		n.visible = s < 9.0
		n.position = SIZE * 0.5 + (Vector2(l["pos"]) - Vector2(cam.x, cam.y)) * s
		n.scale = Vector2.ONE * s * float(l["scale"])
	for g in _lights:
		var sp: CanvasItem = g["node"]
		if not is_instance_valid(sp):
			continue
		var k: float = _t * float(g["speed"]) + float(g["phase"])
		var wob := 0.5 * sin(k) + 0.3 * sin(k * 2.3 + 1.7) + 0.2 * sin(k * 5.1 + 0.4)
		sp.self_modulate.a = 1.0 - float(g["flicker"]) * (0.5 + 0.5 * wob)


## Keeps the camera where the bounding picture still fills the screen (a safety net: move() and
## cut_to() already aim inside it, so the camera never stops against the edge).
func _keep_in_bounds() -> void:
	cam = bounded(cam)


## The nearest camera position, at the same depth, from which the bounding picture fills the screen.
func bounded(v: Vector3) -> Vector3:
	if _bounds.is_empty():
		return v
	var d: float = float(_bounds["z"]) - v.z
	if d <= 30.0:
		return v
	var s := FOCAL / d
	var half: Vector2 = Vector2(_bounds["size"]) * 0.5 * float(_bounds["scale"])
	var room := (half - SIZE * 0.5 / s).max(Vector2.ZERO)
	var c: Vector2 = _bounds["pos"]
	return Vector3(clampf(v.x, c.x - room.x, c.x + room.x), clampf(v.y, c.y - room.y, c.y + room.y), v.z)


# --- Shots -------------------------------------------------------------------------------------

## Empties the stage for a new shot.
func clear() -> void:
	for c in _stage.get_children():
		c.queue_free()
	_layers.clear()
	_lights.clear()
	_bounds = {}
	if _cam_tween != null:
		_cam_tween.kill()   # the last shot's camera move must not run into this one
	cam = Vector3.ZERO


func wait(sec: float) -> void:
	await get_tree().create_timer(sec * pace).timeout


## A layer at depth z: its children are placed in its own pixels, `scale` world units each, around
## `pos` (world units). Later layers are drawn in front of earlier ones: add them far to near.
func layer(z: float, scale := 1.0, pos := Vector2.ZERO) -> Node2D:
	var n := Node2D.new()
	_stage.add_child(n)
	_layers.append({"node": n, "z": z, "scale": scale, "pos": pos})
	return n


## A painted picture filling the screen (times `cover`) at depth z, as seen from cam.z 0 (so a shot
## that starts closer starts already inside the picture).
## Its layer's pixels are the picture's pixels, (0, 0) at its centre.
## bounds: the camera is held where this picture fills the screen.
func picture(path: String, z: float, cover := 1.1, pos := Vector2.ZERO, bounds := false) -> Node2D:
	var tex := texture(path)
	var s0 := FOCAL / z
	var base := cover * maxf(SIZE.x / tex.get_width(), SIZE.y / tex.get_height()) / s0
	var n := layer(z, base, pos)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.name = "Picture"
	n.add_child(sp)
	if bounds:
		_bounds = _layers[-1].duplicate()
		_bounds["size"] = tex.get_size()
	return n


## A cut-out picture (assets/prologo/...) standing with its bottom centre at `at`, `height` tall in the
## parent's pixels. flip: mirrored.
func cutout(parent: Node2D, path: String, at: Vector2, height: float, flip := false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = texture(path)
	sp.centered = false
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height())
	sp.flip_h = flip
	sp.position = at
	sp.scale = Vector2.ONE * height / sp.texture.get_height()
	parent.add_child(sp)
	return sp


## Another picture in the same cut-out (a new pose): same scale, bottom centre in place.
func swap(sp: Sprite2D, path: String) -> void:
	sp.texture = texture(path)
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height())


## A cut-out that breathes: a slow swell from its feet, `amount` of its height.
func breathe(sp: Node2D, amount := 0.008, period := 3.6) -> void:
	var base := sp.scale
	var tw := sp.create_tween().set_loops()
	tw.tween_property(sp, "scale", Vector2(base.x * (1.0 + amount * 0.4), base.y * (1.0 + amount)), period * 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sp, "scale", base, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Out of focus: the picture drawn from its smaller copies (lod 0 sharp, 2-3 soft).
func soften(item: CanvasItem, lod: float) -> void:
	if _soft_shader == null:
		_soft_shader = Shader.new()
		_soft_shader.code = """shader_type canvas_item;
uniform float lod = 0.0;
void fragment() {
	COLOR = textureLod(TEXTURE, UV, lod) * COLOR;
}"""
	var m := ShaderMaterial.new()
	m.shader = _soft_shader
	m.set_shader_parameter("lod", lod)
	item.material = m


## Rain: streaks falling through `rect` (parent's pixels), `speed` pixels a second, slanted by `slant`.
func rain(parent: Node2D, rect: Rect2, amount: int, speed: float, length: float, color: Color, slant := 0.12) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = rect.size.y / speed
	p.preprocess = p.lifetime
	p.local_coords = true
	p.position = Vector2(rect.get_center().x, rect.position.y)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(rect.size.x * 0.5, 4.0)
	p.direction = Vector2(slant, 1.0)
	p.spread = 2.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.85
	p.initial_velocity_max = speed
	p.particle_flag_align_y = true
	p.texture = _image_tex("streak", 4, 64, func(u: float, v: float) -> Color:
		return Color(1, 1, 1, sin(PI * u) * sin(PI * v)))
	p.scale_amount_min = length / 64.0 * 0.6
	p.scale_amount_max = length / 64.0
	p.color = color
	p.material = _add_mat
	parent.add_child(p)
	return p


## A flash of lightning: the screen goes cold white for a moment, twice.
func lightning() -> void:
	set_post("flash_color", Vector3(0.75, 0.82, 1.0))
	var tw := create_tween()
	tw.tween_property(_post, "shader_parameter/flash", 0.55, 0.05)
	tw.tween_property(_post, "shader_parameter/flash", 0.05, 0.12)
	tw.tween_property(_post, "shader_parameter/flash", 0.4, 0.05)
	tw.tween_property(_post, "shader_parameter/flash", 0.0, 0.6)
	tw.tween_callback(set_post.bind("flash_color", Vector3(1.0, 0.86, 0.62)))


## Moves the camera to `to` in `dur` seconds, easing in and out.
func move(to: Vector3, dur: float) -> Tween:
	if _cam_tween != null:
		_cam_tween.kill()
	_cam_tween = create_tween()
	_cam_tween.tween_property(self, "cam", bounded(to), dur * pace).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _cam_tween


## A soft cut: a breath of darkness, the camera placed at `from` (and `then` called, to change a pose
## out of sight), light again while it drifts slowly to `to` in `dur` seconds.
func cut_to(from: Vector3, to: Vector3, dur: float, then := Callable(), dark := 0.45) -> void:
	post("fade", 1.0, dark)
	await wait(dark)
	cam = bounded(from)
	if then.is_valid():
		then.call()
	move(to, dur)
	post("fade", 0.0, dark)


## Tweens one of theatre_post.gdshader's parameters.
func post(param: String, value: Variant, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(_post, "shader_parameter/" + param, value, dur * pace).set_trans(Tween.TRANS_SINE)
	return tw


func set_post(param: String, value: Variant) -> void:
	_post.set_shader_parameter(param, value)


## A line of text: fades in, stays, fades out. voice: the Custode speaking.
func say(line: String, dur: float, voice := false, color := Color(0, 0, 0, 0)) -> void:
	_text.text = line
	_text.add_theme_color_override("font_color", color if color.a > 0.0 else (VOICE if voice else PAPER))
	if _say_tw != null:
		_say_tw.kill()   # a new line replaces the one on screen
	_say_tw = create_tween()
	_say_tw.tween_property(_text, "modulate:a", 1.0, 0.7)
	_say_tw.tween_interval(maxf(0.0, dur * pace - 1.4))
	_say_tw.tween_property(_text, "modulate:a", 0.0, 0.7)


## The line on screen fades out now (cut short).
func unsay(dur := 0.4) -> void:
	if _say_tw != null:
		_say_tw.kill()
	_say_tw = create_tween()
	_say_tw.tween_property(_text, "modulate:a", 0.0, dur)


## A title in the middle of the screen, large, fading in and out.
func title(line: String, dur: float) -> void:
	var l := Label.new()
	l.text = line
	l.position = Vector2(0, 300)
	l.size = Vector2(SIZE.x, 120)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 72)
	l.add_theme_color_override("font_color", VOICE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 14)
	l.modulate.a = 0.0
	_text.get_parent().add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 1.2)
	tw.tween_interval(maxf(0.0, dur - 2.4))
	tw.tween_property(l, "modulate:a", 0.0, 1.2)
	tw.tween_callback(l.queue_free)


## A logo picture in the middle of the black screen, `width` pixels wide: it fades in while growing
## very slowly, stays, and fades out.
func logo(path: String, dur: float, width := 760.0, at := SIZE * 0.5) -> void:
	var sp := Sprite2D.new()
	sp.texture = texture(path)
	sp.position = at
	var k := width / sp.texture.get_width()
	sp.scale = Vector2.ONE * k * 0.96
	sp.modulate.a = 0.0
	_text.get_parent().add_child(sp)
	var grow := sp.create_tween()
	grow.tween_property(sp, "scale", Vector2.ONE * k, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var tw := sp.create_tween()
	tw.tween_property(sp, "modulate:a", 1.0, 1.4)
	tw.tween_interval(maxf(0.0, dur - 2.6))
	tw.tween_property(sp, "modulate:a", 0.0, 1.2)
	tw.tween_callback(sp.queue_free)


## A laugh: the cut-out bounces a few times on its feet.
func laugh(sp: Node2D, times := 4, height := 10.0) -> void:
	var y := sp.position.y
	var tw := sp.create_tween()
	for i in times:
		tw.tween_property(sp, "position:y", y - height, 0.11).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "position:y", y, 0.13).set_trans(Tween.TRANS_SINE)


func music(path: String, db := -8.0) -> void:
	if _music == null:
		_music = AudioStreamPlayer.new()
		add_child(_music)
	var file := ProjectSettings.globalize_path(path)
	_music.stream = AudioStreamMP3.load_from_file(file) if path.ends_with(".mp3") \
		else ResFile.ogg(file)
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", db, 3.0)


## Seconds of music still to play (0 when none is playing).
func music_left() -> float:
	if _music == null or not _music.playing:
		return 0.0
	return _music.stream.get_length() - _music.get_playback_position()


func music_out(dur: float) -> void:
	if _music != null:
		create_tween().tween_property(_music, "volume_db", -60.0, dur)


# --- Sounds -----------------------------------------------------------------------------------

## A looping sound under the scene (rain, fire, the murmur of the room), brought to `db` in `dur`
## seconds. The first call starts it from silence; later calls with the same name only change its
## level (the path can then be ""). -60 dB is silent.
func bed(name: String, path: String, db: float, dur := 2.0) -> void:
	var p: AudioStreamPlayer = _beds.get(name)
	if p == null:
		if not ResFile.exists(path):
			return
		var s := ResFile.ogg(ProjectSettings.globalize_path(path))
		if s == null:
			return
		s.loop = true
		p = AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		_beds[name] = p
		p.play()
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()   # a new level replaces the one still on its way
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, maxf(0.05, dur * pace))
	p.set_meta("tween", tw)
	tw.finished.connect(p.remove_meta.bind("tween"))


## A sound played once (a door, thunder, a tankard), then thrown away.
func sfx(path: String, db := 0.0, pitch := 1.0) -> void:
	if not ResFile.exists(path):
		return
	var s := ResFile.ogg(ProjectSettings.globalize_path(path))
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# --- Lights, air, figures ----------------------------------------------------------------------

## A glow (additive) at `at` in the parent's pixels. flicker: how much of it the flame takes away.
## Tween its modulate to dim it; the flicker works on self_modulate.
func glow(parent: Node2D, at: Vector2, radius: float, color: Color, flicker := 0.0, speed := 3.0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _radial()
	sp.material = _add_mat
	sp.position = at
	sp.scale = Vector2.ONE * radius / 128.0
	sp.modulate = color
	parent.add_child(sp)
	_lights.append({"node": sp, "flicker": flicker, "speed": speed, "phase": randf() * TAU})
	return sp


## A soft beam of light from `from`, `length` long, tilted by `angle` (radians, 0 straight down,
## positive leaning left), additive.
func shaft(parent: Node2D, from: Vector2, angle: float, length: float, width: float, color: Color) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _image_tex("shaft", 64, 256, func(u: float, v: float) -> Color:
		var a := pow(sin(PI * u), 2.0) * pow(1.0 - v, 1.3) * smoothstep(0.0, 0.08, v)
		return Color(1, 1, 1, a))
	sp.material = _add_mat
	sp.centered = false
	sp.offset = Vector2(-32, 0)
	sp.position = from
	sp.rotation = angle
	sp.scale = Vector2(width / 64.0, length / 256.0)
	sp.modulate = color
	parent.add_child(sp)
	_lights.append({"node": sp, "flicker": 0.25, "speed": 0.6, "phase": randf() * TAU})
	return sp


## A dark out-of-focus pillar for the near planes: soft edges, near black.
func pillar(parent: Node2D, at: Vector2, height: float, width: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _image_tex("pillar", 96, 512, func(u: float, v: float) -> Color:
		var w := 0.36 if v > 0.12 else 0.46   # a wider capital at the top
		var a := smoothstep(0.5 - w - 0.12, 0.5 - w + 0.05, u) * (1.0 - smoothstep(0.5 + w - 0.05, 0.5 + w + 0.12, u))
		var lit := 0.03 + 0.03 * smoothstep(0.7, 0.2, absf(u - 0.38) * 2.0)
		return Color(lit * 1.2, lit, lit * 0.8, a))
	sp.position = at
	sp.scale = Vector2(width / 96.0, height / 512.0)
	parent.add_child(sp)
	return sp


## A band of mist, `size` in the parent's pixels, drifting `drift` pixels a second.
func mist(parent: Node2D, at: Vector2, size: Vector2, color: Color, drift: float, seed := 1) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _mist_tex(seed)
	sp.position = at
	sp.scale = size / Vector2(512, 192)
	sp.modulate = color
	parent.add_child(sp)
	if drift != 0.0:
		var tw := sp.create_tween().set_loops()
		tw.tween_property(sp, "position:x", at.x + drift * 30.0, 30.0)
		tw.tween_property(sp, "position:x", at.x, 30.0)
	return sp


## Embers, dust or snow: `amount` motes born in `rect` (parent's pixels), rising at `rise` pixels a
## second (negative: falling), `size` pixels across, fading in and out over `life` seconds.
func motes(parent: Node2D, rect: Rect2, amount: int, color: Color, rise: float, size: float, life := 5.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = true
	p.position = rect.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.direction = Vector2(0.15, -1.0 if rise >= 0.0 else 1.0)
	p.spread = 30.0
	p.gravity = Vector2(absf(rise) * 0.05, 0.0)
	p.initial_velocity_min = absf(rise) * 0.4
	p.initial_velocity_max = absf(rise)
	p.texture = _radial()
	p.scale_amount_min = size * 0.4 / 256.0
	p.scale_amount_max = size / 256.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	g.colors = PackedColorArray([Color(color, 0.0), color, Color(color, color.a * 0.6), Color(color, 0.0)])
	p.color_ramp = g
	p.material = _add_mat
	parent.add_child(p)
	return p


## A figure from assets/characters/knight_sprites: `anims` are folder names, each with its
## anim.json (fps, anchor, stride). Feet at `at`, `height` the stored frame's height on screen in
## the parent's pixels. play_figure() switches animation and keeps the feet in place.
func figure(parent: Node2D, anims: Array, at: Vector2, height: float) -> AnimatedSprite2D:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var meta := {}
	for a in anims:
		var dir: String = SPRITES + str(a) + "/"
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "anim.json"))
		sf.add_animation(a)
		sf.set_animation_speed(a, float(info.get("fps", 24.0)))
		sf.set_animation_loop(a, true)
		for i in int(info["frames"]):
			sf.add_frame(a, texture(dir + "%03d.png" % i))
		meta[a] = info
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = sf
	sp.centered = false
	sp.set_meta("anims", meta)
	sp.position = at
	var h: float = float((meta[anims[0]] as Dictionary)["size"][1])
	sp.scale = Vector2.ONE * height / h
	parent.add_child(sp)
	play_figure(sp, anims[0])
	return sp


func play_figure(sp: AnimatedSprite2D, anim: String) -> void:
	var info: Dictionary = (sp.get_meta("anims") as Dictionary)[anim]
	sp.offset = -Vector2(float(info["anchor"][0]), float(info["anchor"][1]))
	sp.play(anim)


## How far a figure's walk carries it each second, in the parent's pixels.
func walk_speed(sp: AnimatedSprite2D, anim: String) -> float:
	var info: Dictionary = (sp.get_meta("anims") as Dictionary)[anim]
	return float(info.get("stride", 200.0)) / (float(info["frames"]) / float(info.get("fps", 24.0))) * sp.scale.x


## A soft shadow under a figure's feet.
func shadow(parent: Node2D, at: Vector2, width: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _radial()
	sp.position = at
	sp.scale = Vector2(width / 256.0, width * 0.16 / 256.0)
	sp.modulate = Color(0, 0, 0, 0.55)
	parent.add_child(sp)
	return sp


## A line drawn bit by bit along `points` (a Catmull-Rom curve through them) in `dur` seconds, with a
## glow at its tip: a road being written on a map.
func ink_route(parent: Node2D, points: PackedVector2Array, width: float, color: Color, dur: float, tip: Color) -> Line2D:
	var curve := Curve2D.new()
	for i in points.size():
		var p := points[i]
		var prev := points[maxi(i - 1, 0)]
		var next := points[mini(i + 1, points.size() - 1)]
		var t := (next - prev) * 0.25
		curve.add_point(p, -t, t)
	var path := curve.tessellate_even_length(5, 3.0)
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true
	parent.add_child(line)
	var head := glow(parent, path[0], width * 9.0, tip, 0.3, 9.0)
	var draw := func(k: float) -> void:
		var n := clampi(int(k * float(path.size() - 1)) + 1, 1, path.size())
		line.points = path.slice(0, n)
		head.position = path[n - 1]
	var tw := create_tween()
	tw.tween_method(draw, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(head, "modulate:a", 0.0, 0.8)
	return line


# --- Textures ----------------------------------------------------------------------------------

func texture(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		var img: Image = _ahead.get(path)
		if img == null:
			img = ResFile.image(ProjectSettings.globalize_path(path))
			img.generate_mipmaps()
		_tex_cache[path] = ImageTexture.create_from_image(img)
		_ahead.erase(path)
	return _tex_cache[path]


## Reads pictures off the main thread (decoding and mipmaps are the slow part, ~60 ms each for a
## 2560x1440 PNG), e.g. while a film plays. warm_up() waits for them and then only uploads them.
func load_ahead(paths: Array) -> void:
	_ahead_paths = paths.duplicate()
	_ahead_imgs = []
	_ahead_imgs.resize(_ahead_paths.size())   # each task writes its own slot: never resized meanwhile
	var list := _ahead_paths
	var out := _ahead_imgs
	_ahead_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var img := ResFile.image(ProjectSettings.globalize_path(str(list[i])))
		if img != null:
			img.generate_mipmaps()
		out[i] = img, list.size())


## Leaving early (Esc, closing the game): the reading threads must still be waited for.
func _exit_tree() -> void:
	if _ahead_task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_ahead_task)
		_ahead_task = -1


func _ahead_ready() -> void:
	if _ahead_task < 0:
		return
	while not WorkerThreadPool.is_group_task_completed(_ahead_task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(_ahead_task)
	_ahead_task = -1
	for i in _ahead_paths.size():
		if _ahead_imgs[i] != null:
			_ahead[str(_ahead_paths[i])] = _ahead_imgs[i]
	_ahead_paths = []
	_ahead_imgs = []


## The mist's picture for a seed, made once (it is drawn pixel by pixel: slow).
func _mist_tex(seed: int) -> Texture2D:
	var k := "mist%d" % seed
	if not _tex_cache.has(k):
		var noise := FastNoiseLite.new()
		noise.seed = seed
		noise.frequency = 0.012
		noise.fractal_octaves = 4
		var src := noise.get_seamless_image(512, 192)
		var img := Image.create(512, 192, false, Image.FORMAT_RGBA8)
		for y in 192:
			var fade := sin(PI * float(y) / 191.0)
			for x in 512:
				var n := src.get_pixel(x, y).r
				var edge := smoothstep(0.0, 0.15, float(x) / 511.0) * smoothstep(1.0, 0.85, float(x) / 511.0)
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.35, 0.8, n) * fade * edge))
		_tex_cache[k] = ImageTexture.create_from_image(img)
	return _tex_cache[k]


## Loads every picture a scene will use and draws each once, nearly invisible, behind the black of
## the opening: switching shots later costs nothing (a 4K picture takes a good tenth of a second
## to load and send to the graphics card). mists: the mist seeds the scene uses.
func warm_up(paths: Array, mists: Array = []) -> void:
	await _ahead_ready()
	var holder := Node2D.new()
	add_child(holder)
	for p in paths:
		var sp := Sprite2D.new()
		sp.texture = texture(str(p))
		sp.scale = Vector2.ONE * 0.01
		sp.modulate.a = 0.004
		holder.add_child(sp)
		await get_tree().process_frame
	for m in mists:
		_mist_tex(int(m))
	_radial()
	await get_tree().process_frame
	await get_tree().process_frame
	holder.queue_free()


func _radial() -> Texture2D:
	if _radial_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 256
		t.height = 256
		_radial_tex = t
	return _radial_tex


func _image_tex(key: String, w: int, h: int, f: Callable) -> Texture2D:
	if not _tex_cache.has(key):
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				img.set_pixel(x, y, f.call((float(x) + 0.5) / float(w), (float(y) + 0.5) / float(h)))
		_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]

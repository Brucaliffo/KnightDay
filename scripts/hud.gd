extends Control
const ResFile = preload("res://scripts/res_file.gd")
## HUD drawn by hand: my house seal with my health and stamina as brush strokes (top left), a bar over everyone else's head, the "get ready" countdown, a cloth ribbon for the
## round and the end of the fight (high up, above the heads, never over a finisher), control hints.

const Lingua = preload("res://scripts/lingua.gd")
const Controls = preload("res://scripts/controls.gd")
const CastellanoTesti = preload("res://scripts/castellano_testi.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const Ink = preload("res://scripts/ink.gd")
const Ribbon = preload("res://scripts/ribbon.gd")

var frame: Dictionary = {}    # id -> fields Dictionary
var roster: Dictionary = {}   # id -> name
var my_id: int = 0
var banner: String = ""
## The Castellano's lesson (game.gd lesson_line): his line, what to press, when it came.
var lesson_text := ""
var lesson_hint := ""   # the step id (castellano_testi.gd HINTS); "" none
var lesson_since := 0.0
const LESSON_SHOWN := 9.0
var lag_ms: int = 0
var pad := false                   # the help line shows the pad's buttons (game.gd sets it)
## Seconds left of the "get ready" countdown; below zero it shows go_text for a moment,
## -INF when there is none.
var countdown: float = -INF
var ready_text: String = "Preparati al tuo destino"
const SCROLL_FILE := "res://assets/ui/cartiglio.png"   # the countdown's parchment
var _scroll: StyleBoxTexture = null
var go_text: String = "Dimostra il tuo valore!"
const GO_TIME := 1.3
## End of the fight: {"win", "title", "sub"}; empty while it goes on.
var _result: Dictionary = {}
var _result_t: float = 0.0

## My health and stamina: my house's wax seal at the top left and two painted brush strokes
## out of it, red over ochre (scripts/pennellata.gdshader; art from tools/hud_pennellate.py).
## Everyone else fighting: a thin bar over the head, where game.gd says the head is (heads).
const PENNELLATA := preload("res://scripts/pennellata.gdshader")
const HUD_ART := "res://assets/ui/hud/"
const SEALS := ["malaspina", "de_ferrai", "valdieri", "roccabruna"]   # by house (WorldSim.HOUSES; a knight's colour is his house)
const SEAL_AT := Vector2(12, 8)
const SEAL_SIZE := 78.0
const HP_STROKE := Vector2(300, 27)
const ST_STROKE := Vector2(262, 12)
const HP_COLOR := Color("b3302c")
const INK_RED := Color("8e1a14")      # the drops off the red stroke
const TRAIL_HOLD := 0.45          # seconds before the trail starts to drain
const TRAIL_SPEED := 0.6          # of a full bar per second
var _trail: Dictionary = {}       # id -> [ratio shown by the trail, seconds since the blow]
var _seal: TextureRect = null
var _hp_stroke: TextureRect = null
var _st_stroke: TextureRect = null
var _seal_house := -1
## What the strokes show, eased towards the truth: [health, stamina].
var _shown := [-1.0, -1.0]
var _flash := 0.0
var _fresh := 0.0
var _pulse_t := 0.0
## Ink drops flying off the red stroke's tip after a blow: [position, velocity, seconds left, radius].
var _drops: Array = []
## Over the heads: id -> [where the name over the head is on screen, alpha] (game.gd, every frame).
var heads: Dictionary = {}
const BAR_SIZE := Vector2(84, 10)
var _head_strokes: Dictionary = {}   # id -> its small red stroke (TextureRect, pennellata.gdshader)
const BAR_DROP := -4.0            # from where a name would be written: well clear of the head

const RIBBON_Y := 150.0           # below the knights' panels, above the tallest monster's head
const UNFURL := 0.45              # seconds for a ribbon to open
## Cloth, gold or steel trim, lettering.
const CLOTH_WIN := Ribbon.CRIMSON
const CLOTH_LOSS := Ribbon.CHARCOAL


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_stroke = _stroke("pennellata_vita.png", HP_STROKE, 0.0)
	_hp_stroke.position = SEAL_AT + Vector2(SEAL_SIZE - 16.0, SEAL_SIZE * 0.5 - HP_STROKE.y - 1.0)
	_st_stroke = _stroke("pennellata_stamina.png", ST_STROKE, 3.3)
	_st_stroke.position = SEAL_AT + Vector2(SEAL_SIZE - 18.0, SEAL_SIZE * 0.5 + 4.0)
	_seal = TextureRect.new()   # over the strokes' start, as if they came out of it
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal.size = Vector2.ONE * SEAL_SIZE
	_seal.pivot_offset = _seal.size * 0.5
	_seal.position = SEAL_AT
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal.visible = false
	add_child(_seal)


func _stroke(file: String, size: Vector2, seed: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = _art(file)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = PENNELLATA
	m.set_shader_parameter("seed", seed)
	r.material = m
	r.visible = false
	add_child(r)
	return r


static var _arts: Dictionary = {}   # file -> Texture2D (or null)


static func _art(file: String) -> Texture2D:
	if not _arts.has(file):
		var path := HUD_ART + file
		var tex: Texture2D = null
		if ResFile.exists(path):
			var img := ResFile.image(path)
			img.generate_mipmaps()   # drawn much smaller than stored
			tex = ImageTexture.create_from_image(img)
		_arts[file] = tex
	return _arts[file]


func _process(delta: float) -> void:
	if not _result.is_empty():
		_result_t += delta
	# The pale trail behind a health bar: it waits a moment after a blow, then drains away.
	for id: int in frame:
		var r := _hp_ratio(frame[id])
		var t: Array = _trail.get(id, [r, 0.0])
		if r >= float(t[0]):
			t = [r, 0.0]
		elif float(t[1]) < TRAIL_HOLD:
			t[1] = float(t[1]) + delta
		else:
			t[0] = move_toward(float(t[0]), r, TRAIL_SPEED * delta)
		_trail[id] = t
	_update_strokes(delta)
	_update_head_strokes(delta)
	queue_redraw()


## The seal and the strokes follow my knight; nobody's (watching, or down to the monsters): none.
func _update_strokes(delta: float) -> void:
	var mine := frame.has(my_id) and str((frame[my_id] as Dictionary).get("kind", "")).is_empty()
	_seal.visible = mine
	_hp_stroke.visible = mine
	_st_stroke.visible = mine
	_update_drops(delta)
	if not mine:
		_shown = [-1.0, -1.0]
		return
	var f: Dictionary = frame[my_id]
	var house := int(f["color"]) % SEALS.size()
	if house != _seal_house:
		_seal_house = house
		_seal.texture = _art("sigillo_%s.png" % SEALS[house])
	var real := [_hp_ratio(f), _st_ratio(f)]
	if OS.get_environment("UI_PENNELLATE") != "":   # test: the strokes at these levels ("vita,stamina")
		var lv := OS.get_environment("UI_PENNELLATE").split_floats(",")
		real = [lv[0], lv[1] if lv.size() > 1 else lv[0]]
	var hp := float(real[0])
	var st := float(real[1])
	if float(_shown[0]) > hp + 0.01:
		_flash = 1.0   # a blow: the ink flares and drops fly off the tip
		_splash(float(_shown[0]) - hp)
	_flash = maxf(0.0, _flash - 4.0 * delta)
	for i in 2:
		if float(_shown[i]) < 0.0:
			_shown[i] = real[i]
		_shown[i] = lerpf(float(_shown[i]), float(real[i]), 1.0 - exp(-10.0 * delta))
	# Stamina coming back: the tip is wet while it is painted on.
	_fresh = lerpf(_fresh, 1.0 if st > float(_shown[1]) + 0.002 else 0.0, 1.0 - exp(-6.0 * delta))
	var hm := _hp_stroke.material as ShaderMaterial
	hm.set_shader_parameter("level", _shown[0])
	hm.set_shader_parameter("trail", maxf(float(_shown[0]), float((_trail.get(my_id, [0.0]) as Array)[0])))
	hm.set_shader_parameter("flash", _flash)
	var sm := _st_stroke.material as ShaderMaterial
	sm.set_shader_parameter("level", _shown[1])
	sm.set_shader_parameter("trail", _shown[1])
	sm.set_shader_parameter("fresh", _fresh)
	# Out of breath: under what the guard needs it flickers (no guard, no blows).
	var need := FighterSim.GUARD_MIN / float(f.get("max_stamina", FighterSim.MAX_STAMINA))
	sm.set_shader_parameter("danger", 1.0 - smoothstep(need, need + 0.08, st))
	# Little life left: the seal beats like a heart, faster as it empties.
	var low := 1.0 - smoothstep(0.12, 0.3, hp) if hp > 0.0 else 0.0
	_pulse_t += delta * (5.0 + 5.0 * low)
	var beat := pow(maxf(0.0, sin(_pulse_t)), 8.0) * low
	_seal.scale = Vector2.ONE * (1.0 + 0.09 * beat)
	_seal.modulate = Color(1.0 + 0.5 * beat, 1.0, 1.0)


## Drops of red ink off the stroke's tip, more for a heavier blow.
func _splash(lost: float) -> void:
	var tip := _hp_stroke.position + Vector2(HP_STROKE.x * (0.035 + 0.965 * float(_shown[0])), HP_STROKE.y * 0.5)
	for i in clampi(int(lost * 40.0) + 3, 3, 9):
		_drops.append([tip + Vector2(randf_range(-4, 4), randf_range(-6, 6)),
			Vector2(randf_range(40, 190), randf_range(-170, 30)), randf_range(0.35, 0.7), randf_range(1.2, 3.2)])


func _update_drops(delta: float) -> void:
	for d: Array in _drops:
		d[1] = (d[1] as Vector2) + Vector2(0, 700.0 * delta)
		d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
		d[2] = float(d[2]) - delta
	_drops = _drops.filter(func(d: Array) -> bool: return float(d[2]) > 0.0)


func show_result(r: Dictionary) -> void:
	_result = r
	_result_t = 0.0


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ids: Array = frame.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(frame[a]["color"]) < int(frame[b]["color"]))

	for d: Array in _drops:
		draw_circle(d[0], float(d[3]), Color(INK_RED, clampf(float(d[2]) * 3.0, 0.0, 1.0)))

	if not banner.is_empty() and _result.is_empty():
		_ribbon(font, tr(banner), "", CLOTH_WIN, 1.0, 1.0)
	_draw_countdown(font)
	if not _result.is_empty():
		var open := smoothstep(0.0, 1.0, _result_t / UNFURL)
		_ribbon(font, str(_result["title"]).to_upper(), str(_result["sub"]),
			CLOTH_WIN if bool(_result["win"]) else CLOTH_LOSS, open, 1.0)

	# A line with nothing to press goes after a while (the praise, the trial's warning).
	if not lesson_text.is_empty() and (not lesson_hint.is_empty() or Time.get_ticks_msec() / 1000.0 - lesson_since < LESSON_SHOWN):
		_draw_lesson(font)
	# No key hints in the arena (the controls are in Options); only a simulated lag is told.
	if lag_ms > 0:
		var lag := tr("Lag simulato: %d ms") % lag_ms
		draw_string_outline(font, Vector2(0, 706), lag, HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, 5, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(0, 706), lag, HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, Color(Ink.PARCHMENT, 0.92))


## The Castellano's line at the bottom of the arena, over a soft dark shade, with what to press in gold.
func _draw_lesson(font: Font) -> void:
	var a := clampf((Time.get_ticks_msec() / 1000.0 - lesson_since) / 0.3, 0.0, 1.0)
	var tf := Ink.text_font(600)
	var w := 900.0
	var fs := 22
	var tall := tf.get_multiline_string_size(lesson_text, HORIZONTAL_ALIGNMENT_CENTER, w, fs).y
	var top := 600.0 - tall
	for i in 6:
		var k := 1.0 - i / 6.0
		var e := Vector2(w * 0.5 + 60.0 * k + 20.0, (tall + 50.0) * 0.5 + 18.0 * k)
		draw_set_transform(Vector2(640, top + (tall + 40.0) * 0.5), 0.0, e / e.y)
		draw_circle(Vector2.ZERO, e.y, Color(0, 0, 0, 0.12 * a))
	draw_set_transform(Vector2.ZERO)
	var x := 640.0 - w * 0.5
	draw_multiline_string_outline(tf, Vector2(x, top + tf.get_ascent(fs)), lesson_text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, 6, Color(0, 0, 0, 0.85 * a))
	draw_multiline_string(tf, Vector2(x, top + tf.get_ascent(fs)), lesson_text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, Color(Ink.PARCHMENT, a))
	var hint := CastellanoTesti.hint(lesson_hint) if not lesson_hint.is_empty() else ""
	if not hint.is_empty():
		draw_string_outline(font, Vector2(0, 640), hint, HORIZONTAL_ALIGNMENT_CENTER, 1280, 24, 6, Color(0, 0, 0, 0.85 * a))
		draw_string(font, Vector2(0, 640), hint, HORIZONTAL_ALIGNMENT_CENTER, 1280, 24, Color("f2d27a", a))


static func _hp_ratio(f: Dictionary) -> float:
	return clampf(float(f["hp"]) / float(f.get("max_hp", FighterSim.MAX_HP)), 0.0, 1.0)


static func _st_ratio(f: Dictionary) -> float:
	return clampf(float(f["stamina"]) / float(f.get("max_stamina", FighterSim.MAX_STAMINA)), 0.0, 1.0)


## A small red brush stroke over everyone's head but mine, where the name would be (a friendly
## knight keeps his name, just above it), over a faint dark bed of the stroke it was.
func _update_head_strokes(delta: float) -> void:
	var ids: Array = frame.keys()
	var monsters_on := ids.any(func(o: int) -> bool: return not str(frame[o].get("kind", "")).is_empty())
	var seen := {}
	for id: int in ids:
		if id == my_id or not heads.has(id):
			continue
		var f: Dictionary = frame[id]
		# Not over the fallen; nor over a knight on his knees, who has his own count there.
		if int(f["state"]) in [FighterSim.State.DEAD, FighterSim.State.EXECUTED, FighterSim.State.DOWNED] \
				or float(f["hp"]) <= 0.0:
			continue
		var at: Vector2 = heads[id][0]
		var alpha: float = heads[id][1]
		# A friendly knight (monsters on the field) keeps his name: the stroke just under it.
		var named := str(f.get("kind", "")).is_empty() and monsters_on
		var c := Vector2(at.x, clampf(at.y + (9.0 if named else BAR_DROP), 30.0, 700.0))
		# It goes with the fighter: still off the screen while he comes in, it comes in with him.
		if alpha <= 0.02 or c.x < -BAR_SIZE.x or c.x > 1280.0 + BAR_SIZE.x:
			continue
		seen[id] = true
		var r: TextureRect = _head_strokes.get(id)
		if r == null:
			r = _stroke("pennellata_vita.png", BAR_SIZE, float(id % 7) * 1.37)
			(r.material as ShaderMaterial).set_shader_parameter("bed", 0.45)
			r.set_meta("shown", _hp_ratio(f))
			r.set_meta("flash", 0.0)
			_head_strokes[id] = r
		r.visible = true
		r.position = c - BAR_SIZE * 0.5
		r.modulate.a = alpha
		var hp := _hp_ratio(f)
		var shown := float(r.get_meta("shown"))
		var flash := maxf(0.0, float(r.get_meta("flash")) - 4.0 * delta)
		if shown > hp + 0.01:
			flash = 1.0
		shown = lerpf(shown, hp, 1.0 - exp(-10.0 * delta))
		r.set_meta("shown", shown)
		r.set_meta("flash", flash)
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("level", shown)
		m.set_shader_parameter("trail", maxf(shown, float((_trail.get(id, [hp, 0.0]) as Array)[0])))
		m.set_shader_parameter("flash", flash)
	for id: int in _head_strokes.keys():
		if not seen.has(id):
			if frame.has(id):
				(_head_strokes[id] as TextureRect).visible = false
			else:
				(_head_strokes[id] as TextureRect).queue_free()
				_head_strokes.erase(id)


## The countdown's words with the seconds left in a ring that empties, then the cry on a ribbon.
## Kept above the fighters' heads, so they stay in sight while it counts.
func _draw_countdown(font: Font) -> void:
	if countdown <= -GO_TIME:
		return
	var c := Vector2(640, 178)
	if countdown > 0.0:
		var secs := ceili(countdown)
		var frac := countdown - floorf(countdown)   # 1 -> 0 within each second
		if frac == 0.0:
			frac = 1.0
		var box := Rect2(c.x - 310, c.y - 78, 620, 150)   # clear of the plates at the sides
		if _scroll == null:
			_scroll = Ink.patch(SCROLL_FILE, 900, Vector4(52, 30, 52, 30))
		if _scroll != null:   # a parchment scroll, its rolled ends a little out past the words
			draw_style_box(_scroll, box.grow_individual(12, 30, 12, 4))
		else:
			draw_rect(box, Color(Ink.PARCHMENT, 0.9))
			draw_rect(box, Ink.INK, false, 2.0)
			draw_rect(box.grow(-6), Color(Ink.INK, 0.5), false, 1.0)
		# Words and ring centred in the parchment's ruled frame (which sits a little above the
		# middle of the picture: its bottom curl is deeper than its top).
		draw_string(font, Vector2(box.position.x, c.y - 42), tr(ready_text), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 27, Ink.INK)
		var ring := c + Vector2(0, 1)
		draw_circle(ring, 32.0, Color("3a2f2a", 0.12))
		draw_arc(ring, 32.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color("b3302c"), 5.0, true)
		draw_arc(ring, 32.0, 0.0, TAU, 48, Ink.INK, 1.6, true)
		# Each new second pops in a little bigger, then settles.
		var size := int(36.0 + 10.0 * smoothstep(0.75, 1.0, frac))
		draw_string(font, Vector2(ring.x - 60, ring.y + size * 0.36), str(secs), HORIZONTAL_ALIGNMENT_CENTER, 120, size, Ink.INK)
	else:
		var t := -countdown / GO_TIME          # 0 -> 1
		_ribbon(font, tr(go_text), "", CLOTH_WIN, smoothstep(0.0, 1.0, t * GO_TIME / UNFURL), 1.0 - smoothstep(0.7, 1.0, t))


func _ribbon(font: Font, title: String, sub: String, cloth: Array, open: float, alpha: float) -> void:
	Ribbon.draw(self, font, Vector2(640, RIBBON_Y), title, sub, cloth, open, alpha)

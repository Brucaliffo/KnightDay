extends "res://scripts/theatre.gd"
## The finale, scene 1 (docs/testi/finale/sceneggiatura.md; docs/KnightDay_Lore.md, sections 9, 10, 12):
## the film of the knight walking into the domed hall (piece A); the door shut, the dome above him
## turns into an eye (the Vegliante is there, never seen) and the Custode's voice speaks; then the seven paintings of
## Aldobrando's life hung on its curved wall, one after the other (piece B), told by the Custode's
## voice (always English, scripts/finale_testi.gd) with subtitles in the player's language; then the
## film of the knight setting the four Seals into the altar (piece C), its last frame held while the
## Custode speaks (lore scenes 2 and 3); the player chooses one Seal (held to confirm: in multiplayer
## only the winner, chooser_pad); the Custode answers and the hall's light takes the Seal's colour;
## the common film, tinted; the chosen ending's four pictures, each with its line; scene 5 on black
## and the logo.
## Any key goes on to the next line or shot. Esc: before the choice, straight to the choice; after
## it, straight to the closing; in the closing, the end.
## Alone: env TEATRO=finale (finale_en for English subtitles).

const FILM := "res://assets/filmati/finale_entrata.ogv"
const PAINTINGS := "res://assets/finale/quadri/%d.png"
const WIND := "res://assets/audio/finale/vento.ogg"
## Under the paintings: the torches by the walls, crackling (a loop).
const TORCH := "res://assets/audio/finale/torcia.ogg"
## The choice: a step from Seal to Seal; the light swelling while confirm is held (it follows the
## hold, up and down); the chosen Seal taking.
const STEP_SOUND := "res://assets/audio/finale/scelta.ogg"
const RISE_SOUND := "res://assets/audio/finale/luce.ogg"
const TAKEN_SOUND := "res://assets/audio/finale/sigillo.ogg"
## "Il Vegliante" (the Observatory's music): from the film on, under everything, never cut.
const MUSIC := "res://assets/audio/musica/osservatorio.ogg"
## The film's last seconds: its sound and picture fade out while the wind comes up.
const FILM_OUT := 1.6
const ALTAR_FILM := "res://assets/filmati/finale_altare.ogv"
const ALTAR_FILM_DB := -8.0   # Kling's own sound, under the music
## The altar film's last frame as a picture: shown instead of the film when it is skipped.
const ALTAR_STILL := "res://assets/finale/altare_fine.jpg"
## After the choice, the film of the light flooding out over Valdombra (same for every ending).
const COMMON_FILM := "res://assets/filmati/finale_comune.ogv"
const SEAL_ICON := "res://assets/finale/sigilli/%s.png"
const ENDING_PICTURE := "res://assets/finale/finali/%s_%d.jpg"
const LOGO := "res://assets/ui/menu/logo.png"
## The Seals in the row the player chooses from, and each one's light (the tint of the hall and film).
const SEALS := ["eternita", "vita", "memoria", "dominio"]
const SEAL_LIGHT := {
	"eternita": Color(0.55, 0.9, 0.35), "vita": Color(1.0, 0.88, 0.5),
	"memoria": Color(0.7, 0.85, 1.0), "dominio": Color(1.0, 0.75, 0.4),
}
const TINT := 0.45        # how much of the chosen Seal's light colours the hall
const HOLD_TIME := 1.6    # seconds the confirm button is held to choose
const LINE_GAP := 0.6     # silence between two of the Custode's lines
## The lines said at the altar (voce/<name>.ogg; the text: Testi.S2_*, S3_*, CHOICE_* by number):
## a few, so the player is not kept waiting long over the held frame (~30 s). Not the king's story
## again (the paintings told it): only one Seal may be taken, and it will change all Valdombra.
const ALTAR_LINES := ["s2_1", "s2_3", "s2_5", "scelta_1", "scelta_2", "s3_7", "s3_8"]
const PAINT_SHADER := preload("res://scripts/pittura.gdshader")
## The films and the altar's held frame take the chosen Seal's light.
const TINT_SHADER := """
shader_type canvas_item;
uniform vec3 tint = vec3(1.0);
uniform float amount = 0.0;
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(COLOR.rgb, tint * l * 1.6, amount), COLOR.a);
}
"""
const DOME := "res://assets/finale/cupola.png"
const EYE_SHADER := preload("res://scripts/occhio.gdshader")
## The rings turning: a deep stone grinding (ElevenLabs, tools/suoni_elevenlabs.py, like the others here).
const GRIND := "res://assets/audio/finale/macina.ogg"
## The opening's centre in the dome picture, from the picture's centre (pixels): the camera rises to it.
const EYE_AT := Vector2(-4, -46)
## Each ring's turning speed, radians per second (stars, symbols, notches): not together, not the same way.
const RING_SPIN := Vector3(0.16, -0.10, 0.065)
const Testi = preload("res://scripts/finale_testi.gd")
const Lingua = preload("res://scripts/lingua.gd")
## The Custode's recorded lines, one per painting (ElevenLabs). Until a file is there, the subtitle
## alone stays for as long as it takes to read it.
const VOICE_LINE := "res://assets/audio/finale/voce/%s.ogg"
const MUSIC_DB := -9.0
const MUSIC_UNDER_VOICE_DB := -15.0
const SPEAK_AT := 0.8   # seconds into a painting when the Custode starts
## Each recorded line ends in ~3 s of the dome's reverb: the painting does not wait for all of it, the
## echo rings on into the fade.
const VOICE_TAIL := 3.2
## Per painting: seconds on screen, the torch beside it (picture pixels from the centre) and
## where the slow push ends (camera x, y, z). The last one lingers on the king's terrified face.
const SHOTS := [
	{"time": 4.2, "torch": Vector2(-1092, -312), "to": Vector3(0, 30, 260)},
	{"time": 4.2, "torch": Vector2(-1084, -276), "to": Vector3(0, -40, 260)},
	{"time": 4.2, "torch": Vector2(-1092, -256), "to": Vector3(0, 0, 260)},
	{"time": 4.2, "torch": Vector2(-1156, -220), "to": Vector3(60, -60, 260)},
	{"time": 4.2, "torch": Vector2(-1156, -264), "to": Vector3(-40, 20, 260)},
	{"time": 4.2, "torch": Vector2(-1116, -420), "to": Vector3(-60, -40, 260)},
	{"time": 7.0, "torch": Vector2(-1100, -316), "to": Vector3(-480, -300, 1400)},
]

var _next := false     # a key: on to the next line or shot
var _skip := false     # Esc: on to the next part (see the top)
var lang := ""         # subtitles: "it" or "en"; "" = the game's language
## Who chooses: -1 anyone (keyboard, mouse, any pad); a joypad device id: only that pad (the winner).
var chooser_pad := -1
## Watching another knight's finale (multiplayer): the world node, whose finale_sel / finale_held /
## finale_seal say where the winner is in the choice; this screen only follows it. null: I choose.
var watch: Node = null
var chooser_name := ""
## true: this screen leads the finale (alone; with friends, the winner): its keys go on and skip, and
## each press is told (stepped) so the others' finales follow it (follow()). false: it only follows;
## Esc opens a menu to leave (left). Either way the first KEYS_AFTER seconds ignore keys: the
## finale may start while a player is still pressing them.
var controls := true
signal stepped(skip: bool)
signal left(where: String)   # "menu" or "quit"
const KEYS_AFTER := 3.0
var _leave_top: CanvasLayer
var menu_theme: Theme   # the menus' look (menus.gd), for the leave menu
var _born := Time.get_ticks_msec() / 1000.0   # made the moment the finale is
## The chooser's screen, for the others: where he is and how long he has held; then the Seal.
signal picking(sel: int, held: float)
signal picked(seal: String)
## The Seal chosen ("eternita", "vita", "memoria", "dominio"), once chosen.
var chosen := ""
var _voice: AudioStreamPlayer            # the line speaking now
var _voices: Array[AudioStreamPlayer] = []   # lines still ringing in the dome
var _choosing := false
var _nav := 0            # -1 / +1: a step left or right in the choice
var _axis_out := false   # the stick has left the centre (one step per push)
var _shot_top: CanvasLayer   # the altar's held frame, over the stage
var _shot: Control
var _tint: ShaderMaterial


## Test (TEATRO=finale with FINALE_GUARDA=<png>): straight to the choice, watching a pretend winner
## ("Ser Prova") step to the second Seal, hold, let go, then choose it; the screen saved at 3 s.
class _PretendWinner extends Node:
	var finale_sel := 0
	var finale_held := 0.0
	var finale_seal := ""
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		finale_sel = 1 if _t > 1.0 else 0
		finale_held = clampf(_t - 1.5, 0.0, 0.9) if _t < 4.0 else 0.0
		if _t > 5.0:
			finale_seal = "vita"
	func finale_live() -> bool:
		return true


func _tint_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = TINT_SHADER
	return m


## The whole finale painted (pittura.gdshader) in one pass over the screen: the stage, the paintings,
## the films; over it only the subtitles, titles, logo and the choice stay sharp.
## Env FINALE_PITTURA=0: unpainted (to compare); FINALE_RAGGIO=<n>: the strokes' size.
func _paint_layer() -> void:
	if OS.get_environment("FINALE_PITTURA") == "0":
		return
	var top := CanvasLayer.new()
	top.layer = 21   # over the films (20), under the subtitles (22) and the choice (25)
	add_child(top)
	var r := ColorRect.new()
	r.size = SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = PAINT_SHADER
	if OS.get_environment("FINALE_RAGGIO") != "":
		m.set_shader_parameter("radius", int(OS.get_environment("FINALE_RAGGIO")))
	r.material = m
	top.add_child(r)


func _run() -> void:
	_paint_layer()
	var burst := OS.get_environment("FINALE_SCATTI")   # test: the screen every 12 s (<prefix>_<n>.png)
	if burst != "":
		for n in range(1, 11):
			get_tree().create_timer(12.0 * n).timeout.connect(func() -> void:
				get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [burst, n]))
	# Test (TEATRO=finale, FINALE_FOTO=<prefix>, FINALE_FILM=entrata|altare|comune, FINALE_T=<s>):
	# that film alone, the screen saved at that second (FINALE_PITTURA=0: unpainted), then the end.
	var foto := OS.get_environment("FINALE_FOTO")
	if foto != "":
		_tint = _tint_material()
		_tint.set_shader_parameter("tint", SEAL_LIGHT["vita"])
		var which := OS.get_environment("FINALE_FILM")
		var v := VideoStreamPlayer.new()
		var stream := VideoStreamTheora.new()
		stream.file = {"entrata": FILM, "altare": ALTAR_FILM}.get(which, COMMON_FILM)
		v.stream = stream
		v.expand = true
		v.size = SIZE
		v.material = _tint
		var top := CanvasLayer.new()
		top.layer = 20
		add_child(top)
		top.add_child(v)
		v.play()
		if which == "comune":
			_tint.set_shader_parameter("amount", TINT)
		while v.stream_position < float(OS.get_environment("FINALE_T")):
			await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(foto + ".png")
		return
	var shot := OS.get_environment("FINALE_GUARDA")
	if shot != "":
		watch = _PretendWinner.new()
		add_child(watch)
		chooser_name = "Ser Prova"
		_tint = _tint_material()
		set_post("fade", 0.0)
		_skip = true
		await _altar()
		_skip = false
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			get_viewport().get_texture().get_image().save_png(shot))
		chosen = await _choose()
		print("[finale] watched choice: ", chosen)
		return
	# The subtitles over the films too (they sit above the post layer, the films above that).
	(_text.get_parent() as CanvasLayer).layer = 22
	set_post("fade", 1.0)
	var paths := []
	for i in SHOTS.size():
		paths.append(PAINTINGS % (i + 1))
	load_ahead(paths + [DOME, ALTAR_STILL])   # read while the film plays: no hitch when the paintings come
	music(MUSIC, -14.0)
	_tint = _tint_material()
	await _film()
	await warm_up(paths + [DOME, ALTAR_STILL], [])   # also lets the reading threads finish first
	bed("vento", WIND, -18.0, 2.0)   # already rising if the film faded into it
	create_tween().tween_property(_music, "volume_db", MUSIC_DB, 3.0)   # the film's sound is gone: the music comes up
	if not _skip:
		await _eye()
	bed("torcia", TORCH, -22.0, 2.5)
	for i in SHOTS.size():
		if _skip:
			break
		await _painting(i)
	bed("torcia", "", -60.0, 2.5)
	_hush()
	await _altar()
	# Lore scenes 2 and 3: the Custode speaks over the lit Seals.
	if not _skip:
		create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.8)
		var en := _lang() == "en"
		for i in ALTAR_LINES.size():
			if _skip:
				break
			var rel: String = ALTAR_LINES[i]
			if i > 0 and rel.get_slice("_", 0) != str(ALTAR_LINES[i - 1]).get_slice("_", 0):
				await wait(0.8)   # a breath between the parts
			await _speak(_altar_text(rel, en), rel)
	_hush()
	_skip = false
	chosen = await _choose()
	var ending: Dictionary = Testi.ENDINGS[chosen]
	var pictures := []
	for n in range(1, 5):
		pictures.append(ENDING_PICTURE % [chosen, n])
	load_ahead(pictures)   # read while the Custode answers and the film plays
	await _answer(ending)
	await _common_film()
	await warm_up(pictures, [])
	if not _skip:
		await _ending(ending)
	_hush()
	_skip = false
	await _closing()
	_hush()
	bed("vento", "", -60.0, 2.0)
	create_tween().tween_property(_music, "volume_db", -60.0, 2.4)
	post("fade", 1.0, 1.0)
	await wait(2.5)


## Piece A: the film over the stage, if it is there.
func _film() -> void:
	if not ResFile.exists(FILM):
		return
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	var v := VideoStreamPlayer.new()
	var stream := VideoStreamTheora.new()
	stream.file = FILM
	v.stream = stream
	v.expand = true
	v.size = SIZE
	top.add_child(v)
	v.play()
	var length := v.get_stream_length()
	while v.is_playing() and not _skip and not _next \
			and (length <= 0.0 or v.stream_position < length - FILM_OUT):
		await get_tree().process_frame
	_next = false
	# Never a hard stop: the film's sound and picture fade out while the wind comes in.
	bed("vento", WIND, -18.0, FILM_OUT)
	var tw := create_tween().set_parallel()
	tw.tween_property(v, "volume_db", -60.0, FILM_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v, "modulate", Color.BLACK, FILM_OUT)
	await tw.finished
	top.queue_free()


## Piece C: out of the dark, the hand sets the four Seals into the altar, one after the other; the film
## stops on its last frame (the Seals lit, the light dimmed), which stays while the Custode speaks and
## the player chooses (_shot). Skipped (Esc): the same frame as a picture, out of the dark.
func _altar() -> void:
	_shot_top = CanvasLayer.new()
	_shot_top.layer = 20
	add_child(_shot_top)
	if not _skip and ResFile.exists(ALTAR_FILM):
		var v := VideoStreamPlayer.new()
		var stream := VideoStreamTheora.new()
		stream.file = ALTAR_FILM
		v.stream = stream
		v.expand = true
		v.size = SIZE
		v.volume_db = ALTAR_FILM_DB
		v.modulate = Color.BLACK
		v.material = _tint
		_shot_top.add_child(v)
		_shot = v
		v.play()
		create_tween().tween_property(v, "modulate", Color.WHITE, 0.8)
		var length := v.get_stream_length()
		_next = false
		while v.is_playing() and not _skip and not _next \
				and (length <= 0.0 or v.stream_position < length - 0.06):
			await get_tree().process_frame
		_next = false
		if not _skip:
			v.paused = true   # held on the last frame, never back to the first
			return
		v.queue_free()
	var still := TextureRect.new()
	still.texture = texture(ALTAR_STILL)
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	still.size = SIZE
	still.modulate = Color.BLACK
	still.material = _tint
	_shot_top.add_child(still)
	_shot = still
	create_tween().tween_property(still, "modulate", Color.WHITE, 0.8)


## An altar line's subtitle by its voice file's name: s2_<n>, s3_<n>, scelta_<n>.
func _altar_text(rel: String, en: bool) -> String:
	var n := int(rel.get_slice("_", 1)) - 1
	match rel.get_slice("_", 0):
		"s2":
			return (Testi.S2_EN if en else Testi.S2_IT)[n]
		"s3":
			return (Testi.S3_EN if en else Testi.S3_IT)[n]
		_:
			return (Testi.CHOICE_EN if en else Testi.CHOICE_IT)[n]


## Lines of the Custode one after the other (voice files `rel` % 1, 2, ...). A key skips a line.
func _lines(lines: Array, rel: String) -> void:
	for i in lines.size():
		if _skip:
			return
		await _speak(lines[i], rel % (i + 1))


## One line: the voice (or, until it is recorded, the subtitle alone for as long as it takes to read
## it), then a short silence. The music is kept down by the caller.
func _speak(line: String, rel: String) -> void:
	var voice := _voice_line(rel)
	var speak := voice.get_length() - VOICE_TAIL if voice != null \
			else clampf(1.4 + line.length() * 0.055, 3.4, 8.5)
	say(line, speak + 0.8, true)
	if voice != null:
		_utter(voice)
	_next = false
	var t := 0.0
	while t < (speak + LINE_GAP) * pace and not _next and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()
	if _next or _skip:
		_quiet()
	_next = false


## Lore scene 3, the end: the four Seals in a row over the dimmed hall. Left / right (arrows, A D,
## the pad's cross or stick, the mouse) picks one; holding confirm (Enter, Space, E, the pad's A, the
## mouse button on it) makes the whole screen brighter and brighter, in the Seal's light, until it is
## chosen: the light then ebbs away and the hall is left in that colour.
func _choose() -> String:
	var ui := CanvasLayer.new()
	ui.layer = 25
	add_child(ui)
	var dark := ColorRect.new()
	dark.size = SIZE
	dark.color = Color(0, 0, 0, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dark)
	var light := ColorRect.new()   # the light rising while confirm is held
	light.size = SIZE
	light.color = Color(1, 1, 1, 0)
	light.material = _add_mat
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(light)
	var en := _lang() == "en"
	const STEP := 250.0
	const ICON := 150.0
	var cells: Array[Control] = []
	var glows: Array[TextureRect] = []
	var icons: Array[TextureRect] = []
	for i in SEALS.size():
		var key: String = SEALS[i]
		var cell := Control.new()
		cell.size = Vector2(ICON, ICON)
		cell.pivot_offset = cell.size * 0.5
		cell.position = Vector2(SIZE.x * 0.5 + (i - 1.5) * STEP - ICON * 0.5, 250.0)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(cell)
		var glow := TextureRect.new()
		glow.texture = _radial()
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.size = Vector2(ICON, ICON) * 2.2
		glow.position = -Vector2(ICON, ICON) * 0.6
		glow.material = _add_mat
		glow.modulate = Color(SEAL_LIGHT[key], 0.0)
		cell.add_child(glow)
		var icon := TextureRect.new()
		icon.texture = texture(SEAL_ICON % key)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = cell.size
		cell.add_child(icon)
		icons.append(icon)
		var gift := Label.new()
		gift.text = Testi.ENDINGS[key]["gift_en" if en else "gift_it"]
		gift.size = Vector2(STEP, 40)
		gift.position = Vector2((ICON - STEP) * 0.5, ICON + 18.0)
		gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gift.add_theme_font_size_override("font_size", 28)
		gift.add_theme_color_override("font_color", VOICE)
		gift.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		gift.add_theme_constant_override("outline_size", 8)
		cell.add_child(gift)
		cell.modulate.a = 0.0
		cells.append(cell)
		glows.append(glow)
	var hint := Label.new()
	hint.text = Testi.HOLD_EN if en else Testi.HOLD_IT
	if watch != null:
		hint.text = (Testi.WATCH_EN if en else Testi.WATCH_IT) % chooser_name
	hint.size = Vector2(SIZE.x, 40)
	hint.position = Vector2(0, 560)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(PAPER, 0.75))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint.add_theme_constant_override("outline_size", 6)
	hint.modulate.a = 0.0
	ui.add_child(hint)
	var appear := create_tween().set_parallel()
	for i in cells.size():
		appear.tween_property(cells[i], "modulate:a", 1.0, 0.8).set_delay(0.4 + 0.2 * i)
	appear.tween_property(hint, "modulate:a", 1.0, 0.8).set_delay(1.4)
	var sel := 0
	var held := 0.0
	var t := 0.0
	var was_sel := 0
	var rise := AudioStreamPlayer.new()   # follows the hold: louder as the light grows
	if ResFile.exists(RISE_SOUND):
		rise.stream = ResFile.ogg(ProjectSettings.globalize_path(RISE_SOUND))
	add_child(rise)
	var mouse := get_viewport().get_mouse_position()
	_nav = 0
	_choosing = true
	while true:
		var dt := get_process_delta_time()
		if _nav != 0:
			sel = wrapi(sel + _nav, 0, SEALS.size())
			_nav = 0
			held = 0.0
		var holding := false
		if watch != null and str(watch.get("finale_seal")) == "" and not watch.call("finale_live"):
			watch = null   # the game was closed before he chose: this screen chooses its own ending
			hint.text = Testi.HOLD_EN if en else Testi.HOLD_IT
		if watch != null:   # the winner chooses: follow him (his Seal chosen: the light rises to it)
			var seal := str(watch.get("finale_seal"))
			if seal in SEALS:
				sel = SEALS.find(seal)
				holding = true
				held = maxf(held, minf(float(watch.get("finale_held")), HOLD_TIME * 0.6)) + dt
			else:
				sel = clampi(int(watch.get("finale_sel")), 0, SEALS.size() - 1)
				var to := float(watch.get("finale_held"))
				holding = to > held
				held = move_toward(held, to, dt * 3.0)
		else:
			var m := get_viewport().get_mouse_position()
			var over := -1
			for i in cells.size():
				if Rect2(cells[i].position, cells[i].size).grow(30.0).has_point(m):
					over = i
			if m.distance_to(mouse) > 2.0 and over >= 0 and over != sel:
				sel = over
				held = 0.0
			mouse = m
			holding = _confirm_held() or (chooser_pad < 0 and over == sel \
					and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			held = held + dt if holding else maxf(0.0, held - dt * 2.0)
			picking.emit(sel, held)
		t += dt
		var p := clampf(held / HOLD_TIME, 0.0, 1.0)
		if sel != was_sel:
			was_sel = sel
			sfx(STEP_SOUND, -6.0, randf_range(0.97, 1.03))
		if holding and not rise.playing and rise.stream != null:
			rise.play()
		rise.volume_db = lerpf(-24.0, -2.0, p)
		if held <= 0.0 and rise.playing:
			rise.stop()
		dark.color.a = 0.5 * minf(1.0, t / 1.2) * (1.0 - p)
		var glare := Color(SEAL_LIGHT[SEALS[sel]]).lerp(Color.WHITE, 0.45)
		light.color = Color(glare, p * p)
		for i in cells.size():
			var on := i == sel
			var k := 1.0 - exp(-dt * 10.0)
			cells[i].scale = cells[i].scale.lerp(Vector2.ONE * (1.15 if on else 0.92), k)
			icons[i].modulate = icons[i].modulate.lerp(Color.WHITE if on else Color(0.5, 0.5, 0.5), k)
			var g := (0.55 + 0.25 * sin(_t * 3.0) + 0.6 * held / HOLD_TIME) if on else 0.0
			glows[i].modulate.a = lerpf(glows[i].modulate.a, g, k)
		if held >= HOLD_TIME:
			break
		await get_tree().process_frame
	_choosing = false
	if watch == null:
		picked.emit(SEALS[sel])
	var fade := rise.create_tween()
	fade.tween_property(rise, "volume_db", -60.0, 1.2)
	fade.tween_callback(rise.queue_free)
	sfx(TAKEN_SOUND, -2.0)
	# Under the full light the hall takes the chosen Seal's colour; the light ebbs, the Seal flares
	# and goes, the others go.
	_tint.set_shader_parameter("tint", SEAL_LIGHT[SEALS[sel]])
	_tint.set_shader_parameter("amount", TINT)
	var out := create_tween().set_parallel()
	out.tween_property(light, "color:a", 0.0, 2.2).set_delay(0.5).set_trans(Tween.TRANS_SINE)
	for i in cells.size():
		if i == sel:
			out.tween_property(cells[i], "scale", Vector2.ONE * 1.5, 1.6).set_trans(Tween.TRANS_SINE)
			out.tween_property(glows[i], "modulate:a", 1.4, 0.4)
			out.tween_property(cells[i], "modulate:a", 0.0, 1.0).set_delay(0.8)
		else:
			out.tween_property(cells[i], "modulate:a", 0.0, 0.5)
	out.tween_property(hint, "modulate:a", 0.0, 0.4)
	out.tween_property(dark, "color:a", 0.0, 0.4)
	await out.finished
	ui.queue_free()
	return SEALS[sel]


## The confirm button, held: Enter, Space or E (when anyone may choose) or the chooser's pad A.
func _confirm_held() -> bool:
	if chooser_pad < 0 and (Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) \
			or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_R) or Input.is_key_pressed(KEY_KP_ENTER)):
		return true
	for pad in Input.get_connected_joypads():
		if (chooser_pad < 0 or pad == chooser_pad) and Input.is_joy_button_pressed(pad, JOY_BUTTON_A):
			return true
	return false


## The Custode answers the choice, over the hall now in the Seal's colour.
func _answer(ending: Dictionary) -> void:
	create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.8)
	await wait(0.6)
	var en := _lang() == "en"
	if not _skip:
		await _lines(ending["answer_en" if en else "answer_it"], chosen + "/risposta_%d")
	create_tween().tween_property(_music, "volume_db", MUSIC_DB, 1.5)


## The light floods out of the hall over Valdombra: the same film for every ending, in the Seal's colour.
## It opens on the very frame held on screen, so it takes over from it with no dark in between.
func _common_film() -> void:
	if _skip or not ResFile.exists(COMMON_FILM):
		await _shot_out()
		return
	var v := VideoStreamPlayer.new()
	var stream := VideoStreamTheora.new()
	stream.file = COMMON_FILM
	v.stream = stream
	v.expand = true
	v.size = SIZE
	v.volume_db = ALTAR_FILM_DB
	v.material = _tint
	_shot_top.add_child(v)
	_shot_top.move_child(v, 0)   # under the held frame
	v.play()
	for i in 3:
		await get_tree().process_frame   # its first frame is up
	var held := _shot
	var cross := held.create_tween()   # dies with it if Esc frees it first
	cross.tween_property(held, "modulate:a", 0.0, 0.5)
	cross.tween_callback(held.queue_free)
	_shot = v
	var length := v.get_stream_length()
	_next = false
	while v.is_playing() and not _skip and not _next \
			and (length <= 0.0 or v.stream_position < length - FILM_OUT):
		await get_tree().process_frame
	_next = false
	await _shot_out(FILM_OUT)


## The picture over the stage (the held frame or the film) goes into the dark, its sound with it.
func _shot_out(dur := 1.4) -> void:
	if _shot_top == null:
		return
	var tw := create_tween().set_parallel()
	for c in _shot_top.get_children():
		tw.tween_property(c, "modulate", Color.BLACK, dur)
		if c is VideoStreamPlayer:
			tw.tween_property(c, "volume_db", -60.0, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_shot_top.queue_free()
	_shot_top = null
	_shot = null


## Lore scene 4-bis: the ending's name on black, then its four pictures, each out of the dark with a
## slow push, the Custode saying its line. A key goes on to the next picture.
func _ending(ending: Dictionary) -> void:
	var en := _lang() == "en"
	title(ending["name_en" if en else "name_it"], 4.0)
	await wait(4.2)
	var lines: Array = ending["end_en" if en else "end_it"]
	var push := [Vector3(0, 0, 260), Vector3(-80, 20, 300), Vector3(60, -30, 260), Vector3(0, 40, 340)]
	create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.8)
	for n in range(1, 5):
		if _skip:
			return
		clear()
		picture(ENDING_PICTURE % [chosen, n], 3000.0, 1.0, Vector2.ZERO, true)
		var dust := layer(2200.0)
		motes(dust, Rect2(-1300, -760, 2600, 1520), 70, Color(SEAL_LIGHT[chosen].lightened(0.4), 0.7),
				6.0, 8.0, 12.0)
		cam = bounded(Vector3.ZERO)
		var line: String = lines[n - 1]
		var voice := _voice_line(chosen + "/fine_%d" % n)
		var speak := voice.get_length() - VOICE_TAIL if voice != null \
				else clampf(1.4 + line.length() * 0.055, 3.4, 8.5)
		var dur := maxf(5.0, SPEAK_AT + speak + 1.6)
		move(push[n - 1], dur + 1.2)
		post("fade", 0.0, 1.0)
		_next = false
		var t := 0.0
		var spoken := false
		while t < dur * pace and not _next and not _skip:
			if not spoken and t >= SPEAK_AT:
				spoken = true
				say(line, speak + 0.8, true)
				if voice != null:
					_utter(voice)
			await get_tree().process_frame
			t += get_process_delta_time()
		if _next or _skip:
			_quiet()
		_next = false
		post("fade", 1.0, 0.9)
		await wait(0.95)
	clear()


## Lore scene 5, on black: the Custode's last words; then the logo.
func _closing() -> void:
	set_post("fade", 1.0)
	create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.8)
	await wait(1.0)
	await _lines(Testi.S5_EN if _lang() == "en" else Testi.S5_IT, "s5_%d")
	if _skip:
		return
	create_tween().tween_property(_music, "volume_db", MUSIC_DB, 2.0)
	await wait(1.2)
	logo(LOGO, 6.0, 640.0)
	var t := 0.0
	while t < 6.2 and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()


## The Vegliante: the door is shut, the camera looks up into the dome. Its light sinks, the three
## engraved rings round the opening start to turn, the opening narrows to an upright slit of light and
## the rings glow: an eye, looking down at the knight. The Custode speaks for the first time.
func _eye() -> void:
	clear()
	var dome := picture(DOME, 3000.0, 1.0, Vector2.ZERO, true)
	var mat := ShaderMaterial.new()
	mat.shader = EYE_SHADER
	(dome.get_node("Picture") as Sprite2D).material = mat
	var light := layer(2400.0)
	motes(light, Rect2(-260, -300, 520, 520), 60, Color(1.0, 0.88, 0.66, 0.8), 4.0, 6.0, 12.0)
	var line: String = Testi.INTRO_EN if _lang() == "en" else Testi.INTRO_IT
	var voice := _voice_line("0")
	var speak := voice.get_length() - VOICE_TAIL if voice != null \
			else clampf(1.4 + line.length() * 0.055, 3.4, 8.5)
	const WAKE := 4.6          # the eye is open when the voice comes
	var dur := WAKE + speak + 2.2
	cam = bounded(Vector3.ZERO)
	move(bounded(Vector3(EYE_AT.x * 1.5, EYE_AT.y * 1.5, 600.0)), dur + 1.0)
	post("fade", 0.0, 2.2)
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("dim", v), 0.0, 0.85, 3.5)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("pupil", v), 0.0, 1.0, 1.8) \
			.set_delay(2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("iris", v), 0.0, 1.0, 2.2) \
			.set_delay(2.4).set_trans(Tween.TRANS_SINE)
	var turn := Vector3.ZERO
	var t := 0.0
	var spoken := false
	var ground := false
	_next = false
	while t < dur * pace and not _next and not _skip:
		var dt := get_process_delta_time()
		# the rings wake up (from 1.2 s), turn, and slow down once he has spoken
		var spin := smoothstep(1.2, 3.4, t) * (1.0 - 0.7 * smoothstep(WAKE + speak, dur, t))
		turn += RING_SPIN * spin * dt
		mat.set_shader_parameter("turn", turn)
		if not ground and t >= 1.2:
			ground = true
			sfx(GRIND, -6.0)
		if not spoken and t >= WAKE:
			spoken = true
			say(line, speak + 0.8, true)
			if voice != null:
				_utter(voice)
				create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.6)
		var talking := spoken and t < WAKE + speak
		mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(t * 2.4) if talking else 0.0)
		await get_tree().process_frame
		t += dt
	if _next or _skip:
		_hush()
	elif voice != null:
		create_tween().tween_property(_music, "volume_db", MUSIC_DB, 1.2)
	_next = false
	post("fade", 1.0, 1.0)
	await wait(1.05)


## One painting: out of the dark, a slow push towards it while its torch flickers and dust drifts
## in the light; back into the dark. A key cuts it short.
func _painting(i: int) -> void:
	var shot: Dictionary = SHOTS[i]
	clear()
	var bg := picture(PAINTINGS % (i + 1), 3000.0, 1.0, Vector2.ZERO, true)
	glow(bg, shot["torch"], 420.0, Color(1.0, 0.6, 0.28, 0.35), 0.45, 2.6)
	glow(bg, shot["torch"], 120.0, Color(1.0, 0.8, 0.45, 0.5), 0.35, 4.1)
	# Dust hanging in the air in front of the painting, at three depths: fine and many against the
	# canvas, a little larger nearer. Tiny specks catching the torchlight, never flakes (it must not read as snow).
	var fine := layer(2500.0)
	motes(fine, Rect2(-1700, -1000, 3400, 2000), 220, Color(1.0, 0.88, 0.66, 0.9), 5.0, 6.0, 12.0)
	var mid := layer(1900.0)
	motes(mid, Rect2(-1300, -760, 2600, 1520), 90, Color(1.0, 0.85, 0.62, 0.8), 7.0, 9.0, 11.0)
	var near := layer(1500.0)
	motes(near, Rect2(-1000, -600, 2000, 1200), 24, Color(1.0, 0.82, 0.58, 0.5), 9.0, 14.0, 12.0)
	cam = bounded(Vector3.ZERO)
	# The Custode speaks once the painting is out of the dark; the painting stays until he is done.
	var line: String = (Testi.EN if _lang() == "en" else Testi.IT)[i]
	var voice := _voice_line(str(i + 1))
	var speak := voice.get_length() - VOICE_TAIL if voice != null \
			else clampf(1.4 + line.length() * 0.055, 3.4, 8.5)
	var dur := maxf(float(shot["time"]), SPEAK_AT + speak + 1.4)
	move(shot["to"], dur + 1.2)
	post("fade", 0.0, 0.9)
	_next = false
	var t := 0.0
	var spoken := false
	while t < dur * pace and not _next and not _skip:
		if not spoken and t >= SPEAK_AT:
			spoken = true
			say(line, speak + 0.8, true)
			if voice != null:
				_utter(voice)
				create_tween().tween_property(_music, "volume_db", MUSIC_UNDER_VOICE_DB, 0.6)
		if spoken and voice != null and t > SPEAK_AT + speak + 0.4:
			create_tween().tween_property(_music, "volume_db", MUSIC_DB, 1.2)
			voice = null   # the music is back up: once
		await get_tree().process_frame
		t += get_process_delta_time()
	if _next or _skip:
		_hush()
	_next = false
	post("fade", 1.0, 0.8)
	await wait(0.85)


## Cut short: the voice and its subtitle stop, the music comes back up.
func _hush() -> void:
	if _voice != null and is_instance_valid(_voice) and _voice.playing:
		create_tween().tween_property(_music, "volume_db", MUSIC_DB, 0.8)
	_quiet()


## The lines still sounding fade out at once, and the subtitle; the music stays where it is.
func _quiet() -> void:
	for p in _voices:
		if is_instance_valid(p) and p.playing:
			var tw := p.create_tween()
			tw.tween_property(p, "volume_db", -60.0, 0.3)
			tw.tween_callback(p.queue_free)
	_voices.clear()
	_voice = null
	unsay()


## A line spoken: each on its own player, so the one before rings on in the dome under it.
func _utter(stream: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	for i in range(_voices.size() - 1, -1, -1):   # drop the lines already over (freed)
		if not is_instance_valid(_voices[i]):
			_voices.remove_at(i)
	_voices.append(p)
	_voice = p


func _lang() -> String:
	return lang if lang != "" else Lingua.current()


## A recorded line ("0" the eye, "1".."7" the paintings, "s2_1", "vita/fine_2"...), read straight from
## the file (no import needed), or null.
func _voice_line(rel: String) -> AudioStream:
	var path := VOICE_LINE % rel
	if not ResFile.exists(path):
		return null
	return ResFile.ogg(ProjectSettings.globalize_path(path))


func _input(e: InputEvent) -> void:
	if _choosing:
		_choice_input(e)
		return
	if not controls or Time.get_ticks_msec() / 1000.0 - _born < KEYS_AFTER:
		return
	if not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE:
		_skip = true
		stepped.emit(true)
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		_next = true
		stepped.emit(false)


## The leader's press, on a screen that follows him.
func follow(skip: bool) -> void:
	if skip:
		_skip = true
	else:
		_next = true


## A screen that follows: Esc opens a small menu over the finale, which goes on under it: watch on,
## back to the title screen, or quit the game (left "menu" / "quit").
func _unhandled_key_input(e: InputEvent) -> void:
	if controls or not e.is_pressed() or e.is_echo() or (e as InputEventKey).keycode != KEY_ESCAPE:
		return
	if Time.get_ticks_msec() / 1000.0 - _born < KEYS_AFTER:
		return
	get_viewport().set_input_as_handled()
	_leave_menu(_leave_top == null or not _leave_top.visible)


func _leave_menu(show: bool) -> void:
	if _leave_top == null:
		_leave_top = CanvasLayer.new()
		_leave_top.layer = 26   # over the films, the subtitles and the choice
		add_child(_leave_top)
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.45)
		dim.size = SIZE
		_leave_top.add_child(dim)
		var box := VBoxContainer.new()
		box.theme = menu_theme
		box.add_theme_constant_override("separation", 10)
		box.size = Vector2(360, 0)
		box.position = Vector2((SIZE.x - 360.0) * 0.5, SIZE.y * 0.5 - 70.0)
		_leave_top.add_child(box)
		for item: Array in [[tr("Continua a guardare"), ""], [tr("Esci al menu"), "menu"], [tr("Esci dal gioco"), "quit"]]:
			var b := Button.new()
			b.text = item[0]
			var where: String = item[1]
			b.pressed.connect(func() -> void:
				if where == "":
					_leave_menu(false)
				else:
					left.emit(where))
			box.add_child(b)
	_leave_top.visible = show
	if show:
		((_leave_top.get_child(1) as Control).get_child(0) as Button).grab_focus()


## While choosing: one step left or right per press (keys, the pad's cross, a push of its stick).
func _choice_input(e: InputEvent) -> void:
	if watch != null:
		return   # only the winner chooses
	if e is InputEventJoypadMotion:
		var jm := e as InputEventJoypadMotion
		if jm.axis != JOY_AXIS_LEFT_X or (chooser_pad >= 0 and jm.device != chooser_pad):
			return
		if absf(jm.axis_value) < 0.3:
			_axis_out = false
		elif absf(jm.axis_value) > 0.6 and not _axis_out:
			_axis_out = true
			_nav = 1 if jm.axis_value > 0.0 else -1
		return
	if not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey and chooser_pad < 0:
		match (e as InputEventKey).keycode:
			KEY_LEFT, KEY_A:
				_nav = -1
			KEY_RIGHT, KEY_D:
				_nav = 1
	elif e is InputEventJoypadButton and (chooser_pad < 0 or e.device == chooser_pad):
		match (e as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT:
				_nav = -1
			JOY_BUTTON_DPAD_RIGHT:
				_nav = 1

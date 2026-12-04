extends "res://scripts/theatre.gd"
## The second prologue (docs/prologo_storyboard.md), played at every «Nuova partita» before the map:
## the old wanderer, already at the bar, tells the tale of the four houses; when the tale ends his stool is
## empty, the innkeeper calls after him into the rain, and far away the Observatory's light wakes up.
## Still pictures with a slow push of the camera; only the tower is a film. The voices are always
## English (ElevenLabs, assets/audio/prologo2/voci/en/), the subtitles in the player's language
## (scripts/prologo2_testi.gd). Holding Esc skips it.
## Alone: env TEATRO=prologo2 (prologo2_en for English subtitles).

const PIC := "res://assets/prologo2/"
const BG := "res://assets/prologo/sfondi/"
const TALE_PIC := "res://assets/prologo/racconto/"
const CUT := "res://assets/prologo/locanda/"
const SND := "res://assets/audio/prologo2/"   # ElevenLabs sound effects (tools/suoni_elevenlabs.py)
const VOICE_FILE := "res://assets/audio/prologo2/voci/en/%s.ogg"
const MUSIC := "res://assets/audio/prologo2/musica.ogg"   # Suno, «KnightDay» (paid plan)
const FILM := "res://assets/filmati/prologo_torre.ogv"
const LOGO := "res://assets/ui/menu/logo.png"
const Testi = preload("res://scripts/prologo2_testi.gd")
const Lingua = preload("res://scripts/lingua.gd")

const MUSIC_DB := -17.0
const LINE_GAP := 0.6       # silence between two lines in the same shot
const PUSH := 140.0         # how far the camera moves in on a picture (about 5%)
const CUT_DARK := 0.4       # the breath of black between two pictures
const SKIP_HOLD := 1.0      # seconds Esc is held to skip
const FILM_OUT := 2.5       # the tower film's last seconds fade to black
## A voice from the tavern heard over the tale: its subtitle in the room's warm colour.
const ROOM_VOICES := ["ubriaco_rialzo", "oste_vacca"]
## The tavern as heard from inside, and the storm outside.
const ROOM := {"pioggia_fuori": -26.0, "locanda_notte": -17.0, "brusio": -19.0, "camino": -21.0}
const ROOM_UNDER := {"pioggia_fuori": -34.0, "locanda_notte": -27.0, "brusio": -32.0, "camino": -26.0}
const OUTSIDE := {"pioggia_fuori": -10.0, "locanda_notte": -60.0, "brusio": -40.0, "camino": -60.0}
const NIGHT := Color(0.62, 0.64, 0.74)   # the pictures out in the rain, cooled

## The shots in order: picture, lines (voice ids), "inn" (the tavern), "tale" (sepia, the story),
## "rain" (outside), seconds before the first line and after the last.
const SHOTS := [
	{"pic": BG + "esterno_notte.png", "lines": [], "look": "rain", "lead": 4.0, "tail": 0.0, "thunder": 2.2, "far": true},
	{"pic": PIC + "bancone.png", "lines": ["oste_storia"], "look": "inn", "lead": 0.8, "tail": 0.5},
	{"pic": PIC + "viandante.png", "lines": ["viandante_storia"], "look": "inn", "lead": 0.6, "tail": 0.5},
	{"pic": BG + "locanda_notte.png", "lines": ["ubriaco_sangue"], "look": "inn", "lead": 0.3, "tail": 0.4, "drunks": true, "sfx": [["boccali", 1.2, -4.0]]},
	{"pic": PIC + "oste.png", "lines": ["oste_vino"], "look": "inn", "lead": 0.3, "tail": 1.2, "sfx": [["vino", 1.6, -6.0], ["fuoco", 2.6, -3.0]]},
	{"pic": TALE_PIC + "casati.png", "lines": ["r1_casati"], "look": "tale", "lead": 1.0, "tail": 0.6},
	{"pic": PIC + "duello.png", "lines": ["r2_duello"], "look": "tale", "lead": 0.4, "tail": 0.4},
	{"pic": TALE_PIC + "maledizione.png", "lines": ["r3_maledizione", "ubriaco_rialzo"], "look": "tale", "lead": 0.4, "tail": 0.3},
	{"pic": PIC + "tana.png", "lines": ["r4_sigilli"], "look": "tale", "lead": 0.4, "tail": 0.4},
	{"pic": PIC + "osservatorio.png", "lines": ["r5_osservatorio"], "look": "tale", "lead": 0.4, "tail": 0.6},
	{"pic": PIC + "presagi.png", "lines": ["r6_presagi", "oste_vacca"], "look": "tale", "lead": 0.4, "tail": 0.6},
	{"pic": PIC + "bancone_vuoto.png", "lines": [], "look": "inn", "lead": 3.2, "tail": 0.0, "door": true, "sfx": [["fuoco", 0.0, -8.0]]},
	{"pic": PIC + "oste_soglia.png", "lines": ["oste_cambiato"], "look": "rain", "lead": 0.6, "tail": 0.4, "thunder": 0.2},
	{"pic": PIC + "viandante_va.png", "lines": ["viandante_luce"], "look": "rain", "lead": 0.6, "tail": 1.0, "sfx": [["passi", 0.0, -9.0]]},
]

var lang := ""          # subtitles: "it" or "en"; "" = the game's language
var _skip := false
var _held := 0.0        # seconds Esc has been held
var _voice: AudioStreamPlayer
var _hint: Label
var _hint_time := 6.0   # seconds the hint stays at the start
var _look := ""


func _run() -> void:
	(_text.get_parent() as CanvasLayer).layer = 22   # subtitles over the film too
	_make_hint()
	set_post("fade", 1.0)
	set_post("vignette", 1.0)
	set_post("contrast", 1.12)
	await warm_up([SHOTS[0]["pic"]])
	music(MUSIC, MUSIC_DB)
	for i in SHOTS.size():
		if _skip:
			break
		if i + 1 < SHOTS.size():
			load_ahead([SHOTS[i + 1]["pic"]])   # read while this shot plays
		await _shot(SHOTS[i], SHOTS[i - 1]["pic"] if i > 0 else "")
		if i + 1 < SHOTS.size() and not _skip:
			await warm_up([SHOTS[i + 1]["pic"]])
	if not _skip:
		await _tower()
	if not _skip:
		await _title()
	await _close()


## One picture: the camera pushes in for the whole shot, its lines are spoken and subtitled.
func _shot(s: Dictionary, previous: String) -> void:
	var lines: Array = s["lines"]
	var dur: float = float(s["lead"]) + float(s["tail"])
	for id: String in lines:
		dur += _voice_length(id) + LINE_GAP
	if not lines.is_empty():
		dur -= LINE_GAP
	post("fade", 1.0, CUT_DARK)
	await _pause(CUT_DARK)
	clear()
	if previous != "":
		_tex_cache.erase(previous)   # one 4K picture at a time on the graphics card
	var bg := picture(str(s["pic"]), 3000.0, 1.0, Vector2.ZERO, true)
	var sp := bg.get_node("Picture") as Sprite2D
	_set_look(str(s["look"]), sp)
	if s.get("drunks", false):
		cutout(bg, CUT + "bevoni.png", Vector2(0, sp.texture.get_height() * 0.5), sp.texture.get_height() * 0.79)
	if str(s["pic"]).ends_with("esterno_notte.png"):
		for w in [Vector2(-192, -192), Vector2(624, -312), Vector2(-144, 206), Vector2(1056, 192)]:
			glow(bg, w, 260.0, Color(1.0, 0.55, 0.2, 0.5), 0.35, 5.0)
		glow(bg, Vector2(600, 380), 420.0, Color(1.0, 0.55, 0.2, 0.5), 0.4, 6.0)
	cam = bounded(Vector3.ZERO)
	move(Vector3(0, 0, PUSH), dur + CUT_DARK * 2.0)
	post("fade", 0.0, CUT_DARK * (3.0 if previous == "" else 1.0))
	if s.get("door", false):
		sfx(SND + "porta.ogg", -6.0)
	if s.has("thunder"):
		_thunder_after(float(s["thunder"]), bool(s.get("far", false)))
	for e: Array in s.get("sfx", []):
		_sfx_after(str(e[0]), float(e[1]), float(e[2]))
	await _pause(float(s["lead"]))
	for i in lines.size():
		if _skip:
			return
		if i > 0:
			await _pause(LINE_GAP)
		await _line(str(lines[i]))
	await _pause(float(s["tail"]))


## The picture's light and the sounds under it.
func _set_look(look: String, sp: Sprite2D) -> void:
	if look == "rain":
		sp.modulate = NIGHT
		var near := layer(1100.0)
		rain(near, Rect2(-1600, -900, 3200, 1800), 140, 2600.0, 170.0, Color(0.7, 0.8, 1.0, 0.22), 0.16)
	if look == _look:
		return
	var tale := look == "tale"
	set_post("grade", Vector3(1.0, 0.8, 0.55))
	set_post("grade_amount", 0.6 if tale else 0.0)
	set_post("saturation", 0.45 if tale else 0.85)
	var levels: Dictionary = OUTSIDE if look == "rain" else (ROOM_UNDER if tale else ROOM)
	for k: String in levels:
		bed(k, SND + k + ".ogg", float(levels[k]), 1.5)
	_look = look


func _thunder_after(sec: float, far := false) -> void:
	await _pause(sec)
	if _skip:
		return
	lightning()
	sfx(SND + ("tuono_lontano.ogg" if far else "tuono.ogg"), -6.0)


## A sound effect `sec` seconds into the shot (a toast, the wine, the fire, the steps in the mud).
func _sfx_after(name: String, sec: float, db: float) -> void:
	await _pause(sec)
	if not _skip:
		sfx(SND + name + ".ogg", db)


## A line: the voice, and its words on screen for as long as it speaks.
func _line(id: String) -> void:
	var stream := _voice_stream(id)
	var length := stream.get_length() if stream != null else clampf(1.4 + _words(id).length() * 0.055, 3.0, 9.0)
	say(_words(id), length + 0.5, false, VOICE if id in ROOM_VOICES else Color(0, 0, 0, 0))
	if stream != null:
		_voice = AudioStreamPlayer.new()
		_voice.stream = stream
		add_child(_voice)
		_voice.finished.connect(_voice.queue_free)
		_voice.play()
	await _pause(length)


func _words(id: String) -> String:
	return str((Testi.EN if _lang() == "en" else Testi.IT)[id])


func _voice_stream(id: String) -> AudioStream:
	var path := VOICE_FILE % id
	if not ResFile.exists(path):
		return null
	return ResFile.ogg(ProjectSettings.globalize_path(path))


func _voice_length(id: String) -> float:
	var s := _voice_stream(id)
	return s.get_length() if s != null else clampf(1.4 + _words(id).length() * 0.055, 3.0, 9.0)


## The tower far away: the film, its last seconds fading to black.
func _tower() -> void:
	post("fade", 1.0, 0.8)
	await _pause(0.8)
	clear()
	bed("pioggia_fuori", "", -60.0, 3.0)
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
	v.volume_db = -6.0
	v.modulate = Color.BLACK
	top.add_child(v)
	v.play()
	create_tween().tween_property(v, "modulate", Color.WHITE, 1.0)
	create_tween().tween_property(_music, "volume_db", -11.0, 4.0)   # the music opens on the light
	var length := v.get_stream_length()
	while v.is_playing() and not _skip and (length <= 0.0 or v.stream_position < length - FILM_OUT):
		await get_tree().process_frame
	var tw := create_tween().set_parallel()
	tw.tween_property(v, "volume_db", -60.0, FILM_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v, "modulate", Color.BLACK, FILM_OUT)
	await tw.finished
	top.queue_free()


## Black, then the title comes slowly out of it, stays, and goes.
func _title() -> void:
	await _pause(1.2)
	var sp := Sprite2D.new()
	sp.texture = texture(LOGO)
	sp.position = SIZE * 0.5
	var k := 640.0 / sp.texture.get_width()
	sp.scale = Vector2.ONE * k * 0.96
	sp.modulate.a = 0.0
	_text.get_parent().add_child(sp)
	sp.create_tween().tween_property(sp, "scale", Vector2.ONE * k, 6.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var tw := sp.create_tween()
	tw.tween_property(sp, "modulate:a", 1.0, 2.5)
	tw.tween_interval(2.5)
	tw.tween_property(sp, "modulate:a", 0.0, 1.7)
	tw.tween_callback(sp.queue_free)
	await _pause(6.9)


## The end, or Esc held: everything fades out quickly.
func _close() -> void:
	unsay(0.3)
	if is_instance_valid(_voice):
		create_tween().tween_property(_voice, "volume_db", -60.0, 0.4)
	for c in get_children():
		if c is CanvasLayer:
			for v in c.get_children():
				if v is VideoStreamPlayer:
					create_tween().tween_property(v, "modulate", Color.BLACK, 0.4)
	for k: String in _beds:
		bed(k, "", -60.0, 0.6)
	music_out(0.8)
	post("fade", 1.0, 0.4)
	_hint.visible = false
	await get_tree().create_timer(0.9).timeout


## Waits, unless Esc is held long enough.
func _pause(sec: float) -> void:
	var t := 0.0
	while t < sec * pace and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()


func _make_hint() -> void:
	var top := CanvasLayer.new()
	top.layer = 23
	add_child(top)
	_hint = Label.new()
	_hint.text = _words("salta")
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint.position = Vector2(SIZE.x - 420, SIZE.y - 46)
	_hint.size = Vector2(400, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", PAPER)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.modulate.a = 0.0
	top.add_child(_hint)


func _process(delta: float) -> void:
	super(delta)
	var esc := Input.is_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	_held = _held + delta if esc else 0.0
	if _held >= SKIP_HOLD:
		_skip = true
	_hint_time -= delta
	if _hint != null:
		var want := 0.75 if (_hint_time > 0.0 or _held > 0.0) and not _skip else 0.0
		_hint.modulate.a = move_toward(_hint.modulate.a, want, delta * 1.5)


func _input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and not e is InputEventMouseMotion:
		_hint_time = maxf(_hint_time, 2.5)   # any key shows how to skip


func _lang() -> String:
	return lang if lang != "" else Lingua.current()

extends CanvasLayer
## The house-selection screen at the start of a new game: the screen split in four tall panels, one
## per house, each showing its knight standing still (the last frame of its clip). The panel under
## the mouse (or the pad's / keyboard's cursor) opens like an accordion to half the screen and plays
## the house's Kling clip, which ends on that same still, then the knight's idle loop (breathing in
## that pose, ciclo.ogv) over and over; the others narrow. Under the open panel plays the music of
## the house's land, on its own so it goes on over the loop (musica.json). Choosing one opens it
## to the whole screen, its crest rises and a voice says the motto (in English, ElevenLabs).
##
## Art from tools/casate_assets.py: assets/casate/<house>/{clip.ogv, ciclo.ogv, posa.jpg, stemma.png}
## and assets/casate/musica.json; the motto
## voice in assets/audio/casate/en/<house>.ogg (ElevenLabs, from art_src/casate/voci/en/: tools/voci_prologo.py).
##
##   var s := HouseSelect.new()
##   s.taken = {2: "Marta"}     # houses already chosen (lobby): shown, not choosable
##   s.locked = [0, 2, 3]       # the demo: only the De' Ferrai
##   add_child(s); s.chosen.connect(...); s.cancelled.connect(...)

const ResFile = preload("res://scripts/res_file.gd")
const Ink = preload("res://scripts/ink.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const WorldSim = preload("res://scripts/world_sim.gd")

signal chosen(home: int)
signal picked(home: int)       # the moment a house is chosen, before its motto (chosen comes after)
signal cancelled

const SIZE := Vector2(1280, 720)
const IDS := ["malaspina", "de_ferrai", "valdieri", "roccabruna"]
const DIR := "res://assets/casate/"
const VOICE_DIR := "res://assets/audio/casate/en/"
const COLORS := [Color("3b6ea8"), Color("b8443f"), Color("4f8a4b"), Color("7b5ea7")]
const LANDS := ["Palude", "Rovine", "Foresta", "Monti"]
## Where each panel's crop is centred, as a share of the frame's width: [narrow, open]. Narrow: on
## the knight; open: knight and banner (stag, raven) both inside.
const CROP := [[0.45, 0.46], [0.47, 0.40], [0.50, 0.40], [0.45, 0.55]]
const OPEN := 0.5          # the open panel's share of the screen
const EASE := 7.0          # how fast the panels slide (per second)
const CLIP_DB := -8.0          # the clips' noises, and the music (plus its "db" in musica.json)
const LOOP_FADE := [0.5, 0.5, 0.5, 2.0]   # s: the clip's last frame dissolving into the idle loop; long
                                          # for Roccabruna, whose loop's sky has no lightning (the storm calms)
const MUSIC_FADE_IN := 0.4
const MUSIC_FADE_OUT := 0.8
const MUSIC_UNDER_VOICE := -6.0   # dB: the music steps back while the motto is said
const VOICE_DB := 0.0
const HOLD_AFTER_VOICE := 1.4

var taken: Dictionary = {}     # home -> who took it
var locked: Array = []         # homes that cannot be chosen (the demo)

var _focus := -1
var _picked := -1
var _shares: Array = [0.25, 0.25, 0.25, 0.25]
var _panels: Array = []        # per house: {root, pose, name, foot, crest, motto, note, shade}
var _video: VideoStreamPlayer = null
var _video_home := -1
var _done := false
var _music_info: Dictionary = {}   # musica.json
var _music: AudioStreamPlayer = null
var _music_home := -1


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.02)
	bg.size = SIZE
	add_child(bg)
	for h in IDS.size():
		_panels.append(_make_panel(h))
	var title := Label.new()
	title.text = "Scegli la casata"
	title.add_theme_font_override("font", Ink.title_font(700))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(Ink.PARCHMENT, 0.75))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(SIZE.x, 30)
	title.position = Vector2(0, SIZE.y - 34)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	_music_info = _read_json(DIR + "musica.json")
	_layout(true)


func _make_panel(h: int) -> Dictionary:
	var root := Control.new()
	root.clip_contents = true
	root.size = Vector2(SIZE.x * 0.25, SIZE.y)
	root.mouse_entered.connect(func() -> void: _set_focus(h))
	root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_pick(h))
	add_child(root)
	var pose := TextureRect.new()
	pose.texture = _texture(DIR + IDS[h] + "/posa.jpg")
	pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pose.size = SIZE
	pose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pose)
	# Dark at the top and the bottom, so the name and the motto read over any painting.
	var shade := TextureRect.new()
	shade.texture = _gradient()
	shade.size = SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	# The lock / taken veil (and, while another panel is open, a little dimming).
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.size = SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	var name := Label.new()
	name.text = WorldSim.HOUSES[h]
	name.add_theme_font_override("font", Ink.title_font(700))
	name.add_theme_font_size_override("font_size", 30)
	name.add_theme_color_override("font_color", Ink.PARCHMENT)
	name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	name.add_theme_constant_override("shadow_offset_y", 2)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.position.y = 26
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(name)
	var rule := ColorRect.new()   # a stroke of the house's colour under the name
	rule.color = COLORS[h]
	rule.size = Vector2(70, 3)
	rule.position.y = 70
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rule)
	# The foot of the open panel: crest, motto, land.
	var foot := VBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 4)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.modulate.a = 0.0
	root.add_child(foot)
	var crest := TextureRect.new()
	crest.texture = _texture(DIR + IDS[h] + "/stemma.png")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(0, 118)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(crest)
	var motto := _line("«%s»" % tr(WorldSim.HOUSE_MOTTOS[h]), 24, Ink.PARCHMENT, true)
	foot.add_child(motto)
	var land := _line(tr("Terra: %s · nelle sue terre il cavaliere è più veloce e più forte") % tr(LANDS[h]), 15,
		Color(Ink.PARCHMENT, 0.8))
	foot.add_child(land)
	# Taken (lobby) or locked (demo): said on the panel whatever its width, under the name.
	var note := _line("", 17, Color("f3c46b"))
	note.position.y = 80
	root.add_child(note)
	if locked.has(h):
		note.text = tr("Nel gioco completo")
	elif taken.has(h):
		note.text = tr("Scelta da %s") % str(taken[h])
	return {"root": root, "pose": pose, "shade": shade, "veil": veil, "name": name, "rule": rule,
		"foot": foot, "crest": crest, "note": note}


func _line(text: String, size: int, col: Color, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Ink.text_font(500 if italic else 600))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _texture(path: String) -> Texture2D:
	if not ResFile.exists(path):
		return null
	var img := ResFile.image(path)
	return ImageTexture.create_from_image(img) if img != null else null


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


static func _gradient() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.7), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 256
	return t


## The houses the others hold, while the screen is up (a game with friends: they choose together).
## A house taken under the player's eyes gets its note and veil at once.
func set_taken(t: Dictionary) -> void:
	taken = t
	for h in _panels.size():
		var note: Label = _panels[h]["note"]
		if locked.has(h):
			continue
		note.text = tr("Scelta da %s") % str(taken[h]) if taken.has(h) else ""


func _choosable(h: int) -> bool:
	return not locked.has(h) and not taken.has(h)


# --- Layout ----------------------------------------------------------------------------------

func _targets() -> Array:
	if _picked >= 0:
		return range(IDS.size()).map(func(h: int) -> float: return 1.0 if h == _picked else 0.0)
	if _focus < 0:
		return [0.25, 0.25, 0.25, 0.25]
	var rest := (1.0 - OPEN) / (IDS.size() - 1)
	return range(IDS.size()).map(func(h: int) -> float: return OPEN if h == _focus else rest)


func _process(delta: float) -> void:
	var t := _targets()
	var k := 1.0 - exp(-EASE * delta)
	for h in IDS.size():
		_shares[h] = lerpf(_shares[h], t[h], k)
	_layout(false)


func _layout(_snap: bool) -> void:
	var x := 0.0
	for h in IDS.size():
		var p: Dictionary = _panels[h]
		var w: float = round(SIZE.x * _shares[h])
		var root: Control = p["root"]
		root.position = Vector2(x, 0)
		root.size = Vector2(w, SIZE.y)
		x += w
		# 0 narrow .. 1 open (half the screen) .. 2 the whole screen
		var open := clampf((_shares[h] - 0.27) / (OPEN - 0.27), 0.0, 1.0)
		var cx: float = lerpf(CROP[h][0], CROP[h][1], open)
		if _picked == h:
			cx = lerpf(cx, 0.5, clampf((_shares[h] - OPEN) / (1.0 - OPEN), 0.0, 1.0))
		var off := clampf(w * 0.5 - cx * SIZE.x, w - SIZE.x, 0.0)
		(p["pose"] as Control).position.x = off
		(p["shade"] as Control).size.x = w
		if _video != null and _video_home == h:
			_video.position.x = off
		var name: Label = p["name"]
		name.size.x = w
		name.add_theme_font_size_override("font_size", int(lerpf(24, 40, open)))
		(p["rule"] as Control).position.x = w * 0.5 - 35
		var foot: VBoxContainer = p["foot"]
		foot.size = Vector2(minf(w - 40, 560), 300)
		foot.position = Vector2((w - foot.size.x) * 0.5, SIZE.y - foot.size.y - 46)
		foot.modulate.a = open
		var note: Label = p["note"]
		note.size.x = w - 16
		note.position.x = 8
		var veil: ColorRect = p["veil"]
		var dim := 0.0 if _focus < 0 or _focus == h else 0.35
		veil.size.x = w
		veil.color.a = (0.55 if not _choosable(h) else 0.0) + dim * (1.0 - (0.55 if not _choosable(h) else 0.0))


# --- Focus and clips -------------------------------------------------------------------------

func _set_focus(h: int) -> void:
	if _picked >= 0 or h == _focus:
		return
	_focus = h
	UiSound.play(self, "menu_muovi")
	_play_clip(h)
	_play_music(h)


func _play_clip(h: int) -> void:
	_stop_clip()
	var v := _video_player(DIR + IDS[h] + "/clip.ogv", h)
	if v == null:
		return
	v.volume_db = CLIP_DB
	v.modulate.a = 0.0
	_video = v
	_video_home = h
	v.play()
	create_tween().tween_property(v, "modulate:a", 1.0, 0.25)
	v.finished.connect(_clip_over.bind(v, h))


## A video over the house's still (under the shade and the texts), not yet playing. null if missing.
func _video_player(path: String, h: int) -> VideoStreamPlayer:
	if not ResFile.exists(path) or DisplayServer.get_name() == "headless":
		return null
	var v := VideoStreamPlayer.new()
	var stream := VideoStreamTheora.new()
	stream.file = path
	v.stream = stream
	v.expand = true
	v.size = SIZE
	v.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.position.x = (_panels[h]["pose"] as Control).position.x
	var root: Control = _panels[h]["root"]
	root.add_child(v)
	root.move_child(v, 1)
	return v


## The clip ends on the knight's last pose: his idle loop takes over from there (it starts and ends on
## that pose), or, for a house without one, the still under it is simply there again.
func _clip_over(v: VideoStreamPlayer, h: int) -> void:
	if _video != v:
		return
	var l := _video_player(DIR + IDS[h] + "/ciclo.ogv", h)
	if l == null:
		if _picked < 0:
			_stop_clip(0.4)
		return
	l.loop = true
	(_panels[h]["root"] as Control).move_child(l, 2)   # over the clip's last frame
	l.modulate.a = 0.0
	l.play()
	_video = l
	# Kling's two takes of the pose are never quite the same picture: the loop dissolves in.
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, LOOP_FADE[h]).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(v.queue_free)


func _stop_clip(fade := 0.2) -> void:
	if _video == null:
		return
	var v := _video
	_video = null
	_video_home = -1
	var tw := create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 0.0, fade)
	tw.tween_property(v, "volume_db", -40.0, fade)
	tw.chain().tween_callback(v.queue_free)


## The land music of the house under the open panel, from its fullest stretch on, looping; the
## one before fades out.
func _play_music(h: int) -> void:
	if h == _music_home:
		return
	_stop_music(MUSIC_FADE_OUT * 0.5)
	var info: Dictionary = _music_info.get(IDS[h], {})
	var path := str(info.get("track", ""))
	if path.is_empty() or not ResFile.exists(path) or DisplayServer.get_name() == "headless":
		return
	var stream := ResFile.ogg(path)
	if stream == null:
		return
	stream.loop = true
	var a := AudioStreamPlayer.new()
	a.stream = stream
	a.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	a.volume_db = -40.0
	add_child(a)
	a.play(float(info.get("from", 0.0)))
	a.set_meta("db", CLIP_DB + float(info.get("db", 0.0)))
	create_tween().tween_property(a, "volume_db", float(a.get_meta("db")), MUSIC_FADE_IN)
	_music = a
	_music_home = h


func _stop_music(fade := MUSIC_FADE_OUT) -> void:
	if _music == null:
		return
	var a := _music
	_music = null
	_music_home = -1
	var tw := create_tween()
	tw.tween_property(a, "volume_db", -40.0, fade)
	tw.tween_callback(a.queue_free)


# --- Choosing --------------------------------------------------------------------------------

func _pick(h: int) -> void:
	if _picked >= 0 or _done:
		return
	if not _choosable(h):
		UiSound.play(self, "errore")
		return
	_picked = h
	_focus = h
	picked.emit(h)
	UiSound.play(self, "menu_scegli")
	if _video_home != h:
		_play_clip(h)
	_play_music(h)
	var p: Dictionary = _panels[h]
	var crest: Control = p["crest"]
	crest.pivot_offset = crest.size * 0.5
	create_tween().tween_property(crest, "custom_minimum_size:y", 200.0, 0.8).set_trans(Tween.TRANS_SINE)
	var voice := _voice(h)
	var wait := 2.2
	if voice != null:
		await get_tree().create_timer(0.6).timeout
		if _music != null:
			create_tween().tween_property(_music, "volume_db", float(_music.get_meta("db")) + MUSIC_UNDER_VOICE, 0.3)
		voice.play()
		wait = voice.stream.get_length()
	await get_tree().create_timer(wait + HOLD_AFTER_VOICE).timeout
	_finish()


func _voice(h: int) -> AudioStreamPlayer:
	var path: String = VOICE_DIR + IDS[h] + ".ogg"
	if not ResFile.exists(path) or DisplayServer.get_name() == "headless":
		return null
	var a := AudioStreamPlayer.new()
	a.stream = ResFile.ogg(path)
	a.volume_db = VOICE_DB
	a.bus = "Voci" if AudioServer.get_bus_index("Voci") >= 0 else ("Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master")
	add_child(a)
	return a


func _finish() -> void:
	if _done:
		return
	_done = true
	_keep_music_fading()
	chosen.emit(_picked)


## The music fades out after the screen is gone: the player moves to the tree's root and frees itself.
func _keep_music_fading() -> void:
	if _music == null:
		return
	var a := _music
	_music = null
	_music_home = -1
	a.reparent(get_tree().root)
	var tw := a.create_tween()
	tw.tween_property(a, "volume_db", -40.0, MUSIC_FADE_OUT * 1.5)
	tw.tween_callback(a.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if _done or event.is_echo() or not event.is_pressed():
		return
	if _picked >= 0:   # the motto is being said: any key goes on
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
			_finish()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		_done = true
		_stop_clip()
		_keep_music_fading()
		cancelled.emit()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_set_focus(posmod((_focus if _focus >= 0 else 1) - 1, IDS.size()))
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_set_focus(posmod(_focus + 1, IDS.size()))
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		if _focus >= 0:
			_pick(_focus)
	else:
		return
	get_viewport().set_input_as_handled()

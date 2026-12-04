extends "res://scripts/theatre.gd"
## The prologue's tavern (docs/prologo_storyboard.md; env TEATRO=locanda, or locanda_en in English):
## a rainy night, an old wanderer telling the story of the king who found the Custode, the drunks and
## the innkeeper heard over it; he leaves by the door he came in, and the game's logo closes it.
## Every line is in scripts/prologo_testi.gd.

const BG := "res://assets/prologo/sfondi/"
const CUT := "res://assets/prologo/locanda/"
const SND := "res://assets/audio/prologo2/"   # ElevenLabs sound effects (tools/suoni_elevenlabs.py)
## The voices: ElevenLabs (Anziano, Oste, ubriaco), always English; the subtitles follow `lang`.
## One file per line, named after its key in prologo_testi.gd (the tale's lines: <picture>_<n>).
const VOICE_FILE := "res://assets/audio/prologo/voci/en/%s.ogg"
const MUSIC := "res://assets/audio/prologo2/musica.ogg"   # Suno, «KnightDay» (paid plan)
const Testi = preload("res://scripts/prologo_testi.gd")
const STEAM_LOGO := "res://assets/ui/steam/steam_logo.png"   # Valve's own artwork only (see _finale)
const NIGHT_ROOM := Color(0.6, 0.53, 0.5)     # the painted room, darkened: the fire and candles light it
const FIGURE := Color(0.8, 0.7, 0.62)
# Two colours for who speaks, far apart: the wanderer warm gold, everyone else in the tavern cool blue.
const WANDERER_VOICE := Color("f2bf62")
const ROOM_VOICE := Color("8fc0f5")
# The bar painted in both rooms: its top edge (picture pixels, 0 at the centre) and the innkeeper's
# size there. His pictures are cut straight across at the waist and stand on that edge, so the painted
# bar hides the rest of him. KEEP: how much of each picture, from the top, is above the bar.
const BAR_TOP := Vector2(1150, -80)
const HOST_SCALE := 0.31
const KEEP := {"oste_boccale": 0.8, "oste_ride": 0.8, "oste_racconta": 0.97}

var lang := "it"          # "en": the English lines
var T: Dictionary         # the lines in use (Testi.IT or Testi.EN)
var _room: Node2D
var _wanderer: Sprite2D
var _drunks: Sprite2D
var _host: Sprite2D


func _run() -> void:
	T = Testi.EN if lang == "en" else Testi.IT
	var pics := []
	for n in ["esterno_notte", "arrivo_strada", "arrivo_soglia", "arrivo_porta", "locanda_notte", "uscita"]:
		pics.append(BG + n + ".png")
	for n in ["oste_boccale", "bevoni", "viandante_racconta",
			"viandante_volto", "avventori", "tavolo"]:
		pics.append(CUT + n + ".png")
	await warm_up(pics, [11])
	set_post("vignette", 1.0)
	set_post("saturation", 0.8)
	set_post("contrast", 1.15)
	pace = 1.02   # stretches the show to the music, so the logo comes on its closing bars
	await _arrivo()
	await _sala()
	# The whole tale in one go: into the fire once, out once. Each picture: its name (also its lines'
	# key in prologo_testi.gd) and the camera's push. The tavern's voices are heard over it.
	await _racconto([
		["cavaliere", Vector3(0, 0, 0), Vector3(-110, -910, 2545)],   # one straight push up to his face
		["patto", Vector3(0, -400, 300), Vector3(-100, 350, 900)],
		["doni", Vector3(0, 0, 0), Vector3(0, 0, 500)],
		["incoronazione", Vector3(0, 300, 0), Vector3(0, -500, 900)],
		["eterno", Vector3(-800, -250, 700), Vector3(400, -150, 900)],
		["congiura", Vector3(-400, 100, 900), Vector3(700, -450, 1300)],
		["richiesta", Vector3(700, -200, 600), Vector3(-900, -300, 1100)],
		["notte", Vector3(0, -500, 1200), Vector3(0, 0, 200)],
		["casati", Vector3(-900, 0, 900), Vector3(900, 0, 900)],
		["maledizione", Vector3(0, 0, 0), Vector3(600, -300, 900)],
	])
	await _domanda()
	await _uscita()
	await _finale()


# --- L1: outside, the rain: four still pictures, only the camera moves ---------------------------

## One still picture of the arrival, at depth 3000 with rain in front, the camera pushing from `from`
## to `to` in `dur` seconds.
## The tavern at night as heard from inside: the storm muffled by the walls, the fire, the drinkers.
const ROOM_SOUND := {"pioggia_fuori": -24.0, "locanda_notte": -15.0, "brusio": -17.0, "camino": -20.0}


## Brings each looping sound (named after its file in SND) to its level in dB; -60 is silent.
func _sound(levels: Dictionary, dur := 2.0) -> void:
	for k in levels:
		bed(k, SND + k + ".ogg", levels[k], dur)


func _still(name: String, tone: Color, from: Vector3, to: Vector3, dur: float, wet := true) -> Node2D:
	clear()
	var bg := picture(BG + name + ".png", 3000.0, 1.0, Vector2.ZERO, true)
	cam = bounded(from)   # after the picture: before it there are no bounds, and a start outside them
	                      # would leave the camera pinned to the edge until the move came back inside
	(bg.get_node("Picture") as Sprite2D).modulate = tone
	if wet:
		var near := layer(1100.0)
		rain(near, Rect2(-1600, -900, 3200, 1800), 140, 2600.0, 170.0, Color(0.7, 0.8, 1.0, 0.22), 0.16)
	move(from.lerp(to, 0.55), dur)     # a short, slow drift: never a sweep
	return bg


func _arrivo() -> void:
	set_post("exposure", 0.95)
	set_post("fade", 1.0)
	# The tavern alone in the storm.
	var bg := _still("esterno_notte", Color(0.5, 0.54, 0.66), Vector3(-300, 100, 0), Vector3(250, 200, 700), 13.0)
	for w in [Vector2(-192, -192), Vector2(624, -312), Vector2(-144, 206), Vector2(1056, 192)]:
		glow(bg, w, 260.0, Color(1.0, 0.55, 0.2, 0.5), 0.35, 5.0)
	glow(bg, Vector2(600, 380), 420.0, Color(1.0, 0.55, 0.2, 0.5), 0.4, 6.0)     # the door
	glow(bg, Vector2(302, 158), 160.0, Color(1.0, 0.7, 0.35, 0.7), 0.3, 8.0)     # its lantern
	post("fade", 0.0, 2.5)
	_sound({"pioggia_fuori": -9.0}, 3.0)
	await wait(1.2)
	await _narrate("intro_1", 0.6)
	lightning()
	sfx(SND + "tuono_lontano.ogg", -5.0)
	await wait(2.6)
	post("fade", 1.0, 0.6)
	await wait(0.6)
	# Someone comes up the road.
	bg = _still("arrivo_strada", Color(0.62, 0.64, 0.74), Vector3(300, 0, 500), Vector3(-160, 120, 1500), 10.0)
	glow(bg, Vector2(1400, -500), 1000.0, Color(1.0, 0.5, 0.2, 0.18), 0.35, 5.0)    # the windows' light
	glow(bg, Vector2(-160, 380), 420.0, Color(1.0, 0.55, 0.25, 0.14), 0.3, 4.0)  # on him and the puddles
	post("fade", 0.0, 1.2)
	sfx(SND + "passi.ogg", -12.0)
	await wait(0.5)
	await _narrate("intro_2", 0.9)
	post("fade", 1.0, 0.6)
	await wait(0.6)
	# At the door: a blade of warm light opens across his hand.
	bg = _still("arrivo_soglia", Color(0.6, 0.6, 0.68), Vector3(120, 80, 250), Vector3(420, -320, 1650), 11.0)   # up to his hooded face
	var crack := glow(bg, Vector2(1000, 0), 1100.0, Color(1.0, 0.55, 0.2, 0.0), 0.3, 6.0)
	post("fade", 0.0, 1.0)
	await wait(0.4)
	await _narrate("intro_3", 0.3)   # then the door opens
	create_tween().tween_property(crack, "modulate:a", 0.35, 3.0).set_trans(Tween.TRANS_SINE)
	sfx(SND + "porta.ogg", -7.0)
	_sound({"brusio": -26.0}, 3.0)   # the room heard through the opening door
	await wait(4.0)
	# From inside: the door swings open on the storm.
	bg = _still("arrivo_porta", Color(0.58, 0.52, 0.5), Vector3(300, -40, 500), Vector3(450, -440, 1750), 6.0, false)   # on him in the doorway
	glow(bg, Vector2(-1600, -200), 700.0, Color(1.0, 0.55, 0.22, 0.3), 0.4, 7.0)  # the fire inside
	glow(bg, Vector2(-1728, 840), 240.0, Color(1.0, 0.7, 0.35, 0.6), 0.45, 9.0)   # the candle
	rain(bg, Rect2(300, -900, 660, 1500), 90, 1800.0, 90.0, Color(0.7, 0.8, 1.0, 0.25), 0.3)
	set_post("flash_color", Vector3(1.0, 0.7, 0.4))
	set_post("flash", 0.0)
	lightning()
	sfx(SND + "tuono.ogg", -7.0)
	_sound({"brusio": -20.0}, 3.0)
	await wait(4.8)
	set_post("flash_color", Vector3(1.0, 0.7, 0.4))
	post("flash", 1.0, 0.8)
	await wait(0.9)


# --- The room ---------------------------------------------------------------------------------

## The tavern at night, with everyone in place. Layer pixels are the picture's (3840 x 2160, 0 at the
## centre), and at cam.z 0 the whole picture fills the screen.
func _build_room() -> void:
	clear()
	_room = picture(BG + "locanda_notte.png", 3000.0, 1.0, Vector2.ZERO, true)
	(_room.get_node("Picture") as Sprite2D).modulate = NIGHT_ROOM
	glow(_room, Vector2(-1600, 260), 1500.0, Color(1.0, 0.42, 0.12, 0.34), 0.35, 6.0)   # the fire on the room
	glow(_room, Vector2(-1600, 300), 460.0, Color(1.0, 0.62, 0.25, 0.75), 0.5, 9.0)     # the flames
	motes(_room, Rect2(-1780, 120, 360, 260), 30, Color(1.0, 0.55, 0.2, 0.9), 70.0, 9.0, 3.0)
	for c in [Vector2(-1543, -672), Vector2(-1416, -588), Vector2(-470, -12), Vector2(84, 12),
			Vector2(569, 0), Vector2(809, -132)]:
		glow(_room, c, 170.0, Color(1.0, 0.68, 0.32, 0.6), 0.45, 6.0 + randf() * 4.0)
	glow(_room, Vector2(984, -600), 380.0, Color(1.0, 0.62, 0.28, 0.5), 0.25, 4.0)     # the lantern
	glow(_room, Vector2(-528, -288), 560.0, Color(0.35, 0.45, 0.8, 0.16), 0.15, 1.0)   # rain windows
	mist(_room, Vector2(0, -760), Vector2(4400, 700), Color(0.3, 0.26, 0.24, 0.4), 50.0, 11)
	# The innkeeper behind his bar, the wanderer by the fire, the drunks at the middle table.
	_host = _behind_bar(_room, "oste_boccale")
	_host.modulate = FIGURE
	breathe(_host, 0.006)
	_drunks = cutout(_room, CUT + "bevoni.png", Vector2(420, 940), 760.0, true)
	_drunks.modulate = Color(0.66, 0.56, 0.5)
	breathe(_drunks, 0.006, 3.0)
	_wanderer = cutout(_room, CUT + "viandante_racconta.png", Vector2(-1020, 880), 980.0)
	_wanderer.modulate = FIGURE
	breathe(_wanderer, 0.006, 4.4)
	glow(_room, Vector2(-1150, 420), 520.0, Color(1.0, 0.5, 0.2, 0.16), 0.4, 7.0)      # fire on his side
	# In front: backs of drinkers and a table with candles, dark and out of focus.
	var backs := layer(1300.0, 1.0, Vector2(-380, 0))
	var b := cutout(backs, CUT + "avventori.png", Vector2(0, 600), 520.0)
	b.modulate = Color(0.2, 0.16, 0.15)
	soften(b, 1.6)
	var table := layer(1000.0, 1.0, Vector2(820, 0))
	var t := cutout(table, CUT + "tavolo.png", Vector2(0, 520), 460.0)
	t.modulate = Color(0.42, 0.33, 0.28)
	soften(t, 1.3)
	for c in [Vector2(-510, -910), Vector2(-230, -850), Vector2(-360, -700)]:
		glow(t, c, 260.0, Color(1.0, 0.65, 0.3, 0.7), 0.5, 8.0 + randf() * 3.0)


func _sala() -> void:
	_build_room()
	_sound(ROOM_SOUND, 2.0)
	# One slow drift leftward, from the bar toward the wanderer by the fire (starting inside the
	# picture's bounds, so the camera never slides back the other way first).
	cam = bounded(Vector3(190, 60, 300))
	set_post("flash_color", Vector3(1.0, 0.7, 0.4))
	post("flash", 0.0, 1.2)
	set_post("exposure", 0.95)
	move(Vector3(-450, 200, 900), 14.0)
	await wait(3.0)
	sfx(SND + "boccali.ogg", -12.0)
	await wait(0.6)
	_speak("boccale", T.boccale, ROOM_VOICE, 4.0)
	await wait(5.0)
	await wait(3.0)
	# L3: on the wanderer.
	await cut_to(Vector3(-1000, 430, 1500), Vector3(-1000, 400, 1720), 8.0)
	await wait(1.2)
	_speak("accetta", T.accetta, WANDERER_VOICE, _read(T.accetta))
	await wait(4.2)


# --- The tale (stand-in until its pictures are made) ------------------------------------------

## Into the fire: the camera dives into the flames, a warm flash, and the tale's pictures one after the
## other, each with its slow camera move and the wanderer's words, toned like a memory and parted by a
## breath of darkness; then the same way back into the room. shots: [picture, lines, from, to]; a line
## that is [text, true] is a voice from the room, heard over the tale.
func _racconto(shots: Array) -> void:
	await cut_to(Vector3(-1520, 260, 2050), Vector3(-1590, 275, 2380), 4.5)
	_sound({"pioggia_fuori": -34.0, "locanda_notte": -26.0, "brusio": -40.0, "camino": -24.0}, 6.0)
	await wait(3.2)
	sfx(SND + "fuoco.ogg", -4.0)
	music(MUSIC, -15.0)   # from the fire to the logo: the arrival and the room have only the storm and the room
	await wait(0.4)
	set_post("flash_color", Vector3(1.0, 0.62, 0.3))
	post("flash", 1.0, 0.6)
	await wait(0.65)
	set_post("grade", Vector3(1.0, 0.8, 0.58))
	set_post("grade_amount", 0.4)
	var first := true
	for shot in shots:
		var lines: Array = T[shot[0]]
		var dur := 1.6
		for i in lines.size():
			dur += _tale_time(str(shot[0]), i, _line(lines[i])) + 0.2
		_still("../racconto/" + str(shot[0]), Color(0.82, 0.76, 0.7), shot[1], shot[2], dur + 1.0, false)
		var air := layer(1400.0)
		motes(air, Rect2(-900, -500, 1800, 1000), 26, Color(1.0, 0.65, 0.3, 0.5), 25.0, 8.0, 7.0)
		if first:
			post("flash", 0.0, 1.2)
			first = false
		else:
			post("fade", 0.0, 0.8)
		await wait(0.9)
		for i in lines.size():
			var l: Variant = lines[i]
			var r := _tale_time(str(shot[0]), i, _line(l))
			# a voice from the room (l is an Array) is heard off screen, in the room's colour
			_speak("%s_%d" % [shot[0], i + 1], _line(l), ROOM_VOICE if l is Array else WANDERER_VOICE, r)
			await wait(r + 0.2)
		post("fade", 1.0, 0.7)
		await wait(0.75)
		_forget(BG + "../racconto/" + str(shot[0]) + ".png")
	sfx(SND + "fuoco.ogg", -9.0)
	set_post("flash", 1.0)
	set_post("fade", 0.0)
	set_post("grade_amount", 0.0)
	_build_room()
	_sound(ROOM_SOUND, 2.5)
	cam = bounded(Vector3(-1560, 265, 2300))
	post("flash", 0.0, 1.4)
	move(Vector3(-1480, 260, 2150), 5.0)
	await wait(2.2)


## How long a line stays on screen: long enough to read it calmly.
func _read(text: String) -> float:
	return clampf(1.4 + text.length() * 0.055, 3.4, 8.5)


## A line of the tale: as long as its voice, with a breath after it (without a voice, the time to read it).
func _tale_time(shot: String, i: int, text: String) -> float:
	var v := _voice_length("%s_%d" % [shot, i + 1])
	return v + 0.6 if v > 0.0 else _read(text)


func _voice_stream(id: String) -> AudioStream:
	var path := VOICE_FILE % id
	if not ResFile.exists(path):
		return null
	return ResFile.ogg(ProjectSettings.globalize_path(path))


## Seconds of the line's voice (0 when it has none).
func _voice_length(id: String) -> float:
	var s := _voice_stream(id)
	return s.get_length() if s != null else 0.0


## The narrator over the arrival (no one on screen speaks): the line, then `after` seconds of rain.
func _narrate(id: String, after: float) -> void:
	var sec := maxf(_voice_length(id), 3.0)
	_speak(id, str(T[id]), Color(0, 0, 0, 0), sec + 0.3)
	await wait(sec + after)


## A line: its voice, if there is one, and its words on screen for `sec` seconds (at least as long as the voice).
func _speak(id: String, text: String, colour: Color, sec: float) -> void:
	var s := _voice_stream(id)
	if s != null:
		var p := AudioStreamPlayer.new()
		p.stream = s
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
		sec = maxf(sec, s.get_length() + 0.4)
	say(text, sec, false, colour)


func _line(l: Variant) -> String:
	return str(l[0]) if l is Array else str(l)


func _forget(path: String) -> void:
	_tex_cache.erase(path)   # a 4K picture shown once: free its memory


# --- Back in the room -------------------------------------------------------------------------

func _domanda() -> void:
	post("exposure", 0.92, 1.0)
	await cut_to(Vector3(1110, -245, 2080), Vector3(1150, -260, 2230), 6.0)
	await wait(1.0)
	_speak("il_re", T.il_re, ROOM_VOICE, 2.8)
	await wait(3.2)
	# Close on the wanderer: the room out of focus behind his hood.
	post("fade", 1.0, 0.45)
	await wait(0.45)
	clear()
	cam = Vector3(-1250, 150, 1200)
	var back := picture(BG + "locanda_notte.png", 3000.0, 1.0, Vector2.ZERO, true)
	var pic := back.get_node("Picture") as Sprite2D
	pic.modulate = Color(0.42, 0.36, 0.34)
	soften(pic, 2.5)
	glow(back, Vector2(-1600, 300), 900.0, Color(1.0, 0.5, 0.2, 0.5), 0.45, 7.0)
	var near := layer(2000.0, 1.0, Vector2(-1250 - 190, 150 + 300))
	var face := cutout(near, CUT + "viandante_volto.png", Vector2.ZERO, 560.0)
	face.modulate = Color(0.75, 0.62, 0.54)
	breathe(face, 0.005, 4.6)
	glow(near, Vector2(-170, -330), 300.0, Color(1.0, 0.5, 0.2, 0.3), 0.5, 8.0)
	move(Vector3(-1250, 150, 1300), 7.0)
	_sound({"brusio": -32.0}, 2.0)
	post("fade", 0.0, 0.45)
	await wait(1.5)
	_speak("nessuno", T.nessuno, WANDERER_VOICE, 3.4)
	await wait(4.4)


func _uscita() -> void:
	# A still picture, like the arrival: he is on the threshold, his back to the room.
	post("fade", 1.0, 0.6)
	await wait(0.6)
	var bg := _still("uscita", Color(0.66, 0.58, 0.54), Vector3(300, -60, 500), Vector3(430, -250, 1600), 10.0, false)
	glow(bg, Vector2(-1520, -320), 800.0, Color(1.0, 0.5, 0.2, 0.32), 0.4, 7.0)   # the fire
	glow(bg, Vector2(-1300, -840), 260.0, Color(1.0, 0.7, 0.35, 0.5), 0.4, 8.0)   # the candles above
	glow(bg, Vector2(-1700, 680), 240.0, Color(1.0, 0.7, 0.35, 0.6), 0.45, 9.0)   # the table candle
	rain(bg, Rect2(-160, -1000, 1100, 1600), 120, 1800.0, 90.0, Color(0.7, 0.8, 1.0, 0.25), 0.2)
	set_post("exposure", 0.92)
	post("fade", 0.0, 1.0)
	sfx(SND + "porta.ogg", -9.0, 0.92)
	sfx(SND + "passi.ogg", -14.0)
	_sound({"pioggia_fuori": -12.0, "brusio": -26.0}, 2.0)
	await wait(1.4)
	var bye := maxf(_read(T.addio), _voice_length("addio") + 0.6)
	_speak("addio", T.addio, WANDERER_VOICE, bye)
	await wait(bye + 1.0)
	lightning()
	sfx(SND + "tuono.ogg", -4.0)
	_sound({"pioggia_fuori": -60.0, "locanda_notte": -60.0, "brusio": -60.0, "camino": -60.0}, 4.0)
	post("fade", 1.0, 2.0)
	await wait(2.6)


## The innkeeper standing behind the painted bar, in a pose.
func _behind_bar(parent: Node2D, pose: String) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.centered = false
	sp.region_enabled = true
	sp.position = BAR_TOP
	sp.scale = Vector2.ONE * HOST_SCALE
	parent.add_child(sp)
	_pose(sp, pose)
	return sp


func _pose(sp: Sprite2D, pose: String) -> void:
	sp.texture = texture(CUT + pose + ".png")
	var size := sp.texture.get_size() * Vector2(1.0, float(KEEP[pose]))
	sp.region_rect = Rect2(Vector2.ZERO, size)
	sp.offset = Vector2(-size.x * 0.5, -size.y)


func _centre(l: Label) -> void:
	l.position.x = (SIZE.x - l.size.x) * 0.5


# --- The end card ---------------------------------------------------------------------------

## The game's logo, and under it that it is coming to Steam. Valve's rules: only its own artwork for the
## Steam logo, standing alone (no words or graphics touching it), with ® and the legal notice. So the
## words are a line of their own and the logo, when its file is there, sits apart below them.
func _finale() -> void:
	clear()
	set_post("fade", 1.0)   # black under the card (the logo and words are drawn above the fade)
	var hold := clampf(music_left() + 0.3, 6.0, 9.0)   # until the music has played out its ending
	print("[musica] logo a %.1f s, per %.1f s" % [Time.get_ticks_msec() / 1000.0, hold])
	logo("res://assets/ui/menu/logo.png", hold, 640.0, Vector2(640, 270))
	var card: Array[CanvasItem] = []
	var words := Label.new()
	words.text = T.steam
	words.position = Vector2(0, 438)
	words.size = Vector2(SIZE.x, 50)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 30)
	words.add_theme_color_override("font_color", PAPER)
	card.append(words)
	if ResFile.exists(STEAM_LOGO):
		var steam := Sprite2D.new()
		steam.texture = texture(STEAM_LOGO)
		steam.scale = Vector2.ONE * 230.0 / steam.texture.get_width()
		steam.position = Vector2(640, 560)
		card.append(steam)
		var note := Label.new()
		note.text = T.steam_nota
		note.position = Vector2(0, 676)
		note.size = Vector2(SIZE.x, 24)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 12)
		note.add_theme_color_override("font_color", Color(PAPER, 0.6))
		card.append(note)
	for c in card:
		c.modulate.a = 0.0
		_text.get_parent().add_child(c)
		if c is Label:   # a label wider than its line grows from its left edge: centre it again
			_centre.call_deferred(c)
		var tw := c.create_tween()
		tw.tween_interval(1.0)
		tw.tween_property(c, "modulate:a", 1.0, 1.4)
		tw.tween_interval(maxf(0.0, hold - 3.6))
		tw.tween_property(c, "modulate:a", 0.0, 1.2)
	get_tree().create_timer(hold - 3.0).timeout.connect(music_out.bind(3.0))
	await get_tree().create_timer(hold + 0.4).timeout

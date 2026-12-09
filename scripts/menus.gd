extends CanvasLayer
const ResFile = preload("res://scripts/res_file.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
## The game's menus: title screen, new game, saved games, join, options, the waiting room before
## a game with friends, and the in-game menu (Esc). Only the screens: main.gd does the
## networking and starts the games, through the `main` methods called here.
## Drawn over the world map (assets/map/pergamena.png), in the parchment and ink of the game.

const Ink = preload("res://scripts/ink.gd")
const Saves = preload("res://scripts/saves.gd")
const Profile = preload("res://scripts/profile.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const Settings = preload("res://scripts/settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Lingua = preload("res://scripts/lingua.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Demo = preload("res://scripts/demo.gd")
const SteamLink = preload("res://scripts/steam_link.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const KnightView = preload("res://scripts/knight_view.gd")

const TITLE := "KnightDay"
const MODE_NAMES := {"solo": "Solo", "bot": "Contro bot", "amici": "Con amici"}
const MODE_TEXT := {
	"solo": "Tu e la mappa: tane, mostri e i quattro Sigilli. Il gioco si ferma quando apri il menu.",
	"bot": "Tre cavalieri rivali guidati dal computer cercano i Sigilli come te. Il primo che li porta all'Osservatorio vince.",
	"amici": "Fino a quattro giocatori: tu ospiti, gli amici entrano. I posti vuoti li prendono i bot.",
}
const PAPER := Color("efe1c2")
const PAPER_DARK := Color("d9c69c")
const GOLD := Color("f3c46b")
## Text on the dark screens: warm bone, the paper colour a little dimmer; RED for warnings.
const TEXT := Color("e6d8bb")
const RED := Color("e0806a")
const ART := "res://assets/ui/menu/"
## Title music (Suno, "Cursed Valley Beacon"): it plays, looping, while the menus outside a game
## are up, fading in and out; the "Musica" slider in the options sets its volume.
const MUSIC := "res://assets/audio/musica/menu.ogg"   # the KnightDay theme (tools/musica.py)
const MUSIC_FADE_IN := 2.5
const MUSIC_FADE_OUT := 1.2

var main: Node = null            # main.gd
var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _status: Label = null
var _theme: Theme
var _in_game := false
var _lobby_rows: VBoxContainer = null
var _lobby_hint: Label = null
var _lobby_bots: Label = null        # the host's bot count, between its - and + buttons
var _lobby_bot_less: Button = null
var _lobby_bot_more: Button = null
var _lobby_go: Button = null
var _lobby_diff: OptionButton = null    # the host's choice of difficulty (a new game)
var _lobby_diff_label: Label = null     # the difficulty, as the others (or a saved game) see it
var _confirm_delete := ""
var _music: AudioStreamPlayer = null
var _texs: Dictionary = {}        # path -> Texture2D
var _music_level := 0.0          # 0..1, faded toward 1 in the menus, 0 in a game


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_theme = _make_theme()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = _theme
	add_child(_root)
	if ResFile.exists(MUSIC):
		var stream := ResFile.ogg(MUSIC)
		if stream != null:
			stream.loop = true
			_music = AudioStreamPlayer.new()
			_music.stream = stream
			_music.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
			_music.volume_db = -80.0
			add_child(_music)


func _process(delta: float) -> void:
	if _music == null:
		return
	var want := visible and not _in_game
	_music_level = move_toward(_music_level, 1.0 if want else 0.0,
		delta / (MUSIC_FADE_IN if want else MUSIC_FADE_OUT))
	if _music_level <= 0.0:
		if _music.playing:
			_music.stop()   # back to the start next time
		return
	if not _music.playing:
		_music.play()
	_music.volume_db = linear_to_db(_music_level)


func _make_theme() -> Theme:
	# Like the title screen and the houses: words in the dark painting, gold only on what is chosen.
	var t := Theme.new()
	t.default_font = Ink.text_font(500)   # Alegreya, the book serif of the rest of the game
	t.default_font_size = 22
	var none := StyleBoxEmpty.new()
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 18
	pad.content_margin_right = 18
	pad.content_margin_top = 8
	pad.content_margin_bottom = 12
	t.set_stylebox("normal", "Button", pad)
	for st: String in ["hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(st, "Button", pad if st != "focus" else none)
	t.set_font("font", "Button", Ink.title_font(600))
	t.set_font_size("font_size", "Button", 21)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_hover_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(TEXT, 0.32))
	t.set_color("font_outline_color", "Button", Color(0.04, 0.03, 0.02, 0.9))
	t.set_constant("outline_size", "Button", 6)
	# Fields and choices: a faint well with a thin rule under it, gold when it has the focus.
	var well := _well(Color(TEXT, 0.28))
	var lit := _well(Color(GOLD, 0.85))
	for cls: String in ["LineEdit", "OptionButton"]:
		t.set_stylebox("normal", cls, well)
		t.set_stylebox("focus", cls, lit)
	t.set_stylebox("read_only", "LineEdit", well)
	for st: String in ["hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "OptionButton", lit)
	var dim := _well(Color(TEXT, 0.12))
	t.set_stylebox("disabled", "OptionButton", dim)
	for cls: String in ["LineEdit", "OptionButton"]:
		t.set_font("font", cls, Ink.text_font(600))
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, GOLD)
		t.set_color("font_focus_color", cls, GOLD)
		t.set_color("font_pressed_color", cls, GOLD)
		t.set_color("font_hover_pressed_color", cls, GOLD)
		t.set_color("font_disabled_color", cls, Color(TEXT, 0.35))
		t.set_constant("outline_size", cls, 0)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(GOLD, 0.3))
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.35))
	# Their list: the same dark, the chosen line in gold.
	var popup := _box_style(Color(0.05, 0.04, 0.035, 0.97), Color(GOLD, 0.35), 1)
	popup.set_content_margin_all(8)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", _box_style(Color(GOLD, 0.16), Color(0, 0, 0, 0), 0))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", GOLD)
	t.set_font("font", "PopupMenu", Ink.text_font(600))
	t.set_font_size("font_size", "PopupMenu", 20)
	# Check boxes: words as the labels, gold under the pointer.
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(st, "CheckBox", none)
	t.set_stylebox("focus", "CheckBox", _well(Color(GOLD, 0.85), false))
	t.set_font("font", "CheckBox", Ink.text_font(600))
	t.set_font_size("font_size", "CheckBox", 20)
	for c: String in ["font_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckBox", TEXT)
	t.set_color("font_hover_color", "CheckBox", GOLD)
	t.set_color("font_hover_pressed_color", "CheckBox", GOLD)
	t.set_constant("outline_size", "CheckBox", 0)
	t.set_color("font_color", "Label", TEXT)
	# Sliders: a hairline, gold as far as the value.
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(TEXT, 0.22)
	rail.content_margin_top = 1
	rail.content_margin_bottom = 1
	t.set_stylebox("slider", "HSlider", rail)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(GOLD, 0.75)
	fill.content_margin_top = 1
	fill.content_margin_bottom = 1
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(Color(TEXT)))
	t.set_icon("grabber_highlight", "HSlider", _knob(GOLD))
	t.set_stylebox("focus", "HSlider", none)
	# The panel: night, a thin gold line round it (another drawn just inside, by _screen).
	var panel := _box_style(Color(0.03, 0.025, 0.025, 0.8), Color(GOLD, 0.38), 1)
	panel.set_corner_radius_all(2)
	panel.shadow_color = Color(0, 0, 0, 0.55)
	panel.shadow_size = 28
	panel.content_margin_left = 48
	panel.content_margin_right = 48
	panel.content_margin_top = 34
	panel.content_margin_bottom = 34
	t.set_stylebox("panel", "PanelContainer", panel)
	# Scroll bars: a hairline.
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(TEXT, 0.08)
	bar.content_margin_left = 3
	bar.content_margin_right = 3
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(GOLD, 0.45)
	grab.set_corner_radius_all(2)
	grab.content_margin_left = 3
	grab.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", bar)
	for st: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, "VScrollBar", grab)
	return t


## A field's look: a faint dark well, a thin rule underneath (or all round: boxed).
static func _well(rule: Color, filled := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 0.95, 0.85, 0.05) if filled else Color(0, 0, 0, 0)
	s.border_color = rule
	if filled:
		s.border_width_bottom = 2
	else:
		s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## A slider's knob: a small diamond.
static func _knob(col: Color) -> Texture2D:
	var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			var d := absf(x - 8.5) + absf(y - 8.5)
			img.set_pixel(x, y, Color(col, clampf(8.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Loaded once: the title painting is 4K, and every screen redraws the backdrop.
func _tex(path: String) -> Texture2D:
	if not _texs.has(path):
		_texs[path] = ImageTexture.create_from_image(ResFile.image(path)) if ResFile.exists(path) else null
	return _texs[path]


static func _box_style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(10)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s


# --- Building blocks ------------------------------------------------------------------

## A new screen: the backdrop (the world map, darkened; over the game only a veil), and a
## parchment panel of this width in the middle.
func _screen(title: String, width: float = 520.0) -> VBoxContainer:
	for c in _root.get_children():
		c.queue_free()
	_status = null
	_lobby_rows = null
	_lobby_bots = null
	_lobby_diff = null
	_lobby_diff_label = null
	if _in_game:
		var veil := ColorRect.new()
		veil.color = Color(0, 0, 0, 0.55)
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.add_child(veil)
	else:
		_backdrop(Color(0.5, 0.47, 0.45))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(width, 0)
	var panel := _panel
	panel.draw.connect(func() -> void:   # a second gold line just inside the first, fainter
		panel.draw_rect(Rect2(Vector2(7, 7), panel.size - Vector2(14, 14)), Color(GOLD, 0.14), false, 1.0))
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_panel.add_child(_box)
	if not title.is_empty():
		var t := _label(title, 34, PAPER)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_override("font", Ink.title_font(700))
		t.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.9))
		t.add_theme_constant_override("outline_size", 6)
		_box.add_child(t)
		var rule := Control.new()   # under the title: a gold rule fading out both ways, a diamond in the middle
		rule.custom_minimum_size = Vector2(0, 16)
		rule.draw.connect(func() -> void:
			var c := Vector2(rule.size.x * 0.5, 6.0)
			var half := minf(220.0, rule.size.x * 0.42)
			for i in 14:
				var k := float(i) / 14.0
				rule.draw_line(c - Vector2(half * (1.0 - k), 0), c + Vector2(half * (1.0 - k), 0), Color(GOLD, 0.07), 1.5)
			rule.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), GOLD))
		_box.add_child(rule)
	return _box


## The title painting over the whole screen (darker behind the other screens), alive where its
## clip moves (anima.ogv through anima_maschera.png, made by tools/arte/village/animazioni/anima.py).
## Painting and clip share one box that covers the screen, so they stay aligned on any window.
func _backdrop(tint: Color) -> void:
	var still := _tex(ART + "sfondo.png")
	var box := AspectRatioContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch_mode = AspectRatioContainer.STRETCH_COVER
	box.ratio = float(still.get_width()) / still.get_height() if still != null else 16.0 / 9.0
	box.modulate = tint
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture = still
	box.add_child(bg)
	if not ResFile.exists(ART + "anima.ogv") or not ResFile.exists(ART + "anima_maschera.png") \
			or OS.get_environment("VILLAGE_ANIM") == "0":
		return
	var v := VideoStreamPlayer.new()
	var stream := VideoStreamTheora.new()
	stream.file = ART + "anima.ogv"
	v.stream = stream
	v.expand = true
	v.loop = true
	v.volume_db = -80.0
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform sampler2D mask : filter_linear;\nvoid fragment() { COLOR.a *= texture(mask, UV).r; }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("mask", _tex(ART + "anima_maschera.png"))
	v.material = m
	box.add_child(v)
	v.play()


func _label(text: String, size: int = 20, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, cb: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	b.pressed.connect(func() -> void: UiSound.play(self, "menu_scegli"))
	b.focus_entered.connect(func() -> void: UiSound.play(self, "menu_muovi"))
	b.mouse_entered.connect(func() -> void:
		if not b.has_focus():
			UiSound.play(self, "menu_muovi"))
	_underline(b)
	(parent if parent != null else _box).add_child(b)
	return b


## Under a button's words, when it is the one chosen (pointer, pad, or a toggle that is on): a thin
## gold rule fading out at both ends, and the two diamonds of the title screen while it has the eye.
func _underline(b: Button) -> void:
	b.draw.connect(func() -> void:
		if b.disabled:
			return
		var eye := b.has_focus() or b.is_hovered()
		var on := b.toggle_mode and b.button_pressed
		if not eye and not on:
			return
		var font := b.get_theme_font("font")
		var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		w = minf(w, b.size.x - 40.0)
		var c := b.size * 0.5
		var y := b.size.y - 6.0
		for i in 12:
			var k := float(i) / 12.0
			var half := (w * 0.5 + 18.0) * (1.0 - k)
			b.draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(GOLD, 0.09 if eye else 0.06), 1.5)
		if eye:
			for sx: float in [-1.0, 1.0]:
				var d := Vector2(c.x + sx * (w * 0.5 + 16.0), c.y - 2.0)
				b.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(4, 0), d + Vector2(0, 5), d + Vector2(-4, 0)]), GOLD))
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited, b.toggled]:
		sig.connect(func(_a: Variant = null) -> void: b.queue_redraw())


## The title screen's entries: no plate, words in the title font, a gold rule and two
## diamonds when chosen.
func _entry(b: Button) -> Button:
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_override("font", Ink.title_font(600))
	b.add_theme_font_size_override("font_size", 22)
	var none := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, none)
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.9))
	b.draw.connect(func() -> void:
		if b.disabled or not (b.has_focus() or b.is_hovered()):
			return
		var font := b.get_theme_font("font")
		var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		var c := b.size * 0.5
		var y := b.size.y - 7.0
		for i in 12:   # a thin gold rule fading out at both ends
			var k := float(i) / 12.0
			var half := (w * 0.5 + 24.0) * (1.0 - k)
			b.draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(GOLD, 0.08), 1.5)
		for sx: float in [-1.0, 1.0]:
			var d := Vector2(c.x + sx * (w * 0.5 + 22.0), c.y)
			b.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -6), d + Vector2(5, 0), d + Vector2(0, 6), d + Vector2(-5, 0)]), GOLD))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	return b


## A picture's silhouette in black, blurred (shrunk and grown back) and half see-through.
func _shadow_of(tex: Texture2D) -> Texture2D:
	var img := tex.get_image()
	if img == null:
		return null
	img = img.duplicate()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	img.resize(maxi(1, w / 12), maxi(1, h / 12), Image.INTERPOLATE_BILINEAR)
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, Color(0.01, 0.01, 0.02, minf(1.0, img.get_pixel(x, y).a * 1.3) * 0.75))
	img.resize(w / 2, h / 2, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)


var _pool_tex: Texture2D = null

## A dark oval fading to nothing, behind the title screen's words.
func _pool() -> Texture2D:
	if _pool_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.02, 0.03, 0.62))
		g.set_color(1, Color(0.02, 0.02, 0.03, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_pool_tex = t
	return _pool_tex


func _row(parent: Control = null) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	(parent if parent != null else _box).add_child(r)
	return r


func _name_field() -> LineEdit:
	_box.add_child(_label("Il nome del tuo cavaliere"))
	var e := LineEdit.new()
	e.max_length = 16
	e.text = Profile.player_name() if not Profile.player_name().is_empty() else "Cavaliere"
	_box.add_child(e)
	return e


func _add_status() -> void:
	_status = _label("", 18, RED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.visible = false
	_box.add_child(_status)


func set_status(msg: String) -> void:
	if _status != null:
		_status.text = msg
		_status.visible = not msg.is_empty()


func _focus_first() -> void:
	await get_tree().process_frame
	for c in _box.get_children():
		if c is Button and not (c as Button).disabled:
			(c as Button).grab_focus()
			return


static func when(unix: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(unix + Time.get_time_zone_from_system()["bias"] * 60))
	var months := ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"]
	return "%d %s, %02d:%02d" % [d["day"], Lingua.t(months[int(d["month"]) - 1]), d["hour"], d["minute"]]


static func describe(meta: Dictionary) -> String:
	var mins := int(float(meta.get("played", 0.0)) / 60.0)
	var seals := int(meta["seals"])
	return "%s · %s · %d min · %s" % [Lingua.t(MODE_NAMES.get(meta["mode"], meta["mode"])),
		Lingua.t("1 Sigillo") if seals == 1 else Lingua.t("%d Sigilli") % seals, mins, when(float(meta["saved_at"]))]


# --- Screens ---------------------------------------------------------------------------

func show_title(message: String = "") -> void:
	_in_game = false
	visible = true
	for c in _root.get_children():
		c.queue_free()
	_lobby_rows = null
	_lobby_bots = null
	_lobby_diff = null
	_lobby_diff_label = null
	_backdrop(Color.WHITE)
	# The right third of the painting is the dark sky: the logo and a column of plates there.
	var side := VBoxContainer.new()
	side.anchor_left = 0.6
	side.anchor_right = 0.97
	side.anchor_top = 0.04
	side.anchor_bottom = 0.97
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 10)
	_root.add_child(side)
	var logo := TextureRect.new()
	logo.texture = _tex(ART + "logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 160)
	if logo.texture == null:
		logo.queue_free()
		var t := _label(TITLE, 64, PAPER)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(t)
	else:
		# A soft dark shadow under the logo, so it stands off the sky instead of being stuck on it.
		var holder := Control.new()
		holder.custom_minimum_size = logo.custom_minimum_size
		side.add_child(holder)
		var shadow := TextureRect.new()
		shadow.texture = _shadow_of(logo.texture)
		shadow.expand_mode = logo.expand_mode
		shadow.stretch_mode = logo.stretch_mode
		shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shadow.offset_left = 4
		shadow.offset_top = 7
		shadow.offset_right = 4
		shadow.offset_bottom = 7
		holder.add_child(shadow)
		logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(logo)
	if Demo.on():
		var d := _label("Demo", 30, GOLD)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		d.add_theme_constant_override("outline_size", 6)
		side.add_child(d)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	side.add_child(gap)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(380, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	col.draw.connect(func() -> void:   # a soft dark pool behind the words, no box: the painting shows
		col.draw_texture_rect(_pool(), Rect2(-90, -40, col.size.x + 180, col.size.y + 80), false))
	side.add_child(col)
	_box = col
	# Words cut in the sky, lit gold under the mouse or the pad; the first is the last game, if any.
	var last := Saves.latest()
	var go_on := _entry(_button("Continua", func() -> void: main.menu_resume(last)))
	go_on.disabled = last.is_empty()   # no game of his to carry on: there, but grey
	_entry(_button("Nuova partita", show_new_game))
	var load_b := _entry(_button("Carica partita", show_saves))
	load_b.disabled = Saves.list().is_empty()
	if not Demo.on():
		_entry(_button("Partecipa", show_join))
	elif not Demo.STEAM_URL.is_empty():
		_entry(_button("Lista dei desideri su Steam", func() -> void: OS.shell_open(Demo.STEAM_URL)))
	_entry(_button("Opzioni", show_options.bind(show_title)))
	_entry(_button("Esci", func() -> void: main.menu_quit()))
	_status = _label("", 18, GOLD)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_status.add_theme_constant_override("outline_size", 5)
	_status.visible = false
	col.add_child(_status)
	set_status(message)
	_focus_first()


func show_new_game() -> void:
	_screen("Nuova partita", 620)
	var name_edit := _name_field()
	if not Demo.on():
		_box.add_child(_label("Modalità"))
	var group := ButtonGroup.new()
	var chosen := ["bot"]
	var desc := _label(MODE_TEXT["bot"], 17, Color(TEXT, 0.8))
	var r := _row()
	if Demo.on():   # the demo is played alone: no choice
		chosen[0] = "solo"
		desc.text = "Demo: le Rovine sono aperte, le altre terre ti aspettano nel gioco completo. La partita si salva da sola."
		r.visible = false
	for m: String in ["solo", "bot", "amici"]:
		var b := Button.new()
		b.text = MODE_NAMES[m]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = m == chosen[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		b.toggled.connect(func(on: bool) -> void:
			if on:
				chosen[0] = m
				desc.text = MODE_TEXT[m])
		b.focus_entered.connect(func() -> void: UiSound.play(self, "menu_muovi"))
		_underline(b)
		r.add_child(b)
	desc.custom_minimum_size = Vector2(0, 52)
	_box.add_child(desc)
	var r2 := _row()
	_button("Indietro", show_title, r2)
	var go := _button("Inizia", func() -> void:
		var n := name_edit.text.strip_edges()
		if n.is_empty():
			set_status("Scegli un nome per il tuo cavaliere.")
			return
		Profile.set_player_name(n)
		main.menu_new_game(str(chosen[0]), n), r2)
	_add_status()
	go.grab_focus.call_deferred()


## Height of a row in the saved games list.
const SAVE_ROW := 92


func show_saves() -> void:
	_screen("Partite salvate", 720)
	var list := Saves.list()
	if list.is_empty():
		_box.add_child(_label("Nessuna partita salvata."))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, mini(list.size(), 4) * (SAVE_ROW + 10))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	scroll.add_child(rows)
	for meta: Dictionary in list:
		var id := str(meta["id"])
		# Every row as tall as the others: three lines that never wrap (cut with "…", whole in the tooltip).
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.custom_minimum_size.y = SAVE_ROW
		rows.add_child(line)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 0)
		line.add_child(info)
		var mins := int(float(meta.get("played", 0.0)) / 60.0)
		var seals := int(meta["seals"])
		var head := "%s · %s · %d min" % [Lingua.t(MODE_NAMES.get(meta["mode"], meta["mode"])),
			Lingua.t("1 Sigillo") if seals == 1 else Lingua.t("%d Sigilli") % seals, mins]
		head += tr("  — finita") if bool(meta.get("finished", false)) else ""
		var who: Array = (meta.get("knights", []) as Array).map(func(k: Dictionary) -> String:
			return "%s%s" % [k["name"], tr(" (bot)") if bool(k.get("bot", false)) else ""])
		for t: Array in [[head, 19, TEXT], [when(float(meta["saved_at"])), 16, Color(TEXT, 0.85)],
				[", ".join(who), 15, Color(TEXT, 0.7)]]:
			var l := _label(t[0], t[1], t[2])
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.tooltip_text = l.text
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			info.add_child(l)
		var play := Button.new()
		play.text = "Riprendi"
		play.disabled = bool(meta.get("finished", false))
		play.pressed.connect(func() -> void: main.menu_resume(id))
		_underline(play)
		line.add_child(play)
		var del := Button.new()
		del.text = "Sicuro?" if _confirm_delete == id else "Cancella"
		del.pressed.connect(func() -> void:
			if _confirm_delete == id:
				Saves.remove(id)
				_confirm_delete = ""
			else:
				_confirm_delete = id
			show_saves())
		_underline(del)
		line.add_child(del)
	_button("Indietro", func() -> void:
		_confirm_delete = ""
		show_title())
	_focus_first()


func show_join() -> void:
	_screen("Partecipa", 520)
	var name_edit := _name_field()
	_box.add_child(_label("Indirizzo di chi ospita"))
	var addr := LineEdit.new()
	addr.text = str(Settings.get_value("address"))
	addr.placeholder_text = "per esempio 192.168.1.20"
	_box.add_child(addr)
	_box.add_child(_label("Con Steam aperto entri dagli inviti degli amici, o da «Partecipa» accanto al loro nome nella lista amici di Steam." \
		if SteamLink.on() else "Con Steam entrerai dagli inviti degli amici.", 16, Color(TEXT, 0.7)))
	var games := SteamLink.friend_games()   # friends hosting or playing a game now: one button each
	if not games.is_empty():
		_box.add_child(_label("Partite dei tuoi amici"))
		for g: Dictionary in games:
			_button(str(g["name"]), func() -> void:
				var n := name_edit.text.strip_edges()
				if not n.is_empty():
					Profile.set_player_name(n)
				main.menu_join_steam(int(g["lobby"])))
	var r := _row()
	_button("Indietro", show_title, r)
	var go := _button("Entra", func() -> void:
		var n := name_edit.text.strip_edges()
		var a := addr.text.strip_edges()
		if n.is_empty() or a.is_empty():
			set_status("Servono il nome e l'indirizzo.")
			return
		Profile.set_player_name(n)
		Settings.set_value("address", a)
		set_status(tr("Connessione a %s...") % a)
		main.menu_join(a, n), r)
	_add_status()
	go.grab_focus.call_deferred()


## The friend's game wants a password (wrong: the one typed was not it).
func show_password(wrong: bool) -> void:
	_screen("Password", 520)
	_box.add_child(_label("Questa partita ha una password." if not wrong else "Password sbagliata: riprova."))
	var pw := LineEdit.new()
	pw.secret = true
	pw.max_length = 24
	_box.add_child(pw)
	var r := _row()
	_button("Indietro", show_title, r)
	var go := _button("Entra", func() -> void:
		if pw.text.strip_edges().is_empty():
			return
		set_status("Entro nella partita dell'amico...")
		main.menu_join_password(pw.text), r)
	pw.text_submitted.connect(func(_t: String) -> void: go.pressed.emit())
	_add_status()
	pw.grab_focus.call_deferred()


## The options' left column: every name as wide as the longest, so every choice starts and ends alike.
const LABEL_W := 250.0

func show_options(back: Callable) -> void:
	_screen("Opzioni", 620)
	# The options scroll (a pad's focus pulls the one it is on into view); the buttons at the foot
	# stay in sight. The rows below go into `inner` through _box, which points back at the panel after.
	var outer := _box
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	outer.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 4)
	scroll.add_child(inner)
	_box = inner
	var rl := _row()
	var ll := _label("Lingua")
	ll.custom_minimum_size = Vector2(LABEL_W, 0)
	rl.add_child(ll)
	var lang := OptionButton.new()
	lang.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # each language in its own words
	lang.add_item(tr("Automatica") + " (" + Lingua.LANGS[Lingua.resolve(Lingua.AUTO)] + ")")
	lang.set_item_metadata(0, Lingua.AUTO)
	for code: String in Lingua.LANGS:
		lang.add_item(Lingua.LANGS[code])
		lang.set_item_metadata(lang.item_count - 1, code)
		if code == str(Settings.get_value("lingua")):
			lang.selected = lang.item_count - 1
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang.item_selected.connect(func(i: int) -> void:
		Settings.set_value("lingua", str(lang.get_item_metadata(i)))
		show_options(back))   # rebuilt: the texts made with % are written in the new language
	rl.add_child(lang)
	var rd := _row()
	var dl := _label("Difficoltà")
	dl.custom_minimum_size = Vector2(LABEL_W, 0)
	rd.add_child(dl)
	var diff := OptionButton.new()
	for key: String in Difficulty.NAMES:
		diff.add_item(Difficulty.NAMES[key])
		diff.set_item_metadata(diff.item_count - 1, key)
		if key == str(Settings.get_value("difficolta")):
			diff.selected = diff.item_count - 1
	diff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diff.item_selected.connect(func(i: int) -> void: Settings.set_value("difficolta", str(diff.get_item_metadata(i))))
	rd.add_child(diff)
	var locked: String = main.locked_difficulty() if main != null else ""
	if not locked.is_empty():   # a game with friends: its own difficulty, fixed when it was made
		for i in diff.item_count:
			if str(diff.get_item_metadata(i)) == locked:
				diff.selected = i
		diff.disabled = true
	_box.add_child(_label("Vale per mostri e cavalieri bot, dallo scontro dopo. Con altri conta quella di chi ospita." if locked.is_empty() \
		else "In questa partita con amici la difficoltà è stata scelta alla creazione e non si cambia.", 14, Color(TEXT, 0.7)))
	for key: String in ["volume", "music", "effects"]:
		var r := _row()
		var l := _label({"volume": "Volume generale", "music": "Musica", "effects": "Effetti"}[key])
		l.custom_minimum_size = Vector2(LABEL_W, 0)
		r.add_child(l)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 100
		s.step = 5
		s.value = int(Settings.get_value(key))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var n := _label(str(int(s.value)))
		n.custom_minimum_size = Vector2(44, 0)
		s.value_changed.connect(func(v: float) -> void:
			n.text = str(int(v))
			Settings.set_value(key, int(v)))
		r.add_child(s)
		r.add_child(n)
	var full := CheckBox.new()
	full.text = "Schermo intero"
	full.button_pressed = bool(Settings.get_value("fullscreen"))
	full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var checks := _row()   # both boxes on one line: the screen must fit in 720 px with the hand choice
	checks.add_child(full)
	var r2 := _row()
	var wl := _label("Finestra")
	wl.custom_minimum_size = Vector2(LABEL_W, 0)
	r2.add_child(wl)
	var win := OptionButton.new()
	for sz: Vector2i in Settings.WINDOWS:
		win.add_item("%d × %d" % [sz.x, sz.y])
	win.selected = int(Settings.get_value("window"))
	win.disabled = full.button_pressed
	win.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win.item_selected.connect(func(i: int) -> void: Settings.set_value("window", i))
	r2.add_child(win)
	full.toggled.connect(func(on: bool) -> void:
		win.disabled = on
		Settings.set_value("fullscreen", on))
	var vs := CheckBox.new()
	vs.text = "Sincronia verticale (vsync)"
	vs.button_pressed = bool(Settings.get_value("vsync"))
	vs.toggled.connect(func(on: bool) -> void: Settings.set_value("vsync", on))
	vs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	checks.add_child(vs)
	var rh := _row()
	var hl := _label("Sei destrorso o mancino?")
	hl.custom_minimum_size = Vector2(LABEL_W, 0)
	rh.add_child(hl)
	var hand := OptionButton.new()
	for key: String in Controls.HANDS:
		hand.add_item(Controls.HANDS[key])
		hand.set_item_metadata(hand.item_count - 1, key)
		if key == Controls.hand:
			hand.selected = hand.item_count - 1
	hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(hand)
	hand.item_selected.connect(func(i: int) -> void: Settings.set_value("mano", str(hand.get_item_metadata(i))))
	_box = outer
	var foot := _row()
	_button("Mappa comandi", show_controls_map.bind(show_options.bind(back)), foot)
	_button("Indietro", back, foot).grab_focus.call_deferred()   # in a row: _focus_first() looks only at the panel's own buttons
	_fit_scroll.call_deferred(scroll, inner)


## A ScrollContainer asks for no height of its own: as tall as what it holds, as long as the panel
## still fits on the screen (then it scrolls). The screen is always 1280x720 (stretch "keep").
func _fit_scroll(scroll: ScrollContainer, inner: Control) -> void:
	if not is_instance_valid(scroll):
		return
	var screen := get_viewport().get_visible_rect().size.y
	scroll.custom_minimum_size.y = 0.0
	var rest := _panel.get_combined_minimum_size().y   # the panel without the options
	scroll.custom_minimum_size.y = clampf(inner.get_combined_minimum_size().y, 120.0, maxf(120.0, screen - rest - 8.0))


## The control charts: the keyboard of the hand chosen in Opzioni, the PlayStation pad and the Xbox
## pad (in a fight, and on the map and in the backpack), in the game's language.
func show_controls_map(back: Callable, page: String = "tastiera") -> void:
	_screen("Mappa comandi", 1180)
	var tabs := _row()
	for p: Array in [["tastiera", "Tastiera"], ["ps", "Pad PlayStation"], ["xbox", "Pad Xbox"]]:
		var b := _button(p[1], show_controls_map.bind(back, p[0]), tabs)
		b.toggle_mode = p[0] == page   # the page shown: its tab underlined in gold
		b.button_pressed = p[0] == page
	var pics := _row()
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	var names: Array = ["tastiera_" + Controls.hand] if page == "tastiera" else ["pad_%s_scontro" % page, "pad_%s_mappa" % page]
	for n: String in names:
		var r := TextureRect.new()
		r.texture = _tex(Controls.chart(n))
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(660, 440) if names.size() == 1 else Vector2(560, 373)
		pics.add_child(r)
	# The fight's turn / step back rule, under the charts (they do not show it yet).
	var turn_keys := "A/D" if Controls.hand == "destra" else tr("frecce")
	var rule := {"tastiera": tr("In combattimento: %s gira il cavaliere, Shift + %s arretra senza girarsi.") % [turn_keys, turn_keys],
		"ps": "In combattimento: levetta a sinistra o a destra gira il cavaliere, L2 + levetta arretra senza girarsi.",
		"xbox": "In combattimento: levetta a sinistra o a destra gira il cavaliere, LT + levetta arretra senza girarsi."}
	_box.add_child(_label(rule[page], 17, Color(TEXT, 0.85)))
	_button("Indietro", back)
	_focus_first()


# --- Waiting room (a game with friends, before it starts) -----------------------------------

## rows: [{"name", "note", "here": bool}] four seats; addresses: where friends can reach the host
## (empty on a friend's screen); host_name: who starts the game. lobby (host only): {"players": how
## many are in, "min": how many it takes to start, "bots": the bots that come in (-1: a saved game,
## no choice), "bots_max": the empty seats}.
func show_lobby(is_host: bool, rows: Array, addresses: Array, host_name: String, lobby: Dictionary = {}) -> void:
	if _lobby_rows == null:
		_screen("Sala d'attesa", 640)
		if is_host and SteamLink.on():
			_box.add_child(_label("Invita gli amici da Steam: entrano da soli, oppure con «Partecipa» accanto al tuo nome nella lista amici.", 17, Color(TEXT, 0.8)))
		elif is_host:
			var hint := tr("Gli amici scelgono Partecipa e scrivono il tuo indirizzo: %s") % (", ".join(addresses) if not addresses.is_empty() else tr("il tuo indirizzo di rete"))
			_box.add_child(_label(hint, 17, Color(TEXT, 0.8)))
		_lobby_rows = VBoxContainer.new()
		_lobby_rows.add_theme_constant_override("separation", 6)
		_box.add_child(_lobby_rows)
		if is_host and int(lobby.get("bots", -1)) >= 0:   # how many bots: - N +
			var b := _row()
			_lobby_bot_less = _button("−", func() -> void: main.menu_lobby_bots(-1), b)
			_lobby_bots = _label("", 20)
			_lobby_bots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_lobby_bots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_child(_lobby_bots)
			b.move_child(_lobby_bots, 1)
			_lobby_bot_more = _button("+", func() -> void: main.menu_lobby_bots(1), b)
		# The difficulty: the host chooses it for a new game; then it is the game's, for good.
		var rd := _row()
		var dl := _label("Difficoltà")
		dl.custom_minimum_size = Vector2(LABEL_W, 0)
		rd.add_child(dl)
		if is_host and not bool(lobby.get("difficulty_fixed", false)):
			_lobby_diff = OptionButton.new()
			for key: String in Difficulty.NAMES:
				_lobby_diff.add_item(Difficulty.NAMES[key])
				_lobby_diff.set_item_metadata(_lobby_diff.item_count - 1, key)
			_lobby_diff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_lobby_diff.item_selected.connect(func(i: int) -> void: main.menu_lobby_difficulty(str(_lobby_diff.get_item_metadata(i))))
			rd.add_child(_lobby_diff)
		else:   # a friend's screen, or a saved game: the game's, shown
			_lobby_diff_label = _label("", 20)
			_lobby_diff_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			_lobby_diff_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rd.add_child(_lobby_diff_label)
		if not bool(lobby.get("difficulty_fixed", false)):
			_box.add_child(_label("Si sceglie ora e resta questa per tutta la partita: poi nessuno la cambia.", 14, Color(TEXT, 0.7)))
		if is_host:   # the password: empty, every friend with the invite or the address comes in
			_box.add_child(_label("Password"))
			var pw := LineEdit.new()
			pw.max_length = 24
			pw.text = str(lobby.get("password", ""))
			pw.placeholder_text = tr("Password (facoltativa)")
			pw.text_changed.connect(func(t: String) -> void: main.menu_lobby_password(t))
			_box.add_child(pw)
		_lobby_hint = _label("", 17, Color(TEXT, 0.8))
		_box.add_child(_lobby_hint)
		var r := _row()
		_button("Esci", func() -> void: main.menu_leave_lobby(), r)
		if is_host and SteamLink.on():
			_button("Invita amici", SteamLink.invite, r)
		if is_host:
			_lobby_go = _button("Avvia la partita", func() -> void: main.menu_start_lobby(), r)
			_lobby_go.grab_focus.call_deferred()
		_add_status()
	for c in _lobby_rows.get_children():
		c.queue_free()
	for i in rows.size():
		var row: Dictionary = rows[i]
		var line := HBoxContainer.new()
		_lobby_rows.add_child(line)
		var mark := _label("●" if bool(row["here"]) else "○", 22, Color("8fbf73") if bool(row["here"]) else Color(TEXT, 0.4))
		mark.custom_minimum_size = Vector2(30, 0)
		line.add_child(mark)
		var n := _label(str(row["name"]), 22)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		n.custom_minimum_size = Vector2(240, 0)
		line.add_child(n)
		var home := int(row.get("home", -1))
		if home >= 0 and home < WorldSim.HOUSES.size():   # the house he chose
			var house := _label(WorldSim.HOUSES[home], 19, KnightView.PALETTE[home].lightened(0.25))
			house.autowrap_mode = TextServer.AUTOWRAP_OFF
			house.custom_minimum_size = Vector2(130, 0)
			line.add_child(house)
		var note := _label(str(row["note"]), 17, Color(TEXT, 0.7))
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(note)
	var choosing := bool(lobby.get("choosing", false))
	var diff_key := str(lobby.get("difficulty", ""))
	if _lobby_diff != null:
		for i in _lobby_diff.item_count:
			if str(_lobby_diff.get_item_metadata(i)) == diff_key:
				_lobby_diff.selected = i
		_lobby_diff.disabled = choosing
	if _lobby_diff_label != null:
		_lobby_diff_label.text = tr(Difficulty.NAMES.get(diff_key, diff_key))
	if not is_host:
		_lobby_hint.text = "Gli altri scelgono la casata: la partita comincia quando hanno scelto tutti." if choosing \
			else tr("Aspetta che %s avvii la partita.") % host_name
		return
	var ready := int(lobby.get("players", 1)) >= int(lobby.get("min", 2))
	_lobby_go.disabled = not ready or choosing
	if _lobby_bots != null:
		var bots := int(lobby.get("bots", 0))
		_lobby_bots.text = tr("Bot: %d") % bots
		_lobby_bot_less.disabled = bots <= 0 or choosing
		_lobby_bot_more.disabled = bots >= int(lobby.get("bots_max", 0)) or choosing
	if choosing:
		_lobby_hint.text = "Gli altri scelgono la casata: la partita comincia quando hanno scelto tutti."
	else:
		_lobby_hint.text = "Chi arriva dopo l'avvio entra lo stesso." if ready \
			else "Servono almeno due giocatori: aspetta che entri un amico."


# --- In-game menu ---------------------------------------------------------------------

## friends: the host of a game with friends (he can call them in); addresses: where they reach him
## without Steam.
## training: "lezione" or "prova" in the Castellano's arena (main.gd), which adds a way out of it.
func show_pause(is_host: bool, paused_game: bool, friends := false, addresses: Array = [], training := "") -> void:
	_in_game = true
	visible = true
	_screen("Pausa" if paused_game else "Menu", 420)
	_button("Riprendi", func() -> void: main.menu_close_pause())
	if training == "lezione":
		_button("Abbandona tutorial", func() -> void: main.menu_leave_training())
	elif training == "prova":
		_button("Abbandona la prova", func() -> void: main.menu_leave_training())
	_button("Opzioni", show_options.bind(func() -> void: show_pause(is_host, paused_game, friends, addresses, training)))
	if friends and SteamLink.on():
		_button("Invita amici", SteamLink.invite)
	elif friends and not addresses.is_empty():
		_box.add_child(_label(tr("Gli amici entrano con Partecipa e il tuo indirizzo: %s") % ", ".join(addresses), 16, Color(TEXT, 0.7)))
	if is_host:
		var saved := _label("La partita si salva da sola.", 16, Color(TEXT, 0.7))
		saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(saved)
		_button("Salva ed esci al menu", func() -> void: main.menu_exit_to_title())
	else:
		_button("Esci al menu", func() -> void: main.menu_exit_to_title())
	_button("Esci dal gioco", func() -> void: main.menu_quit())
	_focus_first()


## The demo's last screen (main.demo_over): the game waits under it.
func show_demo_end() -> void:
	_in_game = true
	visible = true
	_screen("Fine della demo", 640)
	var t := _label("Hai preso il Sigillo delle Rovine e battuto chi ti aspettava. Palude, Foresta e Monti, i loro mostri e l'Osservatorio ti aspettano nel gioco completo.", 19)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	var thanks := _label("Grazie per aver giocato.", 19, Color(TEXT, 0.75))
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(thanks)
	if not Demo.STEAM_URL.is_empty():
		_button("Lista dei desideri su Steam", func() -> void: OS.shell_open(Demo.STEAM_URL))
	_button("Continua a esplorare le Rovine", func() -> void: main.menu_close_pause())
	_button("Esci al menu", func() -> void: main.menu_exit_to_title())
	_focus_first()


func hide_menu() -> void:
	visible = false
	for c in _root.get_children():
		c.queue_free()
	_lobby_rows = null
	_lobby_bots = null
	_lobby_diff = null
	_lobby_diff_label = null
	_status = null

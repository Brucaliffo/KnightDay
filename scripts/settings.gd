extends RefCounted
const Lingua = preload("res://scripts/lingua.gd")
const Controls = preload("res://scripts/controls.gd")
## Player options, kept in user://opzioni.cfg and applied at start and whenever they change:
## volumes (general, music, effects: 0-100), full screen, window size, vsync, the last address
## joined, the language ("" = the system's, scripts/lingua.gd), the keyboard hand (scripts/controls.gd). The player's name lives in profile.gd.

const PATH := "user://opzioni.cfg"


## Each player's own options. KNIGHT_PROFILE (two players on one computer, for tests) keeps a file
## of its own, so one window's language or volume does not reach the other.
static func _path() -> String:
	var who := OS.get_environment("KNIGHT_PROFILE").validate_filename()
	return PATH if who.is_empty() else "user://opzioni_%s.cfg" % who
const DEFAULTS := {"volume": 80, "music": 70, "effects": 80, "fullscreen": false,
	"window": 0, "vsync": true, "address": "127.0.0.1", "lingua": "", "difficolta": "medio", "mano": "destra"}
const WINDOWS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const BUSES := {"music": "Musica", "effects": "Effetti"}


static func get_value(key: String) -> Variant:
	var c := ConfigFile.new()
	c.load(_path())
	return c.get_value("options", key, DEFAULTS[key])


static func set_value(key: String, v: Variant) -> void:
	var c := ConfigFile.new()
	c.load(_path())
	c.set_value("options", key, v)
	c.save(_path())
	apply()


## The music and effects buses (sent to Master), made at start if the project has none.
static func ensure_buses() -> void:
	for key: String in BUSES:
		var bus: String = BUSES[key]
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


static func _db(v: int) -> float:
	return linear_to_db(clampf(v / 100.0, 0.0, 1.0)) if v > 0 else -80.0


static func apply() -> void:
	Lingua.apply(str(get_value("lingua")))
	Controls.apply(str(get_value("mano")))
	ensure_buses()
	AudioServer.set_bus_volume_db(0, _db(int(get_value("volume"))))
	for key: String in BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUSES[key]), _db(int(get_value(key))))
	if DisplayServer.get_name() == "headless":
		return
	# Recording a video (--write-movie): keep the window it was started with (its size is the
	# movie's; for 1080p an override.cfg with window/size/window_width_override=1920 and _height_=1080).
	if not Engine.get_write_movie_path().is_empty():
		# Kept on top: a covered window is not drawn on macOS, and the movie would repeat its
		# last frame for as long as it stays hidden.
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(get_value("vsync")) else DisplayServer.VSYNC_DISABLED)
	if bool(get_value("fullscreen")):
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size: Vector2i = WINDOWS[clampi(int(get_value("window")), 0, WINDOWS.size() - 1)]
		var screen := DisplayServer.screen_get_usable_rect()
		size = Vector2i(mini(size.x, screen.size.x), mini(size.y, screen.size.y))
		if DisplayServer.window_get_size() != size:
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)

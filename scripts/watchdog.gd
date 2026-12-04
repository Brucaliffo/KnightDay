extends RefCounted
## Watches the game from a thread of its own: if no frame goes by for STUCK seconds, it writes
## what the game was last doing (`step`, set at the start of each big piece of a frame) to the
## terminal and to user://blocco.txt. "motore" means all the game's code for that frame had
## run: the engine itself (drawing, the video, audio) is what stopped.

const STUCK := 4.0

static var step := "avvio"
static var who := 0              # which knight, when it is one (a bot thinking)
static var _thread: Thread
static var _stop := false


static func start() -> void:
	if _thread != null:
		return
	_stop = false
	_thread = Thread.new()
	_thread.start(_watch)


static func stop() -> void:
	if _thread == null:
		return
	_stop = true
	_thread.wait_to_finish()
	_thread = null


static func _watch() -> void:
	var last := Engine.get_process_frames()
	var since := Time.get_ticks_msec()
	var told := false
	while not _stop:
		OS.delay_msec(250)
		var f := Engine.get_process_frames()
		if f != last:
			if told:
				print("[blocco] ripartito dopo %.1f s" % ((Time.get_ticks_msec() - since) / 1000.0))
			last = f
			since = Time.get_ticks_msec()
			told = false
		elif not told and Time.get_ticks_msec() - since > STUCK * 1000:
			told = true
			var msg := "[blocco] il gioco è fermo da %.0f s al frame %d; ultimo passo: %s%s" % [STUCK, f, step,
				(" (cavaliere %d)" % who) if who != 0 else ""]
			print(msg)
			var file := FileAccess.open("user://blocco.txt", FileAccess.WRITE)
			if file != null:
				file.store_line(Time.get_datetime_string_from_system() + " " + msg)

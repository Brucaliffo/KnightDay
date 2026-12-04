extends Node
const ResFile = preload("res://scripts/res_file.gd")
## The map's own sounds around the knight (ElevenLabs takes, tools/suoni_elevenlabs.py), on top of
## each zone's loop (world_view.gd _update_ambience):
##   passi_<zona> / zoccoli_<zona>: his steps or his horse's on that ground (mud, stone, leaves, snow),
##     a loop heard only while he moves (passi / zoccoli where a zone has none);
##   sguaina: he draws his sword on the map as a fight begins;
##   a lair's monster growling (its own verso.ogg), louder as he comes near the lair;
##   nitrito: he mounts a horse;  sigillo: a Seal more in his pack;  rinascita: he is back after a defeat;
##   castello: the life of a castle (banners, a smith, voices), near any of the four;
##   sparsi/<zona>_<what>.ogg: now and then, one of the zone the camera looks at (a woodpecker, an eagle...).
## world_view.gd calls update() every frame with what it knows; nothing here touches the game.

const WorldSim = preload("res://scripts/world_sim.gd")
const MonsterVoice = preload("res://scripts/monster_voice.gd")
const Monsters = preload("res://scripts/monsters.gd")

const DIR := "res://assets/audio/mappa/"
const STEP_DB := -10.0           # the loops are normalised to -26 / -24 LUFS
const STEP_FADE := 0.25          # s: steps stop soon after he does
const CASTLE_DB := -8.0
const CASTLE_NEAR := 1300.0      # px from a castle where its sound is full...
const CASTLE_FAR := 2200.0       # ...and where it is gone
const ONE_SHOT_DB := -4.0
const SCATTER_DB := -6.0
const SCATTER_EVERY := Vector2(14.0, 32.0)   # s between two of a zone's scattered sounds
const LAIR_HEARD := 900.0        # px from a lair where its monster begins to be heard
const LAIR_DB := -6.0            # at the lair's mouth; -30 dB at LAIR_HEARD
const LAIR_EVERY := Vector2(4.0, 9.0)

var _steps: Dictionary = {}     # "passi_<zona>" / "zoccoli_<zona>" (or plain) -> its loop
var _lair: AudioStreamPlayer
var _lair_in := 2.0
var _castle: AudioStreamPlayer
var _once: AudioStreamPlayer
var _scatter: AudioStreamPlayer
var _scattered: Dictionary = {}  # zone -> Array of streams
var _scatter_in := 8.0
var _was := {}                   # what update() saw last time: mounted, seals, dead


func _ready() -> void:
	for k: String in ["passi", "zoccoli"]:
		_steps[k] = _loop(k)
		for z: String in WorldSim.ZONES:
			if ResFile.exists(DIR + k + "_" + z + ".ogg"):
				_steps[k + "_" + z] = _loop(k + "_" + z)
	_lair = _player()
	_castle = _loop("castello")
	_once = _player()
	_scatter = _player()
	var sdir := DIR + "sparsi/"
	if DirAccess.dir_exists_absolute(sdir):
		for f in ResFile.list(sdir):
			if f.get_extension() != "ogg":
				continue
			var zone := f.get_slice("_", 0)
			var s := ResFile.ogg(sdir + f)
			if s != null:
				if not _scattered.has(zone):
					_scattered[zone] = []
				(_scattered[zone] as Array).append(s)


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	add_child(p)
	return p


func _loop(name: String) -> AudioStreamPlayer:
	var p := _player()
	var path := DIR + name + ".ogg"
	if ResFile.exists(path):
		var s := ResFile.ogg(path)
		if s != null:
			s.loop = true
			p.stream = s
	p.volume_db = -80.0
	p.set_meta("level", 0.0)
	return p


## A sound heard once: nitrito, sigillo, rinascita.
func once(name: String) -> void:
	var path := DIR + name + ".ogg"
	if not ResFile.exists(path):
		return
	_once.stream = ResFile.ogg(path)
	_once.volume_db = ONE_SHOT_DB
	_once.play()


## active: the map is on screen and he is free on it; moving / mounted / seals / dead / fighting: my knight;
## at: where the camera looks; zone: its zone; in_town: a shop is open (everything drops low);
## lair: the monster kind of the nearest open lair and how far it is ("" when none is near).
func update(delta: float, active: bool, moving: bool, mounted: bool, seals: int, dead: bool, fighting: bool,
		at: Vector2, zone: String, in_town: bool, lair := "", lair_dist := INF) -> void:
	if not _was.is_empty():
		if fighting and not bool(_was["fighting"]):
			once("sguaina")
		elif mounted and not bool(_was["mounted"]):
			once("nitrito")
		elif seals > int(_was["seals"]):
			once("sigillo")
		elif bool(_was["dead"]) and not dead:
			once("rinascita")
	_was = {"mounted": mounted, "seals": seals, "dead": dead, "fighting": fighting}
	var going := active and moving and not in_town
	var kind := "zoccoli" if mounted else "passi"
	var on: String = kind + "_" + zone if _steps.has(kind + "_" + zone) else kind
	for k: String in _steps:
		_fade(_steps[k], 1.0 if going and k == on else 0.0, STEP_DB, delta / STEP_FADE)
	_growl(delta, lair if active and not in_town else "", lair_dist)
	var near := INF
	for c: Vector2 in WorldSim.CASTLES:
		near = minf(near, at.distance_to(c))
	var castle := clampf((CASTLE_FAR - near) / (CASTLE_FAR - CASTLE_NEAR), 0.0, 1.0) if active else 0.0
	_fade(_castle, castle * (0.4 if in_town else 1.0), CASTLE_DB, delta / 2.0)
	if not active or in_town or not _scattered.has(zone):
		return
	_scatter_in -= delta
	if _scatter_in <= 0.0:
		_scatter_in = randf_range(SCATTER_EVERY.x, SCATTER_EVERY.y)
		if not _scatter.playing:
			_scatter.stream = (_scattered[zone] as Array).pick_random()
			_scatter.volume_db = SCATTER_DB + randf_range(-4.0, 0.0)   # near or far
			_scatter.pitch_scale = randf_range(0.95, 1.05)
			_scatter.play()


func _fade(p: AudioStreamPlayer, want: float, db: float, step: float) -> void:
	if p.stream == null:
		return
	var level := move_toward(float(p.get_meta("level")), want, step)
	p.set_meta("level", level)
	p.volume_db = db + linear_to_db(level) if level > 0.001 else -80.0
	if level > 0.0 and not p.playing:
		p.play(randf() * p.stream.get_length())
	elif level <= 0.0 and p.playing:
		p.stop()


## Now and then the lair's monster, from inside: louder the nearer he is, never on top of itself.
func _growl(delta: float, kind: String, dist: float) -> void:
	if kind.is_empty() or dist > LAIR_HEARD:
		_lair_in = minf(_lair_in, 1.5)   # the first growl comes soon after he gets near
		return
	_lair_in -= delta
	if _lair_in > 0.0 or _lair.playing:
		return
	_lair_in = randf_range(LAIR_EVERY.x, LAIR_EVERY.y)
	var bank := MonsterVoice.load_bank(Monsters.ART_DIR + kind + "/suoni/")
	var calls: Array = bank.get("verso", bank.get("carica", []))
	if calls.is_empty():
		return
	_lair.stream = calls.pick_random()
	_lair.volume_db = lerpf(LAIR_DB, -30.0, clampf(dist / LAIR_HEARD, 0.0, 1.0))
	_lair.pitch_scale = randf_range(0.92, 1.0)
	_lair.play()

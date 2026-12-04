extends Node
const ResFile = preload("res://scripts/res_file.gd")
## The game's music (assets/audio/musica/, tools/musica.py, docs/musiche_suno.md) on the "Musica" bus.
## Whoever knows what is going on asks for a track on its layer: the fight (game.gd), the town
## (village.gd: the castle, the tavern), the map (world_view.gd: the zone, the Observatory).
## The highest layer with a track is heard; the others wait paused, so going back to the map picks
## its music up where it was. A sting (victory, defeat) plays once over a silence of the loops.
## The main menu has its own music (menus.gd).
##
## One director per game, made on first use under the tree's root: Music.get_director().

const DIR := "res://assets/audio/musica/"
const LAYERS := ["scontro", "citta", "mappa"]           # first wins
const LAYER_DB := {"scontro": -8.0, "citta": -8.0, "mappa": -12.0}   # the tracks are all at -18 LUFS
const STING_DB := -4.0
const FADE_IN := 2.0
const FADE_OUT := 1.5
const DUCK := 0.35            # the loops' loudness under a knight on his knees (the fatality music)

var _want := {}               # layer -> {"track", "db"}
var _players := {}            # track -> AudioStreamPlayer, with meta "level" (0..1) and "db"
var _sting: AudioStreamPlayer = null
var _ducked := false
static var _closed := false   # the game is quitting: no new director, no new sounds


static func get_director() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var d := tree.root.get_node_or_null("MusicDirector")
	if d == null:
		d = (load("res://scripts/music.gd") as GDScript).new()
		d.name = "MusicDirector"
		tree.root.add_child.call_deferred(d)
		tree.root.set_meta("music_director", d)   # reachable before the deferred add lands
	return d


## The track a layer wants ("" = nothing from it), and how much quieter than its layer's level.
static func want(layer: String, track: String, db: float = 0.0) -> void:
	var d := _director()
	if d == null:
		return
	var was := str((d._want.get(layer, {}) as Dictionary).get("track", ""))
	if layer == "scontro" and track != was and d._players.get(track) != null:
		(d._players[track] as AudioStreamPlayer).stop()   # every fight from its first bar
		d._players[track].set_meta("level", 0.0)
	d._want[layer] = {"track": track, "db": db}


static func sting(track: String) -> void:
	var d := _director()
	if d != null:
		d._play_sting(track)


static func duck(on: bool) -> void:
	var d := _director()
	if d != null:
		d._ducked = on


static func _director() -> Node:
	if _closed or DisplayServer.get_name() == "headless":
		return null
	var root := (Engine.get_main_loop() as SceneTree).root
	if root.has_meta("music_director") and is_instance_valid(root.get_meta("music_director")):
		return root.get_meta("music_director")
	return get_director()


## On quit: every sound in the game stopped and the director gone before the engine shuts down,
## so no stream is left playing (or referenced) when the audio server goes away.
static func release() -> void:
	_closed = true
	var root := (Engine.get_main_loop() as SceneTree).root
	for p: Node in root.find_children("*", "AudioStreamPlayer", true, false) \
			+ root.find_children("*", "AudioStreamPlayer2D", true, false):
		p.stop()
		p.set("stream", null)
	if not root.has_meta("music_director"):
		return
	var d = root.get_meta("music_director")
	root.remove_meta("music_director")
	if is_instance_valid(d):
		d.free()


## The track heard now and its loudness.
func current() -> Dictionary:
	for layer: String in LAYERS:
		var w: Dictionary = _want.get(layer, {})
		if not str(w.get("track", "")).is_empty():
			return {"track": w["track"], "db": float(LAYER_DB[layer]) + float(w["db"])}
	return {}


func _process(delta: float) -> void:
	var now := current()
	var track := str(now.get("track", ""))
	if not track.is_empty() and not _players.has(track):
		_players[track] = _make(track)
	var hush := _sting != null and _sting.playing
	for t: String in _players:
		var p: AudioStreamPlayer = _players[t]
		if p == null:
			continue
		var target := 0.0
		if t == track and not hush:
			target = DUCK if _ducked else 1.0
			p.set_meta("db", float(now["db"]))
		var level := float(p.get_meta("level"))
		level = move_toward(level, target, delta / (FADE_IN if target > level else FADE_OUT))
		p.set_meta("level", level)
		p.volume_db = float(p.get_meta("db")) + linear_to_db(level) if level > 0.001 else -80.0
		if level > 0.0:
			if not p.playing:
				p.play()
			p.stream_paused = false
		elif p.playing and not p.stream_paused:
			p.stream_paused = true   # it goes on from here when it comes back


func _make(track: String) -> AudioStreamPlayer:
	var path := DIR + track + ".ogg"
	if not ResFile.exists(path):
		return null
	var stream := ResFile.ogg(path)
	if stream == null:
		return null
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	p.volume_db = -80.0
	p.set_meta("level", 0.0)
	p.set_meta("db", 0.0)
	add_child(p)
	return p


func _play_sting(track: String) -> void:
	var path := DIR + track + ".ogg"
	if not ResFile.exists(path):
		return
	if _sting == null:
		_sting = AudioStreamPlayer.new()
		_sting.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
		add_child(_sting)
	_sting.stream = ResFile.ogg(path)
	_sting.volume_db = STING_DB
	_sting.play()
	for t: String in _players:   # the loop stops at once under it
		var p: AudioStreamPlayer = _players[t]
		if p != null:
			p.set_meta("level", 0.0)
			p.volume_db = -80.0

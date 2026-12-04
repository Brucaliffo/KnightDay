extends Node
## The weather heard (docs/design/clima.md), on the map (world_view.gd), in the arena (game.gd) and in
## the town square (village.gd): a storm with thunder over the swamp, wind and sand beating on stone
## over the ruins, the blizzard's wind over the mountains, owls hooting now and then in the forest's fog. Muffled, it is
## heard from inside (a lair, a shop): low-passed and softer. `frost()` is the glass icing over.
## Each thunder comes with its lightning over `flash_parent` (a CanvasLayer, set by the owner; null or
## muffled: none): a near one bright and the crash right after, a far one dim and the rumble later.
## The takes are made with ElevenLabs (tools/suoni_elevenlabs.py).

const ResFile = preload("res://scripts/res_file.gd")
const DIR := "res://assets/audio/clima/"
const RAIN := "res://assets/audio/prologo2/pioggia_fuori.ogg"
## zone -> [[loop, dB]] (the loops are normalised: -20 LUFS the rain, -22 the wind and the sand)
const LOOPS := {
	"palude": [[RAIN, -6.0]],
	"rovine": [[DIR + "vento.ogg", -10.0], [DIR + "sabbia.ogg", -9.0]],
	"monti": [[DIR + "vento.ogg", -8.0]],
}
const THUNDER_NEAR := "res://assets/audio/prologo2/tuono.ogg"
const THUNDER_FAR := "res://assets/audio/prologo2/tuono_lontano.ogg"
const NEAR_CHANCE := 0.5          # the others are far
## Lightning: [brightness, seconds from the flash to the sound], near and far. One soft glow, never a
## flicker (it must be safe to look at): it rises in FLASH_RISE and dies away in FLASH_FALL.
const FLASH_NEAR := [0.5, Vector2(0.15, 0.4)]
const FLASH_FAR := [0.3, Vector2(1.0, 2.4)]
const FLASH_CHANCE := 0.85        # not every thunder lights the sky
const FLASH_GAP := 8.0            # at least this many seconds between two lightnings
const FLASH_RISE := 0.12
const FLASH_FALL := 1.1
const FLASH_COLOR := Color(0.85, 0.9, 1.0)
const THUNDER_EVERY := Vector2(6.0, 14.0)   # seconds between two thunders
const THUNDER_DB := -4.0
const OWLS := [DIR + "gufo_1.ogg", DIR + "gufo_2.ogg", DIR + "gufo_3.ogg", DIR + "gufo_4.ogg"]
const OWL_EVERY := Vector2(7.0, 18.0)       # seconds between two owls in the fog
const OWL_DB := -8.0
const FROST := DIR + "ghiaccio.ogg"
const FROST_DB := -6.0
const FADE := 2.5                 # seconds to come in or go away
const MUFFLED_BUS := "Clima dentro"
const MUFFLED_HZ := 650.0         # what is heard through a wall
const MUFFLED_DB := -8.0

var _zone := ""
var _want := 0.0
var _muffled := false
var _level := 0.0
var _players: Array = []          # [AudioStreamPlayer, dB] of the zone's loops
var _thunder_at := 0.0
var _owl_at := 0.0
var _last_owl := ""
var _clock := 0.0
var _rumbles: Array = []          # thunders still on their way: [when, path, dB, pitch]
var flash_parent: Node = null     # where the lightning is drawn (a CanvasLayer), null for none
var _flash_at := -INF             # when the last lightning was


## What to hear: `zone` "" for nothing, `amount` 0..1, `muffled` from inside.
func set_weather(zone: String, amount: float, muffled := false) -> void:
	if muffled != _muffled:
		_muffled = muffled
		for pd: Array in _players:
			(pd[0] as AudioStreamPlayer).bus = bus(muffled)
	if zone != _zone and not zone.is_empty():
		_build(zone)
	_want = amount if not zone.is_empty() else 0.0


func _build(zone: String) -> void:
	for pd: Array in _players:
		(pd[0] as Node).queue_free()
	_players.clear()
	_zone = zone
	_level = 0.0
	_thunder_at = _clock + randf_range(2.0, THUNDER_EVERY.x)
	_owl_at = _clock + randf_range(2.0, OWL_EVERY.x)
	if DisplayServer.get_name() == "headless":
		return
	for entry: Array in LOOPS.get(zone, []):
		var stream := _ogg(str(entry[0]))
		if stream == null:
			continue
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = bus(_muffled)
		p.volume_db = -80.0
		add_child(p)
		_players.append([p, float(entry[1])])


func _process(delta: float) -> void:
	_clock += delta
	_level = move_toward(_level, _want, delta / FADE)
	var extra := MUFFLED_DB if _muffled else 0.0
	for pd: Array in _players:
		var p: AudioStreamPlayer = pd[0]
		if _level > 0.001:
			p.volume_db = float(pd[1]) + extra + linear_to_db(_level)
			if not p.playing:
				p.play(randf() * p.stream.get_length())
		elif p.playing:
			p.stop()
	if _zone == "palude" and _level > 0.3 and _clock >= _thunder_at:
		_thunder_at = _clock + randf_range(THUNDER_EVERY.x, THUNDER_EVERY.y)
		var near := randf() < NEAR_CHANCE
		var f: Array = FLASH_NEAR if near else FLASH_FAR
		var gap: Vector2 = f[1]
		if not _muffled and randf() < FLASH_CHANCE and _clock - _flash_at >= FLASH_GAP:
			_flash_at = _clock
			flash(flash_parent, float(f[0]) * _level)
		_rumbles.append([_clock + randf_range(gap.x, gap.y), THUNDER_NEAR if near else THUNDER_FAR,
			THUNDER_DB + extra + linear_to_db(_level), randf_range(0.9, 1.08)])
	if _zone == "foresta" and _level > 0.3 and _clock >= _owl_at:
		_owl_at = _clock + randf_range(OWL_EVERY.x, OWL_EVERY.y)
		var owl: String = OWLS.filter(func(o: String) -> bool: return o != _last_owl).pick_random()   # never twice the same
		_last_owl = owl
		one_shot(self, owl, OWL_DB + extra + linear_to_db(_level), _muffled, randf_range(0.94, 1.04))
	for r: Array in _rumbles.duplicate():
		if _clock >= float(r[0]):
			_rumbles.erase(r)
			one_shot(self, str(r[1]), float(r[2]), _muffled, float(r[3]))


## A lightning over everything in `parent` (a CanvasLayer): one soft glow that rises and dies away.
static func flash(parent: Node, brightness: float) -> void:
	if parent == null or not parent.is_inside_tree() or brightness <= 0.01:
		return
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.size = parent.get_viewport().get_visible_rect().size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = FLASH_COLOR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rect.material = mat
	rect.modulate.a = 0.0
	parent.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_property(rect, "modulate:a", brightness, FLASH_RISE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rect, "modulate:a", 0.0, FLASH_FALL).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(rect.queue_free)


## The glass icing over, once (when the frost starts creeping in).
static func frost(parent: Node, amount := 1.0) -> void:
	one_shot(parent, FROST, FROST_DB + linear_to_db(maxf(amount, 0.05)), false)


static func one_shot(parent: Node, path: String, db: float, muffled: bool, pitch := 1.0) -> void:
	if DisplayServer.get_name() == "headless" or parent == null:
		return
	var stream := _ogg(path)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus(muffled)
	p.volume_db = db
	p.pitch_scale = pitch
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## The effects bus, or (muffled) a bus of its own made the first time: a low-pass into the effects.
static func bus(muffled: bool) -> String:
	var fx := "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	if not muffled:
		return fx
	if AudioServer.get_bus_index(MUFFLED_BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, MUFFLED_BUS)
		AudioServer.set_bus_send(i, fx)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = MUFFLED_HZ
		AudioServer.add_bus_effect(i, lp)
	return MUFFLED_BUS


static func _ogg(path: String) -> AudioStreamOggVorbis:
	return ResFile.ogg(path) if ResFile.exists(path) else null

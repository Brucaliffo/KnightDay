extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
const Lingua = preload("res://scripts/lingua.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
const Controls = preload("res://scripts/controls.gd")
## The arena. On the server it runs every fight in progress (one ArenaSim each, monsters
## driven by a server-side bot) and sends each fight's snapshots and events only to the
## knights in it. On a client it shows the fight this player is in, sends his input,
## interpolates and renders. The map (world.gd) decides when fights start and reads results.
## This node has the same path (/root/Main/Game) on every peer, so its RPCs route here.

## potions_left: knight id -> healing potions he did not drink (the map takes the rest away).
signal match_finished(match_id: int, winner_id: int, potions_left: Dictionary)

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const Devour = preload("res://scripts/devour.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const Monsters = preload("res://scripts/monsters.gd")
const DARK_GRADE := preload("res://scripts/dark_grade.gdshader")
const ArenaView = preload("res://scripts/arena_view.gd")
const ArenaAir = preload("res://scripts/arena_air.gd")
const WeatherFX = preload("res://scripts/weather_fx.gd")
const WeatherSound = preload("res://scripts/weather_sound.gd")
const Effects = preload("res://scripts/effects.gd")
const ArenaMud = preload("res://scripts/arena_mud.gd")
const ArenaSpirits = preload("res://scripts/arena_spirits.gd")
const ArenaGaze = preload("res://scripts/arena_gaze.gd")
const ArenaStep = preload("res://scripts/arena_step.gd")
const ArenaZap = preload("res://scripts/arena_zap.gd")
const Hud = preload("res://scripts/hud.gd")
const BotBrain = preload("res://scripts/bot_brain.gd")
const Lezione = preload("res://scripts/lezione.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const CastellanoTesti = preload("res://scripts/castellano_testi.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Settings = preload("res://scripts/settings.gd")
const Music = preload("res://scripts/music.gd")
const ArenaGround = preload("res://scripts/arena_ground.gd")

const SNAPSHOT_INTERVAL := 1.0 / 30.0
const INTERP_DELAY := 0.1        # remote knights are shown this far in the past
const MAX_SNAPSHOTS := 40
const SHAKE_DECAY := 1.6
const SHAKE_MAX := Vector2(14, 9)

var dedicated: bool = false
var fixed_difficulty := ""        # a game with friends: its own (world.gd), else the host's options
var friends := false              # a game with friends: the rival bot knights fight weak (Difficulty.FRIENDS_BOT_KNIGHT)
var lag_ms: int = 0              # simulated round-trip latency (client side)
var use_bot: bool = false

# Server
var matches: Dictionary = {}     # match id -> {"sim", "humans": Array, "bots": {id: {...}}, "snap": float}
var _peer_match: Dictionary = {} # peer id -> match id

# Client (the fight I am in)
var current_match: int = 0
var roster: Dictionary = {}      # fighter id -> display name
var _snapshots: Array = []       # [{ "t": local receive time, "f": { id: fields } }]
var _arena_light: Dictionary = {}   # the painting's light, for every fighter (scene_light.gd)
var _views: Dictionary = {}      # id -> SpriteKnightView or KnightView (same interface)
var _last_seen: Dictionary = {}  # id -> his last frame of the snapshot
var _corpses: Array = []          # [view, last frame]: fallen monsters taken off for the next wave
var _delayed: Array = []         # [{ "due": float, "fn": Callable }]
var _attack_seq: int = 0
var _dodge_seq: int = 0
var _drink_seq: int = 0           # no longer pressed (no drinking in the arena), kept in the protocol
var _bash_t: float = 0.0          # > 0 just after the bash button: block is held for the attack
# With a pad the stick is rarely dead centre, and "forward + attack" made every blow a thrust:
# on the pad R1 is a plain blow whatever the stick says (held: charged), R1 + Square the thrust.
var _pad_last := false            # the last input came from a pad (not the keyboard)
const R1_CHORD := 0.07            # R1 waits this long for Square (R1 + Square = thrust)
var _r1_wait: float = 0.0
var _thrust_t: float = 0.0        # > 0 after R1 + Square: forward is held for the attack
var _plain_t: float = 0.0         # > 0 after Square alone: forward is held back for the attack
var _bot: BotBrain = null
var _hitstop: float = 0.0
var _carica_left := 0.0   # test BOT_CARICA: seconds the blow is still held
var _arena_view: ArenaView = null   # the painted arena (its birds take fright at heavy blows)
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _banner_until: float = 0.0
var _pending_result: Dictionary = {}   # the round's result, held while a finisher plays on
var _pending_since: float = 0.0
const PENDING_MAX := 10.0               # seconds: it shows anyway
var _countdown_end: float = 0.0   # when the "get ready" countdown of this fight is over
var _horn_at: float = 0.0          # the countdown whose end the horn has already called
const HORN := "res://assets/audio/scontri/corno.ogg"   # the war horn as the countdown's cry comes up
const DRUM := "res://assets/audio/scontri/tamburo.ogg" # a beat on each second of the countdown
var _drum_at := 0

var _stage: Node = null          # everything visual of the current fight
var _world: Node2D = null
var _floor: Node2D = null
## Holds the floor, the fighters and the effects: drawn smaller, as from further away, while the
## backdrop stays as it is painted: in every fight (SWARM_ZOOM), and smaller still round a monster too
## big for the stage (monsters.gd "zoom", the dragon), where the camera holds still too.
var _field: Node2D = null
var _zoomed := false
var _cam_still := false   # the camera does not drift (the dragon's view, _zoom_for)
var _drip_t: float = 0.0
var _cold := false                # snow on the mountains where this fight is: breaths smoke (WeatherFX)
var _breath_at: Dictionary = {}   # fighter id -> when he breathes out next
var _effects: Effects = null
var _mud: ArenaMud = null
var _spirits: ArenaSpirits = null
var _gaze: ArenaGaze = null
var _step: ArenaStep = null
var _zap: ArenaZap = null
var _hud: Hud = null
var _camera: Camera2D = null


func _exit_tree() -> void:
	Music.want("scontro", "")
	Music.duck(false)


## Esc in the Castellano's alley (lesson or weapon trial): the player walks out. Nothing is lost
## there (WorldSim.end_fight for training), so the match just ends with him as the winner.
@rpc("any_peer", "call_local", "reliable")
func leave_training() -> void:
	if not multiplayer.is_server():
		return
	var who := multiplayer.get_remote_sender_id()
	if who == 0:
		who = 1
	for mid: int in matches:
		var m: Dictionary = matches[mid]
		if bool(m.get("training", false)) and (m["humans"] as Array).has(who):
			var sim: ArenaSim = m["sim"]
			if not sim.finished:
				print("[server] fight %d: %d leaves the Castellano's alley" % [mid, who])
				sim.finished = true
				sim.winner_id = who


func in_match() -> bool:
	return current_match != 0


func _build_visuals(location: String) -> void:
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	var arena := ArenaView.new()
	_stage.add_child(arena)
	var foreground := arena.setup(location)
	_arena_view = arena
	_arena_light = arena.light
	if OS.get_environment("UI_LIGHT_TEST") != "":   # test: a strong green torch on the left of the floor
		var tl: PointLight2D = (load("res://scripts/fire_light.gd") as GDScript).call("make", Color(0.1, 1, 0.1), 400.0, 4.0)
		tl.position = Vector2(300, 420)
		_stage.add_child(tl)
	var air := ArenaAir.new()   # mist, dust, fireflies, bats... behind the knights
	air.name = "Air"
	_stage.add_child(air)
	var map := get_node_or_null("/root/Main/World")   # the weather on the map (world.gd), if any
	var foul := WeatherFX.foul(map)
	var where := ArenaAir.weather_here(location, foul)
	air.setup(location, foul)
	_cold = foul == "monti" and where != ""
	_breath_at.clear()
	_field = Node2D.new()
	_field.name = "Field"
	_stage.add_child(_field)
	_zoomed = false
	_cam_still = false
	_floor = Node2D.new()   # blood pools and stains, under the knights
	_floor.name = "Floor"
	_field.add_child(_floor)
	_world = Node2D.new()
	_world.name = "Knights"
	_world.y_sort_enabled = true   # knights further front (larger y) draw on top
	_field.add_child(_world)
	arena.front_props.knights = _world   # its blurred pieces fade when a fighter is behind them
	arena.front_drift.knights = _world   # so do the leaves and bats passing in front
	var grass := ArenaGround.new()   # tufts on the floor that sway and bend under the fighters' feet
	grass.name = "Grass"
	_field.add_child(grass)
	grass.setup(location, _world, _floor, arena.ground_paint)
	_effects = Effects.new()
	_field.add_child(_effects)
	_mud = ArenaMud.new()   # the slime's clods and their puddles: on the floor, under the knights
	_mud.name = "Mud"
	_field.add_child(_mud)
	_field.move_child(_mud, _floor.get_index() + 1)
	_mud.set_light(arena.ground_paint, arena.light)
	_spirits = ArenaSpirits.new()   # the fallen knight's spectres round a knight: behind him and in front
	_spirits.name = "Spirits"
	_field.add_child(_spirits)
	_field.move_child(_spirits, _world.get_index())
	_gaze = ArenaGaze.new()   # the stone guardian's beam: over everyone
	_gaze.name = "Gaze"
	_field.add_child(_gaze)
	_step = ArenaStep.new()   # the Witness's step: its shadow on the floor, its smoke over everyone
	_step.name = "Step"
	_field.add_child(_step)
	_field.move_child(_step, _floor.get_index() + 1)
	_zap = ArenaZap.new()   # the Witness's lightning: over everyone
	_zap.name = "Zap"
	_field.add_child(_zap)
	_effects.floor_layer = _floor
	if where != "":   # the weather's layers in front of the knights (the forest's fog on the ground)
		var air_front := ArenaAir.new()
		air_front.name = "AirFront"
		air_front.z_index = 40
		_stage.add_child(air_front)
		air_front.setup(location, foul, true)
	_stage.add_child(foreground)          # painted foreground passes in front of the knights
	_camera = Camera2D.new()
	_camera.position = Vector2(640, 360)
	_stage.add_child(_camera)
	_camera.make_current()
	# Dark colour grade over the world (but under the HUD).
	var grade_layer := CanvasLayer.new()
	grade_layer.layer = 1
	_stage.add_child(grade_layer)
	var grade := ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grade_mat := ShaderMaterial.new()
	grade_mat.shader = DARK_GRADE
	grade.material = grade_mat
	grade_layer.add_child(grade)
	if where != "":   # the weather on the glass (outdoors) and the heat over the ruins, under the HUD
		WeatherFX.add_glass(grade_layer, foul, WeatherFX.strength(map), where == "out")
		var sound := WeatherSound.new()   # the storm heard: from inside a lair, muffled
		_stage.add_child(sound)
		sound.flash_parent = grade_layer if where == "out" else null   # lightning only under the sky
		sound.set_weather(foul, WeatherFX.strength(map), where == "in")
	var layer := CanvasLayer.new()
	layer.layer = 2
	_stage.add_child(layer)
	_hud = Hud.new()
	_hud.lag_ms = lag_ms
	_hud.pad = _pad_last   # a new fight remembers which buttons to show
	layer.add_child(_hud)


## The ribbon at the end of a fight, as this player sees it: won, lost, or nobody standing.
func _show_result(result: Dictionary) -> void:
	_hud.show_result(result)
	Music.sting("vittoria" if result.get("win", false) else "sconfitta")


func _result_for(winner: int) -> Dictionary:
	var me := multiplayer.get_unique_id()
	var frame := _render_frame()
	var losers: Array = []
	for id: int in roster:
		if id != winner and id != me and not (winner != me and _same_side(frame, id, winner)):
			losers.append(_plain_name(str(roster[id])))
	if winner == 0:
		return {"win": false, "title": tr("Nessun vincitore"), "sub": tr("La morte li ha presi tutti")}
	if winner == me or _same_side(frame, winner, me):
		var sub := tr("La tana è tua")
		if losers.size() == 1:
			sub = tr("%s non si rialzerà più") % Lingua.fighter(losers[0])
		elif losers.size() > 1:
			sub = tr("I mostri della tana sono caduti")
		return {"win": true, "title": tr("Vittoria"), "sub": sub}
	return {"win": false, "title": tr("Sconfitta"), "sub": tr("%s reclama la tua anima") % Lingua.fighter(_plain_name(str(roster.get(winner, "?"))))}


## Two fighters on the same side: both monsters (a lair's monsters fight together).
static func _same_side(frame: Dictionary, a: int, b: int) -> bool:
	if a == b:
		return true
	var ka := str((frame.get(a, {}) as Dictionary).get("kind", ""))
	var kb := str((frame.get(b, {}) as Dictionary).get("kind", ""))
	return not ka.is_empty() and not kb.is_empty()


## "Lupo mannaro (liv. 2)" -> "Lupo mannaro".
static func _plain_name(n: String) -> String:
	return n.get_slice(" (liv.", 0)


func _clear_visuals() -> void:
	if _stage != null:
		SpriteKnightView.release_finishers(true)
		_stage.queue_free()
	_stage = null
	_world = null
	_floor = null
	_field = null
	_zoomed = false
	_cam_still = false
	_effects = null
	_hud = null
	_camera = null
	_intro = null
	_views.clear()
	_last_seen.clear()
	_corpses.clear()
	_snapshots.clear()
	_delayed.clear()
	_hitstop = 0.0
	_trauma = 0.0
	_banner_until = 0.0
	_pending_result = {}
	_countdown_end = 0.0


var _tired_until := {}   # fighter id -> when "Senza fiato!" may show again


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _log(msg: String) -> void:
	print("[%s] %s" % ["server" if multiplayer.is_server() else "client %d" % multiplayer.get_unique_id(), msg])


# --- Server ----------------------------------------------------------------

## Lair fights open at a distance: the knight on the left, the monster across the floor with
## START_GAP between their bodies, so it has to walk up to him first (bigger bodies stand
## further back). Depth of each monster spot: one in the middle, then back and front.
const LAIR_KNIGHT := Vector2(300, 90)
const MONSTER_Z := [100.0, 40.0, 150.0]
const START_GAP := 440.0
## With two or more monsters the knight starts in the middle and they come from both sides
## (first right, then left, then right again), SURROUND_GAP from his body.
const SURROUNDED_KNIGHT := Vector2(640, 90)
const SURROUND_SIDES := [1, -1, 1]
const SURROUND_Z := [100.0, 100.0, 30.0]
const SURROUND_GAP := 340.0
## "Get ready": every map fight opens with this countdown, everybody standing still in guard
## while the arena comes up. Then the monsters walk up and strike once in reach.
const COUNTDOWN := 3.0
## The film before the guardian's fight (the knight sets the four Seals in the Observatory's door and
## the Testimone comes out): the countdown waits for it. Skippable, and shown once per game: a knight
## who tries again goes straight to the countdown (the client asks the server to cut the wait).
const GUARDIAN_INTRO := "res://assets/filmati/testimone_arrivo.ogv"
const GUARDIAN_INTRO_TIME := 15.0
static var _intro_seen := false
var _intro: CanvasLayer = null
## What the countdown says, then the cry when it is over, by kind of fight: a lair, a lair of
## the third level (the worst monsters), a duel between knights. One of each is drawn per fight.
const OMENS := {
	"tana": {"ready": ["Raccomanda la tua anima agli dei", "Preparati al tuo destino", "Stringi la spada e prega"],
		"go": ["Dimostra il tuo valore!", "Ora o mai più!"]},
	"tana_3": {"ready": ["L'ombra ti ha già visto", "Respira. Potrebbe essere l'ultima volta"],
		"go": ["Fino all'ultimo respiro!", "Il tuo destino è qui!"]},
	"duello": {"ready": ["Che gli dei scelgano il più degno", "Che gli dei ti siano propizi", "Nessuno canterà di chi fugge"],
		"go": ["Che il ferro decida!", "Per la gloria o per la tomba!"]},
}


## Which OMENS a fight gets: a duel with no monster, a lair by the level of its worst monster.
static func omen_kind(entries: Array) -> String:
	var level := 0
	for e: Dictionary in entries:
		var kind := str(e.get("kind", ""))
		if kind.is_empty():
			continue
		if kind == Monsters.GUARDIAN or kind == Monsters.DRAGON:   # the deepest of all
			level = maxi(level, 4)
		for zone: String in Monsters.BY_ZONE:
			var i := (Monsters.BY_ZONE[zone] as Array).find(kind)
			if i >= 0:
				level = maxi(level, i + 1)
		level = maxi(level, 1)
	if level == 0:
		return "duello"
	return "tana_3" if level >= 3 else "tana"


## The music of a fight (scripts/music.gd): a duel's, the deep lair's (third level), or the zone's
## whose monsters are in it.
static func music_for(entries: Array) -> String:
	var kind := omen_kind(entries)
	if kind == "duello":
		return "duello"
	if kind == "tana_3":
		for e: Dictionary in entries:
			if str(e.get("kind", "")) == Monsters.GUARDIAN and ResFile.exists(Music.DIR + "scontro_testimone.ogg"):
				return "scontro_testimone"   # its own track, once made (docs/musiche_suno.md, 18)
		return "scontro_tana_profonda"
	for e: Dictionary in entries:
		for zone: String in Monsters.BY_ZONE:
			if (Monsters.BY_ZONE[zone] as Array).has(str(e.get("kind", ""))):
				return "scontro_" + zone
	return "scontro_foresta"
static var _finish_turn := {}   # kind -> its next fight plays the second finisher (monsters.gd "exec_b")
const WAVE_PAUSE := 1.2      # seconds between a monster falling and the next one coming in


## Opens a fight. entries: [{id, name, color, max_hp, power, bot, kind, wave}]
## (see WorldSim.fight_entries). Monsters of a later wave wait off stage (m["reserve"]).
func server_start_match(mid: int, location: String, entries: Array) -> void:
	var sim := ArenaSim.new()
	sim.single_round = true
	var m := {"sim": sim, "humans": [], "bots": {}, "snap": 0.0, "reserve": [], "next_in": 0.0}
	var names := {}
	var first: Array = entries.filter(func(x: Dictionary) -> bool:
		return not str(x.get("kind", "")).is_empty() and int(x.get("wave", 0)) == 0)
	# Two or more monsters surround the knight, except in a level 1 lair: there they all come
	# from the same side (two at once, one on each side, was too much for a beginner).
	var surround := first.size() >= 2 and first.all(func(x: Dictionary) -> bool: return int(x.get("level", 2)) >= 2)
	var n_monsters := 0
	# A lair's swarm: nobody on the floor at first, the knight in the middle (_next_swarm).
	var swarm := entries.any(func(x: Dictionary) -> bool: return int(x.get("swarm", 0)) > 0)
	# Every fight is seen from further back (SWARM_ZOOM), on a wider floor; but a monster with a view
	# of its own (monsters.gd "zoom": the dragon) keeps it (_zoom_for) and its floor (_plant_fixed).
	var wide := not entries.any(func(x: Dictionary) -> bool: return Monsters.info(str(x.get("kind", ""))).has("zoom"))
	if swarm:
		# How many, and how fast, is the host's difficulty's (difficulty.gd "swarm").
		var lv := clampi(int(entries.filter(func(x: Dictionary) -> bool: return int(x.get("swarm", 0)) > 0)[0].get("level", 1)), 1, 3)
		var rule: Array = Difficulty.of(_difficulty())["swarm"][lv]
		m["swarm"] = true
		m["swarm_rule"] = rule
		m["swarm_total"] = randi_range(int(rule[0]), int(rule[1]))
		m["standing"] = 0
		m["slow_in"] = randf_range(float(rule[4]), float(rule[5]))
		m["last_side"] = -1 if randf() < 0.5 else 1
	if wide:
		# Seen from further back (match_begin), the floor reaches as near the screen's edges as
		# the usual one does: ARENA_MIN from the left edge, at this size.
		var span := wide_floor_x()
		sim.bounds = Rect2(span.x, ArenaSim.Z_MIN, span.y - span.x, ArenaSim.Z_MAX - ArenaSim.Z_MIN)
	# A painting whose floor begins lower down (the bridge of monti/2): nobody walks up behind it.
	var back := ArenaSim.back_z(location)
	sim.bounds = Rect2(sim.bounds.position.x, back, sim.bounds.size.x, ArenaSim.Z_MAX - back)
	m["floor_x"] = Vector2(sim.bounds.position.x, sim.bounds.end.x)   # the bots' (BotBrain.floor_x)
	for e: Dictionary in entries:
		names[int(e["id"])] = str(e["name"])
		if int(e.get("wave", 0)) > 0:
			(m["reserve"] as Array).append(e)
			continue
		var f := _add_entry(mid, m, e)
		if not f.kind.is_empty():
			# Monsters of a lair: across the floor (a little apart if more); surrounding: both sides.
			var i := n_monsters % 3
			if surround:
				var side: int = SURROUND_SIDES[i]
				f.x = SURROUNDED_KNIGHT.x + side * (FighterSim.BODY_RADIUS + f.body + SURROUND_GAP)
				f.z = SURROUND_Z[i]
			else:
				f.x = LAIR_KNIGHT.x + FighterSim.BODY_RADIUS + f.body + START_GAP + i * 90.0
				f.z = MONSTER_Z[i]
			f.x = clampf(f.x, sim.bounds.position.x, sim.bounds.end.x)
			f.facing = 1 if f.x < SURROUNDED_KNIGHT.x else -1
			n_monsters += 1
		elif surround or swarm:
			f.x = SURROUNDED_KNIGHT.x
			f.z = SURROUNDED_KNIGHT.y
		elif not first.is_empty():
			f.x = LAIR_KNIGHT.x
			f.z = LAIR_KNIGHT.y
	if m.has("lesson") and not (m["humans"] as Array).is_empty():
		(m["lesson"] as Lezione).pupil = int(m["humans"][0])
	if swarm and (m["reserve"] as Array).size() > int(m["swarm_total"]):
		(m["reserve"] as Array).resize(int(m["swarm_total"]))   # all alike: the easier levels send fewer
	_plant_fixed(sim)
	for f: FighterSim in sim.fighters.values():   # the starting places, onto this painting's floor
		f.z = clampf(f.z, sim.bounds.position.y, sim.bounds.end.y)
	# A fight between bots only (a bot knight in a lair, two bot knights) runs to the end
	# with nobody watching; one with players ends when the last of them leaves.
	m["had_humans"] = not (m["humans"] as Array).is_empty()
	var intro := guardian_intro(entries)
	m["intro"] = not intro.is_empty()
	sim.hold_until = COUNTDOWN + (GUARDIAN_INTRO_TIME if m["intro"] else 0.0)
	sim.engage_at = sim.hold_until
	sim.reserve = (m["reserve"] as Array).size()
	matches[mid] = m
	_log("fight %d starts at %s: %s" % [mid, location, names.values()])
	var omens: Dictionary = OMENS[omen_kind(entries)]
	var ready: String = (omens["ready"] as Array).pick_random()
	var go: String = (omens["go"] as Array).pick_random()
	for h: int in m["humans"]:
		match_begin.rpc_id(h, mid, location, names, sim.hold_until, ready, go, music_for(entries), intro,
			_difficulty(), SWARM_ZOOM if wide else 1.0)   # the host's: on "difficile" nobody sees the bars
	if entries.any(func(x: Dictionary) -> bool: return bool(x.get("white", false)) and not bool(x.get("tutor", false))):
		for h: int in m["humans"]:   # a weapon trial in the Castellano's alley: he says a word first
			lesson_line.rpc_id(h, mid, "prova")


## A monster too big for the stage (monsters.gd "fixed": the dragon) stands where its "at" says,
## past the right edge of the floor, facing the knights; the floor reaches to it (its body keeps them
## off) and they start on the left, well clear of it.
const FIXED_KNIGHT := Vector2(420.0, 110.0)
static func _plant_fixed(sim: ArenaSim) -> void:
	for f: FighterSim in sim.fighters.values():
		if not f.fixed:
			continue
		var at: Array = Monsters.info(f.kind).get("at", [ArenaSim.ARENA_MAX, 60.0])
		f.x = float(at[0])
		f.z = float(at[1])
		f.facing = -1
		sim.bounds = Rect2(ArenaSim.ARENA_MIN, sim.bounds.position.y, f.x - ArenaSim.ARENA_MIN, sim.bounds.size.y)
		var i := 0
		for k: FighterSim in sim.fighters.values():
			if k.kind.is_empty():
				k.x = FIXED_KNIGHT.x - i * 90.0
				k.z = FIXED_KNIGHT.y - i * 50.0
				k.facing = 1
				i += 1


## The fighters drawn smaller round a monster too big for the stage (monsters.gd "zoom"), as seen
## from further back: the floor's middle stays where the painted floor is, its left end near the
## left edge of the screen; the camera holds still.
const ZOOM_PIN := Vector2(980.0, 272.0)   # this point of the floor is drawn at the screen's centre
func _zoom_for(kind: String) -> void:
	if _field == null or _zoomed:
		return
	_zoom_to(float(Monsters.info(kind).get("zoom", 1.0)), ZOOM_PIN)   # (and the camera holds still)


## The floor and the fighters drawn k times as big, the point pin of the floor at the screen's centre.
func _zoom_to(k: float, pin: Vector2) -> void:
	if _field == null or _zoomed:
		return
	_zoomed = true
	_cam_still = true
	_field.scale = Vector2(k, k)
	_field.position = ArenaView.VIEW * 0.5 - pin * k
	if _camera != null:
		_camera.position = ArenaView.VIEW * 0.5


## The floor's ends along x when seen from further back (SWARM_ZOOM): as near the screen's edges
## as the usual floor's, ARENA_MIN from the left edge.
static func wide_floor_x() -> Vector2:
	var reach := (640.0 - ArenaSim.ARENA_MIN) / SWARM_ZOOM
	return Vector2(640.0 - reach, 640.0 + reach)


## The film before this fight ("" = none): only the guardian's, once it is there.
static func guardian_intro(entries: Array) -> String:
	if not entries.any(func(e: Dictionary) -> bool: return str(e.get("kind", "")) == Monsters.GUARDIAN):
		return ""
	return GUARDIAN_INTRO if ResourceLoader.exists(GUARDIAN_INTRO) or ResFile.exists(GUARDIAN_INTRO) else ""


## A player skipped (or has already seen) the film: the countdown starts now.
@rpc("any_peer", "reliable")
func skip_intro(mid: int) -> void:
	if not multiplayer.is_server():
		return
	_server_skip_intro(multiplayer.get_remote_sender_id(), mid)


func _server_skip_intro(id: int, mid: int) -> void:
	var m: Dictionary = matches.get(mid, {})
	if m.is_empty() or not m.get("intro", false) or not (m["humans"] as Array).has(id):
		return
	var sim: ArenaSim = m["sim"]
	sim.hold_until = minf(sim.hold_until, sim.time + COUNTDOWN)
	sim.engage_at = sim.hold_until


## Puts one fighter of a fight's entry list into the arena (with its brain if a bot).
func _add_entry(mid: int, m: Dictionary, e: Dictionary) -> FighterSim:
	var sim: ArenaSim = m["sim"]
	var f := sim.add_fighter(int(e["id"]), str(e["name"]))
	f.color_index = int(e["color"])
	f.max_hp = float(e["max_hp"])
	f.hp = f.max_hp
	f.power = float(e["power"])
	f.kind = str(e.get("kind", ""))
	var profile := Monsters.info(f.kind)
	f.speed_mult = float(profile.get("speed", 1.0))
	f.body = Monsters.body(f.kind) if not f.kind.is_empty() else FighterSim.BODY_RADIUS
	f.slow = float(profile.get("slow", 1.0))
	f.can_execute = Monsters.finishes(f.kind)
	f.exec_hit = float(profile.get("exec_hit", FighterSim.EXEC_HIT))
	f.exec_time = float(profile.get("exec_time", FighterSim.EXEC_TIME))
	if profile.has("exec_b"):   # two finishers: one fight the first, the next the second
		# (or, with "exec_zones", the one for how far the knight kneels: ArenaSim)
		var second := bool(_finish_turn.get(f.kind, false)) and not profile.has("exec_zones")
		_finish_turn[f.kind] = not second
		if second:
			var b: Array = profile["exec_b"]
			f.finish = 1
			f.exec_hit = float(b[0])
			f.exec_time = float(b[1])
			f.exec_far = float(b[2]) if b.size() > 2 else 0.0
			f.exec_back_time = float(b[3]) if b.size() > 3 else 0.0
			f.exec_near = profile.get("exec_c", [])
		var c: Array = profile.get("exec_c", [])
		f.exec_hits = [float(profile.get("exec_hit", FighterSim.EXEC_HIT)), float(profile["exec_b"][0]),
			float(c[0]) if not c.is_empty() else float(profile["exec_b"][0])]
		f.exec_hits_1mano = profile.get("exec_1mano", [])
		if profile.has("exec_zones"):
			f.exec_zones = profile["exec_zones"]
			f.exec_times = [f.exec_time, float(profile["exec_b"][1]), float(c[1]) if not c.is_empty() else f.exec_time]
	f.reach_bonus = float(profile.get("reach", 0.0))
	f.fixed = bool(profile.get("fixed", false))
	f.fire_zone = profile.get("fire", [])
	f.gust = profile.get("gust", [])
	f.ranged = profile.get("ranged", {})
	f.ranged_alt = profile.get("ranged_alt", {})
	f.fire_mult = float(e.get("fire", 1.0))
	f.potions = int(e.get("potions", 0))
	f.regen = float(e.get("regen", 1.0))
	f.max_stamina = float(e.get("max_stamina", FighterSim.MAX_STAMINA))
	f.stamina = f.max_stamina
	if f.kind.is_empty():   # a knight: what he wears
		f.slow = float(e.get("slow", 1.0))
		f.cost_mult = float(e.get("cost_mult", 1.0))
		f.reach_bonus = float(e.get("reach_bonus", 0.0))
		f.guard_break = float(e.get("guard_break", 1.0))
		f.guard_mult = float(e.get("guard_mult", 1.0))
		f.parry_bonus = float(e.get("parry_bonus", 0.0))
		f.bash = float(e.get("bash", 1.0))
		f.bash_stun = float(e.get("bash_stun", 0.0))
		f.weapon = str(e.get("weapon", ""))
	if bool(e["bot"]):
		# The difficulty is the host's (the fight runs here) and touches only bots.
		var level := Difficulty.of(_difficulty())
		if friends and f.kind.is_empty() and not bool(e.get("white", false)):   # a rival bot knight with friends: weak, the monsters are not (the Castellano's white knight keeps the game's)
			level = Difficulty.of(Difficulty.FRIENDS_BOT_KNIGHT)
		if not f.kind.is_empty():
			f.power *= float(level["power"])
			f.max_hp *= float(level["hp"])
			if int(e.get("level", 0)) >= 3:   # a lair's boss
				f.power *= float(level.get("boss_power", 1.0))
				f.max_hp *= float(level.get("boss_hp", 1.0))
			f.hp = f.max_hp
			if OS.get_environment("MOSTRO_VITA") != "":   # test: the monsters start with this share of their life
				f.hp = f.max_hp * clampf(OS.get_environment("MOSTRO_VITA").to_float(), 0.01, 1.0)
		f.parry_ok = false   # a bot parries only when it means to (BotBrain "parry", per difficulty)
		var brain: BotBrain = Lezione.new() if bool(e.get("tutor", false)) else BotBrain.new()
		if bool(e.get("white", false)):
			m["training"] = true   # the Castellano's alley: the pupil may walk out (leave_training)
		if brain is Lezione:   # the Castellano's lesson: the white knight follows its steps
			brain.arena = sim
			m["lesson"] = brain
		brain.profile = profile
		brain.level = level
		brain.back_z = (m["sim"] as ArenaSim).bounds.position.y
		brain.floor_x = m.get("floor_x", Vector2(ArenaSim.ARENA_MIN, ArenaSim.ARENA_MAX))
		m["bots"][f.id] = {"brain": brain, "a": 0, "d": 0, "s": 0}
	else:
		(m["humans"] as Array).append(f.id)
		_peer_match[f.id] = mid
	return f


## A monster with "rage" (scripts/monsters.gd), under half its life: faster wind-up and recovery,
## longer chains of blows, for the rest of the fight.
func _rage(b: Dictionary, f: FighterSim) -> void:
	b["raged"] = true
	var rage: Dictionary = Monsters.info(f.kind).get("rage", {})
	if rage.is_empty():
		return
	f.slow *= float(rage.get("slow", 1.0))
	var brain: BotBrain = b["brain"]
	brain.profile = brain.profile.duplicate()
	brain.profile["slow"] = float(brain.profile.get("slow", 1.0)) * float(rage.get("slow", 1.0))
	brain.profile["combo"] = int(rage.get("combo", brain.profile.get("combo", 2)))
	if rage.has("ranged"):   # a second blow from afar, in turn with its own (the Witness's lightning)
		f.ranged_alt = rage["ranged"]
		f.alt_next = true
		brain.profile["ranged_alt"] = rage["ranged"]


## Lair waves: once every monster on the field is down, the next wave (one monster, or two in
## a level 1 lair) walks in from the back of the arena (out of the trees, see FighterSim.ENTRY_*),
## on the side away from the knight.
func _next_wave(mid: int, m: Dictionary, delta: float) -> void:
	var sim: ArenaSim = m["sim"]
	var reserve: Array = m["reserve"]
	if reserve.is_empty() or sim.finished:
		return
	var knight_x := 640.0
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and f.is_alive():
			m["next_in"] = WAVE_PAUSE
			return
		if f.kind.is_empty():
			knight_x = f.x
	m["next_in"] = float(m["next_in"]) - delta
	if float(m["next_in"]) > 0.0:
		return
	# The fallen make room (the arena holds MAX_FIGHTERS, and the top bars only the living).
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and not f.is_alive():
			sim.remove_fighter(f.id)
	var wave := int((reserve[0] as Dictionary).get("wave", 0))
	var n := 0
	while not reserve.is_empty() and int((reserve[0] as Dictionary).get("wave", 0)) == wave:
		if not sim.has_free_slot():
			push_warning("fight %d: arena full, %d monsters left out" % [mid, reserve.size()])
			reserve.clear()
			break
		var e: Dictionary = reserve.pop_front()
		var f := _add_entry(mid, m, e)
		var away := 1.0 if knight_x < 640.0 else -1.0
		f.x = (sim.bounds.end.x - 120.0 if away > 0.0 else sim.bounds.position.x + 120.0) - away * n * 150.0
		f.z = FighterSim.ENTRY_START_Z - n * 40.0
		f.entering = true
		f.facing = 1 if knight_x > f.x else -1
		n += 1
	sim.reserve = reserve.size()
	_log("fight %d: next monster comes in (%d left)" % [mid, reserve.size()])


## A lair's swarm (WorldSim.is_swarm): once the countdown is over its monsters walk in from the
## left and right edges of the floor, one behind the other. How many stand at once is the
## difficulty's (difficulty.gd "swarm": usual, most): the floor is kept at the usual count (at once
## when it is clear, SWARM_REFILL later if some are still standing); one more past it comes in only
## when the knight is slow, a few seconds with no kill (the clock starts over at each kill), up to
## the most. They tend to come from the side the last one came from (SWARM_SAME_SIDE).
const SWARM_ZOOM := 0.8          # every fight is seen from further back: all drawn this big (the dragon's, 0.7)
const SWARM_PIN_Y := 309.0        # ...the floor kept where it is painted (its middle row stays put)
const SWARM_REFILL := 2.0         # seconds before a fallen one is replaced while others still stand
const SWARM_SAME_SIDE := 0.7      # chance the next one comes from the side the last one came from
const FALLEN_SEEN := 0.5          # a fallen monster is taken off the field no sooner (seen dead first)
const SWARM_IN := 70.0            # where they stop on coming in, this far inside the edge of the floor...
const SWARM_DEPTH := 140.0        # ...this much further for each one behind on the same side
const SWARM_OUT := 400.0          # they start this far outside it (off screen)...
const SWARM_FILE := 200.0         # ...one behind the other, this far apart: they come out one at a time
const SWARM_Z := [100.0, 30.0, 150.0]

func _next_swarm(mid: int, m: Dictionary, delta: float) -> void:
	var sim: ArenaSim = m["sim"]
	var reserve: Array = m["reserve"]
	if reserve.is_empty() or sim.finished or sim.time < sim.hold_until:
		return   # alone on the floor through the countdown: they come out at the cry
	var rule: Array = m["swarm_rule"]
	var usual := int(rule[2])
	var most := int(rule[3])
	var standing := 0
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and f.is_alive():
			standing += 1
	if standing < int(m["standing"]):   # a kill: the slow clock starts over, the gap is refilled
		m["slow_in"] = randf_range(float(rule[4]), float(rule[5]))
		m["next_in"] = SWARM_REFILL
	m["standing"] = standing
	var want := 0
	if standing == 0:
		want = usual                     # a clear floor fills at once
	elif standing < usual:
		m["next_in"] = float(m["next_in"]) - delta
		if float(m["next_in"]) <= 0.0:
			want = usual - standing
	elif standing < most:
		m["slow_in"] = float(m["slow_in"]) - delta
		if float(m["slow_in"]) <= 0.0:
			want = 1                     # too slow: one more
	want = mini(want, reserve.size())
	if want <= 0:
		return
	# One just fallen waits a beat before making room: taken off in the very moment it died, no
	# screen had seen it dead yet, and its view went with it instead of staying on the ground.
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and not f.is_alive() and f.state_t < FALLEN_SEEN:
			return
	# The fallen make room (the arena holds MAX_FIGHTERS, and the top bars only the living).
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and not f.is_alive():
			sim.remove_fighter(f.id)
	# Those still walking in from a side: a new one files in behind them.
	var on_side := {-1: 0, 1: 0}
	for f: FighterSim in sim.fighters.values():
		if not f.kind.is_empty() and f.is_alive() and f.entering and not is_nan(f.enter_x):
			on_side[-1 if f.enter_x < 640.0 else 1] += 1
	var n := 0
	while n < want and not reserve.is_empty() and sim.has_free_slot():
		var side: int = m["last_side"] if randf() < SWARM_SAME_SIDE else -int(m["last_side"])
		m["last_side"] = side
		var f := _add_entry(mid, m, reserve.pop_front())
		var k: int = on_side[side]
		on_side[side] = k + 1
		var edge: float = sim.bounds.position.x if side < 0 else sim.bounds.end.x
		f.enter_x = edge - side * (SWARM_IN + k * SWARM_DEPTH)
		f.x = edge + side * (SWARM_OUT + k * SWARM_FILE)
		f.z = SWARM_Z[(k + (0 if side < 0 else 1)) % SWARM_Z.size()]
		f.entering = true
		f.facing = -side
		n += 1
	m["standing"] = standing + n
	m["slow_in"] = randf_range(float(rule[4]), float(rule[5]))
	m["next_in"] = SWARM_REFILL
	sim.reserve = reserve.size()
	_log("fight %d: %d monsters come in (%d left)" % [mid, n, reserve.size()])


## A peer left: drop his knight (the fight then ends against him).
func server_remove_peer(id: int) -> void:
	var mid: int = _peer_match.get(id, 0)
	_peer_match.erase(id)
	if mid == 0 or not matches.has(mid):
		return
	var m: Dictionary = matches[mid]
	(m["humans"] as Array).erase(id)
	(m["sim"] as ArenaSim).remove_fighter(id)


## steer: 0 the knight turns by himself (a bot plays him), 1 he turns where the player tells him,
## 2 the same with "retreat" held (he steps back without turning).
func _server_apply_input(id: int, move: Vector2, block: bool, held: bool, attack_seq: int, dodge_seq: int, drink_seq: int = 0, steer: int = 0) -> void:
	var mid: int = _peer_match.get(id, 0)
	if mid == 0 or not matches.has(mid):
		return
	var f: FighterSim = (matches[mid]["sim"] as ArenaSim).fighters.get(id)
	if f != null:
		f.apply_input(move.x, move.y, block, held, attack_seq, dodge_seq, drink_seq)
		f.steer = steer > 0
		f.in_retreat = steer == 2


func _physics_process(delta: float) -> void:
	Watchdog.step = "arena (scontri)"
	if multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_step_matches(delta)
	if _hud != null:
		_gather_and_send_input(delta)
	_flush_delayed()


func _step_matches(delta: float) -> void:
	for mid: int in matches.keys():
		var m: Dictionary = matches[mid]
		var sim: ArenaSim = m["sim"]
		if not (m["bots"] as Dictionary).is_empty():
			var frame := {}
			for arr: Array in sim.snapshot():
				frame[int(arr[0])] = _fields(arr)
			for bid: int in m["bots"]:
				var b: Dictionary = m["bots"][bid]
				var cmd: Dictionary = (b["brain"] as BotBrain).think(bid, frame, delta)
				if cmd["attack"]:
					b["a"] = int(b["a"]) + 1
				if cmd["dodge"]:
					b["d"] = int(b["d"]) + 1
				if cmd.get("special", false):
					b["s"] = int(b.get("s", 0)) + 1
				var f: FighterSim = sim.fighters.get(bid)
				if f != null and not bool(b.get("raged", false)) and f.hp < f.max_hp * 0.5 and f.hp > 0.0:
					_rage(b, f)
				if f != null:
					if cmd.get("pool", false):
						f.pool_press = true
					var mv: Vector2 = cmd["move"]
					f.apply_input(mv.x, mv.y, cmd["block"], cmd["held"], b["a"], b["d"], 0, int(b.get("s", 0)))
					f.parry_ok = bool(cmd.get("parry", false))
		if m.has("swarm"):
			_next_swarm(mid, m, delta)
		else:
			_next_wave(mid, m, delta)
		var events := sim.step(delta)
		var humans: Array = m["humans"]
		if not events.is_empty():
			for h: int in humans:
				receive_events.rpc_id(h, mid, events)
		if m.has("lesson"):   # the Castellano speaks: each line he has to say goes to his pupil
			var lesson: Lezione = m["lesson"]
			lesson.hear(events)
			for line: String in lesson.said:
				_log("fight %d: the Castellano says %s" % [mid, line])
				for h: int in humans:
					lesson_line.rpc_id(h, mid, line)
			lesson.said.clear()
		m["snap"] = float(m["snap"]) + delta
		if float(m["snap"]) >= SNAPSHOT_INTERVAL:
			m["snap"] = float(m["snap"]) - SNAPSHOT_INTERVAL
			var snap := sim.snapshot()
			for h: int in humans:
				receive_snapshot.rpc_id(h, mid, snap)
		var deserted := humans.is_empty() and bool(m.get("had_humans", true))
		if sim.finished or deserted:
			var winner := sim.winner_id
			if deserted and not sim.finished:
				# Everybody human left: the monster (if any) keeps its lair.
				winner = (m["bots"] as Dictionary).keys()[0] if not (m["bots"] as Dictionary).is_empty() else 0
			var potions_left := {}
			for f: FighterSim in sim.fighters.values():
				if f.kind.is_empty():
					potions_left[f.id] = f.potions
			for h: int in humans:
				_peer_match.erase(h)
				match_end.rpc_id(h, mid)
			matches.erase(mid)
			_log("fight %d over, winner %d" % [mid, winner])
			match_finished.emit(mid, winner, potions_left)


## The game is won (world.gd _victory): every fight still going stops where it is, nobody wins it,
## and its players leave the arena (the finale starts for everyone).
func server_stop_all() -> void:
	for mid: int in matches.keys():
		for h: int in (matches[mid] as Dictionary)["humans"]:
			_peer_match.erase(h)
			match_end.rpc_id(h, mid)
		_log("fight %d stopped: the game is over" % mid)
	matches.clear()


# --- RPCs ------------------------------------------------------------------

@rpc("any_peer", "unreliable_ordered")
func submit_input(move: Vector2, block: bool, held: bool, attack_seq: int, dodge_seq: int, drink_seq: int, steer: int = 0) -> void:
	if not multiplayer.is_server():
		return
	_server_apply_input(multiplayer.get_remote_sender_id(), move, block, held, attack_seq, dodge_seq, drink_seq, steer)


@rpc("authority", "call_local", "reliable")
func match_begin(mid: int, location: String, names: Dictionary, countdown: float = 0.0,
		ready: String = "", go: String = "", music: String = "", intro: String = "", level: String = "",
		zoom: float = 1.0) -> void:
	_clear_visuals()
	Music.want("scontro", music)
	current_match = mid
	roster = names
	_build_visuals(location)
	if zoom < 1.0:   # seen from further back, on a wider floor (not the dragon's: _zoom_for)
		_zoom_to(zoom, Vector2(640.0, SWARM_PIN_Y))
		_cam_still = false
	# Counted from now, once the arena is built (the server started it a moment ago).
	_countdown_end = _now() + countdown if countdown > 0.0 else 0.0
	if not ready.is_empty():
		_hud.ready_text = ready
	if not go.is_empty():
		_hud.go_text = go
	if use_bot:
		_bot = BotBrain.new()
		_bot.back_z = ArenaSim.back_z(location)
		if zoom < 1.0:
			_bot.floor_x = wide_floor_x()
	if not intro.is_empty():
		if _intro_seen or use_bot:
			_end_intro()
		else:
			_intro_seen = true
			_play_intro(intro)


## The film over the whole screen. The fight's music starts with it (its opening is slow and dark)
## and goes on into the fight without a break.
func _play_intro(path: String) -> void:
	_intro = CanvasLayer.new()
	_intro.layer = 5
	_stage.add_child(_intro)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.add_child(black)
	var box := AspectRatioContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch_mode = AspectRatioContainer.STRETCH_FIT
	box.ratio = 16.0 / 9.0
	_intro.add_child(box)
	var v := VideoStreamPlayer.new()
	var stream := VideoStreamTheora.new()
	stream.file = path
	v.stream = stream
	v.expand = true
	box.add_child(v)
	# Painted like the finale's films (pittura.gdshader, a pass over what is under it on the screen).
	if OS.get_environment("FINALE_PITTURA") != "0":
		var paint := ColorRect.new()
		paint.set_anchors_preset(Control.PRESET_FULL_RECT)
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/pittura.gdshader")
		paint.material = m
		_intro.add_child(paint)
	v.finished.connect(_end_intro)
	v.play()


## The film is over or skipped: the countdown runs from now, here and on the server.
func _end_intro() -> void:
	if _intro != null:
		_intro.queue_free()
		_intro = null
	if current_match == 0:
		return
	_countdown_end = _now() + COUNTDOWN
	if multiplayer.is_server():
		_server_skip_intro(multiplayer.get_unique_id(), current_match)
	else:
		skip_intro.rpc_id(1, current_match)


## A line of the Castellano's lesson (lezione.gd): written at the bottom of the arena with what to
## press, and said aloud (castellano_testi.gd VOICE) over the last one.
@rpc("authority", "call_local", "reliable")
func lesson_line(mid: int, id: String) -> void:
	if mid != current_match or _hud == null or not CastellanoTesti.LINES.has(id):
		return
	_hud.lesson_text = tr(str(CastellanoTesti.LINES[id]))
	# A step's line comes with what to press; the praise after it, with nothing.
	_hud.lesson_hint = id if CastellanoTesti.HINTS.has(id) else ""   # filled in as it is drawn: the pad or the keys, whichever is in hand
	_hud.lesson_since = _now()
	if _lesson_voice != null and is_instance_valid(_lesson_voice):
		_lesson_voice.queue_free()
	var path := CastellanoTesti.VOICE % id
	if ResourceLoader.exists(path):
		_lesson_voice = UiSound.play(self, path, 2.0)


var _lesson_voice: AudioStreamPlayer = null


@rpc("authority", "call_local", "reliable")
func match_end(mid: int) -> void:
	if mid != current_match:
		return
	current_match = 0
	_clear_visuals()
	Music.want("scontro", "")
	Music.duck(false)


@rpc("authority", "call_local", "unreliable_ordered")
func receive_snapshot(mid: int, data: Array) -> void:
	if mid != current_match:
		return
	_deliver(_on_snapshot.bind(data), 0.0)


@rpc("authority", "call_local", "reliable")
func receive_events(mid: int, events: Array) -> void:
	if mid != current_match:
		return
	var me := multiplayer.get_unique_id()
	for e: Dictionary in events:
		# My own knight is drawn without interpolation delay, so my events show at once.
		var mine := int(e.get("attacker", 0)) == me or int(e.get("target", 0)) == me
		var extra := 0.0 if mine or e["type"].begins_with("round") else INTERP_DELAY
		# An execution's effects must land with the executioner's blade: if he is a remote
		# (interpolated, so shown late) knight, wait for his animation even when I am the victim.
		if e["type"].begins_with("execut") and int(e.get("attacker", 0)) != me:
			extra = INTERP_DELAY
		_deliver(_on_event.bind(e), extra)


# --- Client: latency simulation ---------------------------------------------

func _deliver(fn: Callable, extra_delay: float) -> void:
	var one_way := 0.0 if multiplayer.is_server() else lag_ms / 2000.0
	var d := one_way + extra_delay
	if d <= 0.0:
		fn.call()
	else:
		_delayed.append({"due": _now() + d, "fn": fn})


func _flush_delayed() -> void:
	if _delayed.is_empty():
		return
	var now := _now()
	var keep: Array = []
	for item: Dictionary in _delayed:
		if float(item["due"]) <= now:
			(item["fn"] as Callable).call()
		else:
			keep.append(item)
	_delayed = keep


# --- Client: input ------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if _intro != null and e.is_pressed() and not e.is_echo() \
			and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		_end_intro()
		return
	Controls.note(e)
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.3):
		_pad_last = true
	elif e is InputEventKey:
		_pad_last = false
	if _hud != null:
		_hud.pad = _pad_last


## Test (BOT_LONTANO): the bot knight keeps 450 to 650 away from the nearest monster, never striking.
func _keep_away(cmd: Dictionary) -> void:
	var frame := _latest_frame()
	var me: Dictionary = frame.get(multiplayer.get_unique_id(), {})
	if me.is_empty():
		return
	var near := INF
	var dx := 0.0
	for f: Dictionary in frame.values():
		if str(f["kind"]).is_empty() or float(f["hp"]) <= 0.0:
			continue
		var d := float(f["x"]) - float(me["x"])
		if absf(d) < near:
			near = absf(d)
			dx = d
	if near == INF:
		return
	var go := -signf(dx) if near < 450.0 else (signf(dx) if near > 650.0 else 0.0)
	cmd["move"] = Vector2(go, 0.0)
	_attack_seq -= 1 if cmd["attack"] else 0


func _gather_and_send_input(delta: float) -> void:
	var move := Vector2.ZERO
	var block := false
	var held := false
	var steer := 0   # a bot's knight turns by himself
	if _bot != null:
		var cmd := _bot.think(multiplayer.get_unique_id(), _latest_frame(), delta)
		move = cmd["move"]
		block = cmd["block"]
		held = cmd["held"]
		if cmd["attack"]:
			_attack_seq += 1
		if cmd["dodge"]:
			_dodge_seq += 1
		if OS.get_environment("BOT_CARICA") != "":   # test (videos): every blow he starts he holds, so it charges
			if cmd["attack"]:
				_carica_left = 1.0
			_carica_left -= delta
			held = held or _carica_left > 0.0
		if OS.get_environment("BOT_LONTANO") != "":   # test: he only keeps away from the monsters (450-650 off)
			_keep_away(cmd)
			move = cmd["move"]
	else:
		move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		steer = 2 if InputMap.has_action("retreat") and Input.is_action_pressed("retreat") else 1
		block = Input.is_action_pressed("block")
		held = Input.is_action_pressed("attack")
		var thrust_press := InputMap.has_action("thrust") and Input.is_action_just_pressed("thrust")
		if not _pad_last:
			if Input.is_action_just_pressed("attack"):
				_attack_seq += 1
		elif thrust_press:            # R1 + Square (or Square alone): the thrust, at once
			_r1_wait = 0.0
			_attack_seq += 1
			_thrust_t = 0.25
			_plain_t = 0.0
		elif Input.is_action_just_pressed("attack"):
			_r1_wait = R1_CHORD       # R1: a blow, unless Square comes with it
		if _r1_wait > 0.0:
			_r1_wait -= delta
			if _r1_wait <= 0.0:
				_r1_wait = 0.0
				_attack_seq += 1
				_thrust_t = 0.0
				_plain_t = 0.25
		if Input.is_action_just_pressed("dodge"):
			_dodge_seq += 1
		_thrust_t = maxf(0.0, _thrust_t - delta)
		_plain_t = maxf(0.0, _plain_t - delta)
		if _thrust_t > 0.0 or _plain_t > 0.0:
			var face := int((_latest_frame().get(multiplayer.get_unique_id(), {}) as Dictionary).get("facing", 1))
			if _thrust_t > 0.0:
				move.x = float(face)
			elif move.x * face > 0.4:
				move.x = 0.4 * face
		# Circle on the pad: a shoulder bash in one press (the same as block held + attack).
		if InputMap.has_action("bash") and Input.is_action_just_pressed("bash"):
			_attack_seq += 1
			_bash_t = 0.2
		_bash_t = maxf(0.0, _bash_t - delta)
		block = block or _bash_t > 0.0

	if multiplayer.is_server():
		_server_apply_input(1, move, block, held, _attack_seq, _dodge_seq, _drink_seq, steer)   # listen host plays locally
		return
	var a := _attack_seq
	var d := _dodge_seq
	var q := _drink_seq
	var send := func() -> void: submit_input.rpc_id(1, move, block, held, a, d, q, steer)
	if lag_ms > 0:
		_delayed.append({"due": _now() + lag_ms / 2000.0, "fn": send})
	else:
		send.call()


# --- Client: snapshots and rendering ------------------------------------------

static func _fields(arr: Array) -> Dictionary:
	return {"id": int(arr[0]), "x": float(arr[1]), "z": float(arr[2]), "facing": int(arr[3]),
		"state": int(arr[4]), "state_t": float(arr[5]), "hp": float(arr[6]), "stamina": float(arr[7]),
		"color": int(arr[8]), "wins": int(arr[9]),
		"attack": str(FighterSim.ATTACK_NAMES[clampi(int(arr[10]), 0, FighterSim.ATTACK_NAMES.size() - 1)]),
		"max_hp": float(arr[11]) if arr.size() > 11 else FighterSim.MAX_HP,
		"kind": str(arr[12]) if arr.size() > 12 else "",
		"potions": int(arr[13]) if arr.size() > 13 else 0,
		"max_stamina": float(arr[14]) if arr.size() > 14 else FighterSim.MAX_STAMINA,
		"weapon": str(arr[15]) if arr.size() > 15 else "",
		"finish": int(arr[16]) if arr.size() > 16 else 0,
		"exec_back": float(arr[17]) if arr.size() > 17 else 0.0,
		"thrown": arr.size() > 18 and int(arr[18]) != 0,
		"slow": float(arr[19]) if arr.size() > 19 else 1.0,
		"pool": arr.size() > 20 and int(arr[20]) != 0}


func _on_snapshot(data: Array) -> void:
	var frame := {}
	for arr: Array in data:
		frame[int(arr[0])] = _fields(arr)
	_snapshots.append({"t": _now(), "f": frame})
	while _snapshots.size() > MAX_SNAPSHOTS:
		_snapshots.pop_front()


func _latest_frame() -> Dictionary:
	return {} if _snapshots.is_empty() else _snapshots[-1]["f"]


const STEP_JUMP := 150.0   # a fighter moved further than this between two snapshots stepped out of sight

## Remote knights are interpolated between the two snapshots around (now - INTERP_DELAY).
## The local knight uses the newest snapshot, to keep input lag as small as possible.
func _render_frame() -> Dictionary:
	var latest := _latest_frame()
	var out := {}
	var me := multiplayer.get_unique_id()
	var rt := _now() - INTERP_DELAY
	var older := -1
	for i in range(_snapshots.size() - 1, -1, -1):
		if float(_snapshots[i]["t"]) <= rt:
			older = i
			break
	for id: int in latest:
		var f: Dictionary = latest[id]
		if id != me and older >= 0 and older + 1 < _snapshots.size():
			var f0: Dictionary = _snapshots[older]["f"]
			var f1: Dictionary = _snapshots[older + 1]["f"]
			if f0.has(id) and f1.has(id):
				var t0: float = _snapshots[older]["t"]
				var t1: float = _snapshots[older + 1]["t"]
				var alpha := clampf((rt - t0) / maxf(0.001, t1 - t0), 0.0, 1.0)
				f = (f1[id] as Dictionary).duplicate()
				if absf(float(f1[id]["x"]) - float(f0[id]["x"])) < STEP_JUMP:   # not across the Witness's step
					f["x"] = lerpf(float(f0[id]["x"]), float(f1[id]["x"]), alpha)
					f["z"] = lerpf(float(f0[id]["z"]), float(f1[id]["z"]), alpha)
		out[id] = f
	return out


func _process(delta: float) -> void:
	Watchdog.step = "arena (disegno)"
	if _hud == null:
		return
	var frame := _render_frame()
	var me := multiplayer.get_unique_id()

	# Hit-stop freezes only the knights' poses; the simulation keeps running.
	if _hitstop > 0.0:
		_hitstop -= delta
	else:
		for id: int in frame:
			var view = _views.get(id)
			if view == null:
				var kind: String = frame[id].get("kind", "")
				if Monsters.has_art(kind):
					view = SpriteKnightView.new()
					# Which of its kind this one is (by id, the same on every screen): the second and
					# third of the same monster get another variant, so they are not clones.
					var same := frame.keys().filter(func(o: int) -> bool:
						return o < id and str(frame[o].get("kind", "")) == kind).size()
					view.set_monster(kind, same)
					if Monsters.info(kind).has("zoom"):
						_zoom_for(kind)
				else:
					view = SpriteKnightView.new() if SpriteKnightView.available() else KnightView.new()
					if view is SpriteKnightView:
						view.set_weapon(str(frame[id].get("weapon", "")))
				view.is_local = id == me
				if view.has_method("set_light") and not _arena_light.is_empty():
					view.set_light(_arena_light)
				_world.add_child(view)
				if not (view is SpriteKnightView) and int(frame[id]["color"]) >= 4:
					view.modulate = Color(0.45, 0.45, 0.45)
				_views[id] = view
			# An enemy knight (a duel: no monster on the field) carries no name, only his health bar.
			var foe: bool = id != me and str(frame[id].get("kind", "")).is_empty() \
				and not frame.values().any(func(o: Dictionary) -> bool: return not str(o.get("kind", "")).is_empty())
			view.display_name = "" if foe else roster.get(id, "?")
			view.apply(frame[id], delta)
			_last_seen[id] = frame[id]
		if _spirits != null:
			_spirits.filmed = _views.keys().filter(func(id: int) -> bool:
				return _views[id] is SpriteKnightView and _views[id].films_haunt())
			_spirits.show_frame(frame, delta)
		if _gaze != null:
			var eyes := {}   # the guardian's eyes as its gesture draws them: the beam leaves them
			for id: int in _views:
				if _views[id] is SpriteKnightView and not (_views[id] as SpriteKnightView).monster.is_empty():
					var at: Vector2 = (_views[id] as SpriteKnightView).eyes_point()
					if at != Vector2.INF:
						eyes[id] = at
			_gaze.eyes = eyes
			var chests := {}   # ...and strikes the knights on the chest
			for id: int in _views:
				if _views[id] is SpriteKnightView and (_views[id] as SpriteKnightView).monster.is_empty():
					chests[id] = (_views[id] as SpriteKnightView).chest_point()
			_gaze.chests = chests
			_gaze.show_frame(frame, delta)
		if _step != null:
			_step.show_frame(frame, delta)
		if _zap != null:
			var hands := {}   # the Witness's free hand as drawn: its lightning leaves it
			var chests := {}
			for id: int in _views:
				var v = _views[id]
				if not v is SpriteKnightView:
					continue
				if (v as SpriteKnightView).monster.is_empty():
					chests[id] = (v as SpriteKnightView).chest_point()
				else:
					var at: Vector2 = (v as SpriteKnightView).hand_point()
					if at != Vector2.INF:
						hands[id] = at
			_zap.hands = hands
			_zap.chests = chests
			_zap.show_frame(frame, delta)
			var shaking := _zap.shaking()
			for id: int in _views:
				if _views[id] is SpriteKnightView:
					(_views[id] as SpriteKnightView).shaking = shaking.has(id)
		# The fallen taken off the field go on playing their fall to its last frame, and lie there.
		for c: Array in _corpses:
			if is_instance_valid(c[0]):
				var f: Dictionary = c[1]
				f["state_t"] = float(f["state_t"]) + delta   # its time runs on, as the server's would
				(c[0] as Node2D).apply(f, delta)
		# A knight on his knees: the monsters' finishers start decoding (they load only when needed).
		if frame.values().any(func(f: Dictionary) -> bool: return int(f["state"]) == FighterSim.State.DOWNED):
			var weapon := ""   # the film shows the knight with his own weapon set
			var down: Node2D = null
			for id in frame:
				if int(frame[id]["state"]) == FighterSim.State.DOWNED and _views.get(id) is SpriteKnightView \
						and _views[id].monster.is_empty():
					weapon = _views[id].weapon_name
					down = _views[id]
					break
			for v in _views.values():
				if not v.has_method("prefetch_finish"):
					continue
				if not v.monster.is_empty():
					v.use_finish_for(weapon)
					v.prefetch_finish()
					if down != null and v.burns():
						down.prefetch_burn()   # he may burn: his own film of it
				elif down != null and v != down and not v.is_downed():
					v.use_film_for(down)   # a knight may finish him: his film for that knight
					v.prefetch_finish()
		# A monster that roots (monsters.gd "ranged") may bind a knight at any moment: the knights'
		# film of it decodes as the fight starts (left for later like a finisher).
		if _views.values().any(func(v: Node2D) -> bool: return v is SpriteKnightView and not v.monster.is_empty() \
				and Monsters.info(v.monster).has("ranged")):
			for v in _views.values():
				if v is SpriteKnightView and v.monster.is_empty():
					v.prefetch_roots()
		if _cold:
			_breathe(frame)
		# Kneeling knights bleed.
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = 0.12
			for v in _views.values():
				if v.has_method("is_downed") and v.is_downed():
					_effects.drip(_field.to_local(v.chest_global()), v.position.y)
		for id: int in _views.keys():
			if not frame.has(id):
				# A fallen monster taken off the field to make room for the next wave stays on the
				# ground as it lies, until the fight's stage goes; anyone else leaves.
				var gone: Node2D = _views[id]
				if gone.get("state") == FighterSim.State.DEAD and _last_seen.has(id):
					_corpses.append([gone, (_last_seen[id] as Dictionary).duplicate()])
				else:
					gone.queue_free()
				_views.erase(id)
				_last_seen.erase(id)

	# Camera drifts gently toward the fight, which makes the parallax layers move (not round a
	# monster too big for the stage, the dragon: that screen stays still, the beast framed whole).
	# Seen from further back the floor still spans the screen as the usual one did, so the same
	# drift shows no more of the painting's edges; it follows where the fight is on the screen.
	if not frame.is_empty() and not _cam_still:
		var mid_x := 0.0
		for id: int in frame:
			mid_x += float(frame[id]["x"])
		mid_x = _field.position.x + _field.scale.x * mid_x / frame.size()
		var target := clampf(mid_x, 640.0 - ArenaView.CAM_DRIFT, 640.0 + ArenaView.CAM_DRIFT)
		if OS.get_environment("UI_CAM_X") != "":   # test: the camera held this far from the middle
			target = 640.0 + clampf(OS.get_environment("UI_CAM_X").to_float(), -ArenaView.CAM_DRIFT, ArenaView.CAM_DRIFT)
		_camera.position.x = lerpf(_camera.position.x, target, 1.0 - exp(-2.5 * delta))

	# Trauma-based shake on the camera offset only (summed sines, no per-frame noise).
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - SHAKE_DECAY * delta)
		_shake_t += delta * 30.0
		var s := _trauma * _trauma
		_camera.offset = Vector2(SHAKE_MAX.x * s * sin(_shake_t * 1.7), SHAKE_MAX.y * s * sin(_shake_t * 2.3))
	else:
		_camera.offset = Vector2.ZERO

	if _banner_until > 0.0 and _now() > _banner_until:
		_banner_until = 0.0
		_hud.banner = ""
	if not _pending_result.is_empty():
		var playing := _views.values().any(func(v: Node) -> bool: return is_instance_valid(v) and v.has_method("finishing") and v.finishing())
		if not playing or _now() - _pending_since > PENDING_MAX:
			_show_result(_pending_result)
			_pending_result = {}
	_hud.countdown = _countdown_end - _now() if _countdown_end > 0.0 else -INF
	if _hud.countdown <= 0.0 and _horn_at != _countdown_end and _countdown_end > 0.0:
		_horn_at = _countdown_end
		_sting(HORN)
	elif _hud.countdown > 0.0 and ceili(_hud.countdown) != _drum_at:   # a drum beat on every second
		_drum_at = ceili(_hud.countdown)
		_sting(DRUM, -4.0 + (3.0 if _drum_at <= 3 else 0.0))
	_hud.frame = frame
	_hud.roster = roster
	_hud.my_id = me
	var heads := {}   # where each name is written over the head: the bar goes under it
	for id: int in _views:
		var v: Node2D = _views[id]
		var at: Vector2 = v.name_canvas() if v.has_method("name_canvas") \
			else v.get_global_transform_with_canvas() * Vector2(0, -250)
		heads[id] = [at, v.modulate.a]
	_hud.heads = heads


## Snow on the mountains: knights, orcs and trolls breathe out smoke (WeatherFX.BREATHERS), quicker
## when out of breath; not the dead, the fallen or the stone guardian.
func _breathe(frame: Dictionary) -> void:
	var now := _now()
	for id: int in frame:
		var f: Dictionary = frame[id]
		var view = _views.get(id)
		if view == null or not view.has_method("mouth_global") or not WeatherFX.BREATHERS.has(str(f.get("kind", ""))):
			continue
		if int(f["state"]) in [FighterSim.State.DEAD, FighterSim.State.DOWNED, FighterSim.State.EXECUTED]:
			continue
		var tired := float(f.get("stamina", 100.0)) / maxf(1.0, float(f.get("max_stamina", 100.0)))
		if not _breath_at.has(id):
			_breath_at[id] = now + randf() * WeatherFX.next_breath(tired)
		if now >= float(_breath_at[id]):
			_breath_at[id] = now + WeatherFX.next_breath(tired)
			var big := 1.0 if str(f.get("kind", "")).is_empty() else 1.5
			WeatherFX.breath(_stage, view.mouth_global(WeatherFX.MOUTH.get(str(f.get("kind", "")), WeatherFX.MOUTH[""])),
				float(view.facing), big)


func _feedback(trauma: float, hitstop: float) -> void:
	_trauma = clampf(_trauma + trauma, 0.0, 1.0)
	if trauma >= 0.8 and is_instance_valid(_arena_view):   # a heavy blow: the birds take fright
		_arena_view.startle()
	if _hitstop <= 0.0:   # one freeze per impact; don't stack
		_hitstop = hitstop


## The pre-fatality music (assets/audio/scontri/, tools/fatality.py) on the music bus:
## "tensione" when a knight drops to his knees (a choir and a low drum, about 5 s), "colpo" when the
## execution lands (it cuts the tension), "" to fade the tension out (he bled out, the round ended).
const FATALITY_DIR := "res://assets/audio/scontri/fatality_"
const FATALITY_DB := -6.0
var _fatal: AudioStreamPlayer = null
var _fatal_hit: AudioStreamPlayer = null


func _fatality(part: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fatal == null:
		_fatal = _music_player("tensione")
		_fatal_hit = _music_player("colpo")
	if _fatal.has_meta("fade"):
		(_fatal.get_meta("fade") as Tween).kill()
		_fatal.remove_meta("fade")
	match part:
		"tensione":
			Music.duck(true)
			_fatal.volume_db = FATALITY_DB
			_fatal.play()
		"colpo":
			Music.duck(false)
			_fatal.stop()
			_fatal_hit.play()
		_:
			Music.duck(false)
			if _fatal.playing:
				var tw := create_tween()
				tw.tween_property(_fatal, "volume_db", -60.0, 0.6)
				tw.tween_callback(_fatal.stop)
				_fatal.set_meta("fade", tw)


## The war horn as the fight begins, the drum on the countdown (ElevenLabs, tools/suoni_elevenlabs.py),
## on the effects bus.
func _sting(path: String, db := 0.0) -> void:
	if DisplayServer.get_name() == "headless" or not ResFile.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = ResFile.ogg(path)
	p.volume_db = db
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _music_player(part: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := FATALITY_DIR + part + ".ogg"
	if ResFile.exists(path):
		p.stream = ResFile.ogg(path)
	p.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	p.volume_db = FATALITY_DB
	add_child(p)
	return p


## The sounds of an arena event, at the moment its sparks and blood appear. The knight is heard
## (his blade, his armour, his voice); a monster, for now, only when it executes him.
## The knight's sounds in a monster's finisher (tools/suoni_scontri.py), by the moment each starts:
## "start" as it seizes him, "blood" at the finisher film's first blood (its meta), "kill" as it kills him.
## The fallen knight's blade goes into his throat long before the kill, and he drops at the kill;
## the horned one's branches squeeze him from the start, so its "agonia" runs on to his death.
const EXEC_VOICE := {
	"": {"kill": "stritolato"},
	"cavaliere_caduto": {"blood": "gorgoglio", "kill": "crollo"},
	"cornuto": {"start": "agonia"},
}


## The knight's sounds in `by`'s finisher at `moment` ("start" also sets off the "blood" one).
func _exec_voice(by, target, moment: String) -> void:
	var v: Dictionary = EXEC_VOICE.get(by.monster, EXEC_VOICE[""])
	if v.has(moment):
		target.sound(v[moment])
	if moment == "start" and v.has("blood"):
		var meta: Dictionary = by.clip("esecuzione").get("meta", {})
		var blood: Array = meta.get("blood", [])
		var wait := float(blood[0][0]) / float(meta.get("fps", 24.0)) if not blood.is_empty() else 0.0
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			if is_instance_valid(target) and target.state == FighterSim.State.EXECUTED:
				target.sound(v["blood"]))


## A finisher film that brings its own sound ("soundtrack": a sound of the monster's bank, made from
## the film's audio by tools/suoni_scontri.py): it replaces the roar, the blow and the knight's cries.
func _soundtrack(by) -> String:
	if not (by is SpriteKnightView) or by.monster.is_empty():
		return ""
	return String(by.clip("esecuzione").get("meta", {}).get("soundtrack", ""))


## A monster's own cry late in its finisher film ("cry": [frame, sound] in its anim.json: the
## werewolf howls over the body), while that finisher still plays.
func _finish_cry(by) -> void:
	var meta: Dictionary = by.clip("esecuzione").get("meta", {})
	var cry: Array = meta.get("cry", [])
	if cry.size() < 2:
		return
	get_tree().create_timer(float(cry[0]) / float(meta.get("fps", 24.0))).timeout.connect(func() -> void:
		if is_instance_valid(by) and by.finish_time() >= 0.0:
			by.sound(String(cry[1])))


func _sound_for(type: String, by, target, heavy: bool) -> void:
	var by_knight: bool = by is SpriteKnightView and by.monster.is_empty()
	var on_knight: bool = target is SpriteKnightView and target.monster.is_empty()
	match type:   # the pre-fatality music: a knight on his knees, until the blow or the end
		"downed": _fatality("tensione")
		"executed": _fatality("colpo")
		"bled_out", "round_end": _fatality("")
	match type:
		"hit", "kill", "downed":
			if on_knight:
				target.sound("a_terra" if type == "downed" else "colpito")
				return
			if by_knight:
				by.sound("impatto_forte" if heavy or type == "kill" else "impatto")
			if target is SpriteKnightView:   # a monster's own voice (only those with a full bank)
				target.sound({"hit": "colpito", "downed": "a_terra", "kill": "morte"}[type])
		"block", "parry", "guard_break":
			if on_knight:
				target.sound("guardia_rotta" if type == "guard_break" and target.has_sound("guardia_rotta") else "parata")
			elif by_knight:
				by.sound("parata")
		"execution_start":
			if on_knight and not by_knight and by is SpriteKnightView:
				by.use_finish_for(target.weapon_name)
			var track := _soundtrack(by)
			if not track.is_empty():   # the film's own sound: monster and knight in one
				var back: float = by.exec_back() if by is SpriteKnightView else 0.0
				if back <= 0.0:
					by.sound(track)
					return
				by.sound("parata")   # from afar: it glides back first, the film comes after
				get_tree().create_timer(back).timeout.connect(func() -> void:
					if is_instance_valid(by) and by.state == FighterSim.State.EXECUTING:
						by.sound(track))
				return
			if by is SpriteKnightView:
				by.sound("carica_forte" if by_knight else "esecuzione")
			if on_knight and not by_knight:   # seized
				_exec_voice(by, target, "start")
		"executed":
			if not _soundtrack(by).is_empty():
				return
			if by is SpriteKnightView:
				by.sound("impatto_forte" if by_knight else "esecuzione_colpo")
			if on_knight and not by_knight:   # crushed, choked, eaten
				_exec_voice(by, target, "kill")
			if by_knight and target is SpriteKnightView and not target.monster.is_empty():
				target.sound("morte")   # a beheaded monster's last cry
		"bled_out":
			if target is SpriteKnightView:
				target.sound("morte")
		"pool_rise":   # the slime up out of its puddle
			if by is SpriteKnightView:
				by.rise_from_pool()
				if by.has_sound("verso"):
					by.sound("verso")


## A struck fighter spills: a knight blood, a monster what it is made of (Monsters.GORE).
func _spill(target, at: Vector2, dir: int, amount: int, ground: float) -> void:
	var kind: String = str(target.get("monster")) if target != null and target.get("monster") != null else ""
	var g := Monsters.gore(kind)
	if g.is_empty():
		_effects.blood(at, dir, amount, ground)
	else:
		_effects.blood(at, dir, amount, ground, g[0], float(g[1]))


const FIRE_SPARK := Color("ff8a2a")
const ROOT_EARTH := Color("4a3018")
## The guardian's stone on a knight: its dust and chips.
const STONE_DUST := Color("a39d92")


func _on_event(e: Dictionary) -> void:
	var type: String = e["type"]
	var x: float = e.get("x", 0.0)
	var z: float = e.get("z", 0.0)
	var dir: int = e.get("dir", 1)
	var ground := ArenaSim.floor_y(z)
	var body := Vector2(x, ground - 115.0 * ArenaSim.depth_scale(z))
	var target = _views.get(int(e.get("target", 0)))
	var atk: String = e.get("attack", "")
	var heavy := atk == "pesante"
	_sound_for(type, _views.get(int(e.get("attacker", 0))), target, heavy)
	if type == "mud_land" and e.get("sink", false):   # the slime down into its mud where it stood
		var by = _views.get(int(e.get("attacker", 0)))
		if by is SpriteKnightView and by.has_sound("a_terra"):
			by.sound("a_terra")
	if _mud != null:
		_mud.on_event(e)
	if _spirits != null:
		_spirits.on_event(e)
	if _gaze != null:
		if type == "gaze_warn":   # its eyes: how high, from the monster's size
			var by = _views.get(int(e.get("attacker", 0)))
			if by is SpriteKnightView and not by.monster.is_empty():
				e["from_h"] = float(Monsters.info(by.monster).get("height", 300.0)) * FighterSim.EYES.y
		_gaze.on_event(e)
	if _step != null:
		_step.on_event(e)
	if _zap != null:
		_zap.on_event(e)
	if e.get("fire", false) and (type == "hit" or type == "downed"):
		# The dragon's flames: no blood, the knight smokes and sparks.
		if target != null:
			target.flash()
		_effects.sparks(body, 26, FIRE_SPARK)
		_effects.sparks(body + Vector2(0, -60), 14, Color("ffd36b"))
		_feedback(0.9, 0.1)
		return
	match type:
		"hit":
			if target != null:
				target.flash()
			if atk == "spallata":
				_effects.sparks(body + Vector2(-dir * 20.0, 0.0), 8, Color("d8c6a0"))
				# With the mace the bash is a blow of the mace that knocks the enemy off balance.
				var by = _views.get(int(e.get("attacker", 0)))
				var mace: bool = by is SpriteKnightView and by.weapon_name == "mazza"
				_effects.float_text(body + Vector2(0, -90), "Sbilanciato!" if mace else "Spallata!", Color("6b4423"))
				_feedback(0.35, 0.04)
			else:
				_spill(target, body, dir, 30 if heavy else 14, ground)
				_feedback(0.8 if heavy else 0.45, 0.11 if heavy else 0.06)
			if e.get("shatter", false):   # a statue struck: the stone flies off him in chips
				_effects.sparks(body, 40, STONE_DUST)
				_effects.sparks(body + Vector2(0, -50), 20, Color("6f6a62"))
				_feedback(0.9, 0.12)
				if heavy:
					_effects.float_text(body + Vector2(0, -90), "Colpo pesante!", Color("b3302c"))
		"kill", "downed":
			_spill(target, body, dir, 48 if heavy else 36, ground)
			if target != null:
				target.flash()
			_feedback(1.0 if heavy else 0.9, 0.15 if heavy else 0.13)
		"execution_start":
			_feedback(0.25, 0.0)
			var killer = _views.get(int(e.get("attacker", 0)))
			if target is SpriteKnightView and killer is SpriteKnightView:
				killer.use_finish_for(target.weapon_name)
				if killer.monster.is_empty():
					killer.use_film_for(target)   # a knight: his film with that knight, if there is one
				killer.fire_victim = target if killer.burns() else null   # its breath aims at him
				killer.z_index = 0   # (in front of him only once its foot is on him: "executed")
				_finish_cry(killer)
			if target is SpriteKnightView and killer is SpriteKnightView and killer.devours():
				var meal := Devour.new()
				meal.setup(killer, target, _effects)
				_world.add_child(meal)
		"executed":
			# Beheading: the head flies off, the neck spurts, the camera kicks hard.
			# A monster has no blade: it crushes the knight, who falls with his head on,
			# or does what its "finish" says (scripts/monsters.gd).
			var by = _views.get(int(e.get("attacker", 0)))
			if by is SpriteKnightView and by.devours():
				_feedback(1.0, 0.18)   # gone down the throat: the blood is devour.gd's
				return
			if by is SpriteKnightView and by.finish_kind() == "crush" and target is SpriteKnightView:
				# The dragon's foot: flattened where he knelt, blood bursting out from under it;
				# the foot is on him, in front of him.
				target.crush()
				by.z_index = 1
				# The troll's finisher's blood (devour.gd _bleed): three bursts out of him, where
				# he lies (global, into the effects' own space: the dragon's arena is zoomed).
				var floor_y: float = _effects.to_local(target.global_position).y
				for b: Array in target.crush_blood():
					var spurt := func(at: Vector2, amount: int) -> void:
						if not is_instance_valid(_effects):
							return   # the fight was torn down in the meantime
						var p: Vector2 = _effects.to_local(at)
						_effects.blood(p, dir, amount, floor_y)
						_effects.blood(p, -dir, amount / 3, floor_y)
						if amount >= 100:
							_effects.fountain(p, dir, 0.5, floor_y)
							_effects.pool(Vector2(p.x, floor_y), amount * 0.3)
					if float(b[0]) <= 0.0:
						spurt.call(b[1], b[2])
					else:
						get_tree().create_timer(float(b[0])).timeout.connect(spurt.bind(b[1], b[2]))
				_feedback(1.0, 0.25)
				return
			if by is SpriteKnightView and by.finish_kind() == "eat" and target is SpriteKnightView:
				# The dragon's jaws close on him: he is gone, only blood left where he knelt.
				target.swallowed()
				_effects.blood(body, dir, 70, ground)
				_effects.blood(body + Vector2(0, -30), -dir, 40, ground)
				_effects.pool(Vector2(x, ground), 40.0)
				_feedback(1.0, 0.2)
				return
			if by is SpriteKnightView and by.burns() and target is SpriteKnightView:
				# Burnt where he kneels: he catches fire, flails, falls and smoulders
				# (sprite_knight_view.gd burn).
				target.burn()
				_effects.sparks(body, 40, FIRE_SPARK)
				_effects.sparks(body + Vector2(0, -70), 24, FIRE_SPARK)
				_feedback(1.0, 0.2)
				return
			if e.get("weapon", "spada") == "spada" and target != null and target.has_method("decapitate"):
				var neck: Vector2 = _field.to_local(target.neck_global())
				var head: Node2D = target.decapitate(_effects)
				_stage.add_child(head)
				_effects.fountain(neck, -dir, 1.6, ground)
				_effects.pool(Vector2(x, ground), 46.0)
			else:
				_effects.blood(body, dir, 60, ground)
				_effects.pool(Vector2(x, ground), 46.0)
			_effects.blood(body + Vector2(0, -40), -dir, 40, ground)
			_feedback(1.0, 0.22)
		"bled_out":
			_effects.pool(Vector2(x, ground), 38.0)
		"block":
			_effects.sparks(body + Vector2(-dir * 25.0, -5.0), 10, Color("ffd36b"))
			_feedback(0.2, 0.0)
		"parry":
			_effects.sparks(body + Vector2(-dir * 25.0, -5.0), 26, Color("fff2b0"))
			_effects.float_text(body + Vector2(0, -90), "Parata!", Color("3b6ea8"))
			_feedback(0.5, 0.08)
		"guard_break":
			_effects.sparks(body, 18, Color("ffd36b"))
			_effects.float_text(body + Vector2(0, -90), "Guardia rotta!", Color("b3302c"))
			_feedback(0.5, 0.06)
		"dodge":
			_effects.float_text(body + Vector2(0, -90), "Schivata", Color("4f8a4b"))
		"rumble":   # the horned one's roots about to come up under him: the ground stirs (the cue to dodge)
			_effects.sparks(Vector2(x, ground - 6.0), 16, ROOT_EARTH)
			_effects.sparks(Vector2(x, ground - 6.0), 8, Color("8a5a2e"))
			_feedback(0.3, 0.0)
		"mud_aim":   # the slime takes aim with its clod: where it will land is shown (ArenaMud), the cue to move
			_feedback(0.2, 0.0)
		"mudded":   # its clod got him: he slips in the mud it leaves (ArenaMud draws the splash)
			if target != null:
				target.sound("colpito")
			_feedback(0.55, 0.06)
		"slipped":   # he stepped into a puddle
			_feedback(0.35, 0.0)
		"haunt_warn":   # the fallen knight calls: the ground stirs pale under him (the cue to dodge)
			_effects.sparks(Vector2(x, ground - 6.0), 14, Color("b9c3c9"))
			_feedback(0.3, 0.0)
		"gaze_warn":   # the guardian's eyes blaze: its beam is coming (ArenaGaze draws it; the cue to dodge)
			_feedback(0.3, 0.0)
		"petrified":   # the beam got him: stone climbs him (his view greys him from the feet up)
			_effects.sparks(Vector2(x, ground - 8.0), 22, STONE_DUST)
			_effects.sparks(body, 12, Color("ffae4a"))
			_feedback(0.55, 0.06)
		"unpetrified":   # the stone crumbles off him by itself
			_effects.sparks(body, 26, STONE_DUST)
			_effects.sparks(Vector2(x, ground - 20.0), 14, Color("6f6a62"))
		"haunted":   # the spectres are on him (ArenaSpirits draws them circling him)
			_effects.sparks(body, 20, Color("cfd8de"))
			_feedback(0.55, 0.06)
		"rooted":   # caught: the roots burst out round his legs (drawn by his view while he is held)
			_effects.sparks(Vector2(x, ground - 10.0), 26, ROOT_EARTH)
			_effects.sparks(Vector2(x, ground - 40.0), 10, Color("8a5a2e"))
			_feedback(0.55, 0.06)
		"drink":
			_effects.float_text(body + Vector2(0, -90), "Beve...", Color("4f8a4b"))
		"tired":   # an attack press refused: not enough stamina for the blow (once a second at most)
			var who := int(e.get("target", 0))
			if _now() >= float(_tired_until.get(who, 0.0)):
				_tired_until[who] = _now() + 1.0
				_effects.float_text(body + Vector2(0, -90), "Senza fiato!", Color("8a8070"))
		"healed":
			_effects.sparks(body, 16, Color("9fe08a"))
			_effects.float_text(body + Vector2(0, -90), tr("+%d vita") % int(FighterSim.DRINK_HEAL), Color("3f7f3a"))
		"round_end":
			var w := int(e.get("winner", 0))
			var result := _result_for(w)
			# Not over a finisher: the result waits for it to end (the dragon done chewing).
			if _views.values().any(func(v: Node) -> bool: return v.has_method("finishing") and v.finishing()):
				_pending_result = result
				_pending_since = _now()
			else:
				_show_result(result)
			if _views.has(w) and _views[w].has_method("celebrate"):
				_views[w].celebrate(true)
			_banner_until = 0.0
		"round_start":
			_hud.banner = tr("Round %d") % int(e.get("round", 0))
			_pending_result = {}
			_hud.show_result({})
			for v in _views.values():
				if v.has_method("celebrate"):
					v.celebrate(false)
			_banner_until = _now() + 1.2
			_effects.clear_stains()
			SpriteKnightView.release_finishers()   # played: off the card until someone kneels again


## The difficulty fights run at: the game's own with friends, else the host's options.
func _difficulty() -> String:
	return fixed_difficulty if not fixed_difficulty.is_empty() else str(Settings.get_value("difficolta"))

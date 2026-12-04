extends SceneTree
## Lair waves through game.gd, headless.
## A level 1 lair is a swarm: 6-10 weak monsters walk in from the left and right edges, a few at a
## time, never more than three standing; the fallen make room. A level 1 lair set to a count
## (debug, the tour) still sends its waves from the back of the arena.
##   godot --headless --path . -s tests/test_waves.gd
const Game = preload("res://scripts/game.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")

var g: Node
var n := 0
var _fails := 0
var _total := 0          # the swarm's size
var _seen := {}          # every monster id that came on the floor
var _most := 0           # most standing at once
var _from_side := true   # every one came from beyond an edge, walking in
var _first_at := -1      # frame the first came out
var _out_at := -1.0      # ...and the fight's time then
var _half := true        # each with half its life
var _phase := "swarm"


func _initialize() -> void:
	g = Game.new()
	g.dedicated = true
	g.use_bot = true   # no input map here: a bot holds the knight's place
	root.add_child(g)


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func _monsters(sim: Object) -> Array:
	return sim.fighters.values().filter(func(f: FighterSim) -> bool: return not f.kind.is_empty())


func _start(level_count: int) -> void:
	var w := WorldSim.new(3)
	var p := w.add_player(1, "K")
	p["bot"] = true
	p["inv"]["armour"] = ""
	var l: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return int(x["level"]) == 1)[0]
	if level_count > 0:
		l["together"] = level_count
		l["waves"] = 2
	p["pos"] = l["pos"]
	w.set_input(1, Vector2.ZERO, 1)
	var fid := 0
	for e: Dictionary in w.step(0.1):
		if e["type"] == "fight_start":
			fid = int(e["fight"])
	var entries := w.fight_entries(fid)
	if level_count == 0:
		_total = entries.size() - 1
		var kind := str(entries[1]["kind"])
		_half = entries.slice(1).all(func(e: Dictionary) -> bool:
			return is_equal_approx(float(e["max_hp"]), Monsters.hp_of(Monsters.stat(kind, Monsters.HP)) * float(WorldSim.SWARM_HP[1])))
	g.server_start_match(77, "tana", entries)


func _process(_d: float) -> bool:
	n += 1
	if n == 2 and _phase == "swarm":
		_start(0)
	if n <= 2:
		return false
	if not g.matches.has(77):
		if _phase == "swarm":
			_check(false, "the fight is still on")
		return _end()
	var sim: Object = g.matches[77]["sim"]
	if _phase == "swarm":
		return _swarm(sim)
	return _waves(sim)


func _swarm(sim: Object) -> bool:
	if n == 3:
		_check(_total >= 6 and _total <= 10, "level 1: a swarm of %d (6 to 10)" % _total)
		_check(_half, "each with half its life")
		_check(_monsters(sim).is_empty() and int(sim.reserve) == _total, "nobody on the floor at first: they all wait")
	var standing := 0
	for f: FighterSim in _monsters(sim):
		if not _seen.has(f.id):
			_seen[f.id] = true
			if _first_at < 0:
				_first_at = n
				_out_at = float(sim.time)
			_from_side = _from_side and f.entering and (f.x < ArenaSim.ARENA_MIN or f.x > ArenaSim.ARENA_MAX)
		if f.is_alive():
			standing += 1
	_most = maxi(_most, standing)
	# The knight cuts down whoever has come all the way in, a little after it got there.
	if n % 90 == 0:
		for f: FighterSim in _monsters(sim):
			if f.is_alive() and not f.entering:
				f.hp = 0.0
				f.enter(FighterSim.State.DEAD)
				break
	if _seen.size() == _total and int(sim.reserve) == 0:
		_check(_first_at > 0 and _out_at >= Game.COUNTDOWN, "the knight alone on the floor through the countdown: they come out at the cry (%.1f s)" % _out_at)
		_check(_from_side, "each walks in from beyond the left or right edge")
		_check(_most >= 1 and _most <= 3, "never more than three standing (most: %d)" % _most)
		_check(_monsters(sim).size() <= ArenaSim.MAX_FIGHTERS - 1, "the fallen leave the arena (it holds four)")
		g.matches.erase(77)
		_phase = "waves"
		n = 1
		_start(2)
		return false
	if n > 60 * 120:
		_check(false, "the whole swarm came in (%d of %d)" % [_seen.size(), _total])
		return _end()
	return false


func _waves(sim: Object) -> bool:
	if n == 30:
		_check(_monsters(sim).size() == 2 and int(sim.reserve) == 2, "a level 1 lair set to two: two on the floor, two waiting")
		for f: FighterSim in _monsters(sim):
			f.hp = 0.0
			f.enter(FighterSim.State.DEAD)
	if n == 300:
		var alive: Array = _monsters(sim).filter(func(f: FighterSim) -> bool: return f.is_alive())
		_check(alive.size() == 2 and int(sim.reserve) == 0 and not bool(sim.finished), "the first two fall: the other two come in together")
		return _end()
	return false


func _end() -> bool:
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	return true

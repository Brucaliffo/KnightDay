extends SceneTree
## Lair waves through game.gd, headless: a level 1 lair (two, then two more) brings its second
## wave in when the first falls, making room in the arena (it holds four fighters).
##   godot --headless --path . -s tests/test_waves.gd
const Game = preload("res://scripts/game.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")

var g: Node
var n := 0
var _fails := 0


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


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		var w := WorldSim.new(3)
		var p := w.add_player(1, "K")
		p["bot"] = true
		var l: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return int(x["level"]) == 1)[0]
		p["pos"] = l["pos"]
		w.set_input(1, Vector2.ZERO, 1)
		var fid := 0
		for e: Dictionary in w.step(0.1):
			if e["type"] == "fight_start":
				fid = int(e["fight"])
		g.server_start_match(77, "tana", w.fight_entries(fid))
	if n <= 2:
		return false
	if not g.matches.has(77):
		_check(false, "the fight is still on")
		return _end()
	var sim: Object = g.matches[77]["sim"]
	if n == 30:
		_check(_monsters(sim).size() == 2 and int(sim.reserve) == 2, "level 1: two monsters on the floor, two waiting")
		for f: FighterSim in _monsters(sim):
			f.hp = 0.0
			f.enter(FighterSim.State.DEAD)
	if n == 300:
		var alive: Array = _monsters(sim).filter(func(f: FighterSim) -> bool: return f.is_alive())
		_check(alive.size() == 2 and int(sim.reserve) == 0 and not bool(sim.finished), "the first two fall: the other two come in together")
		_check(_monsters(sim).size() == 2, "the fallen leave the arena (it holds four)")
		return _end()
	return false


func _end() -> bool:
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	return true

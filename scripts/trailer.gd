extends Node
## The trailer's director (env TRAILER=1, with a window and --write-movie): it plays one take
## by itself. Title screen, a new solo game started at the Monti castle with its merchants open,
## a walk to the nearest lair (an orc, level 1) won by the fighting bot, the loot taken, a walk
## to the next lair (a troll, level 2) where the knight soon stops defending himself: downed,
## and the troll's finisher. A few seconds of the defeat on the map, then it quits.
## Only drives the game through what a player does (inputs, the shop, the bot): the setup moves
## the host's knight home to the Monti castle and sets the two lairs nearest to it.

const WorldSim = preload("res://scripts/world_sim.gd")
const HOME := 3                  # the Monti castle (south-east)
const MENU_TIME := 7.0
const SHOP_AFTER := 1.5
const SHOP_TIME := 5.0
const FIGHT_BACK := 7.0          # in the troll's arena the knight defends himself this long
const DEFEAT_TIME := 6.0
const LOOT_TIME := 5.0          # the loot screen in view before the bot takes it all
const KNIGHT := "Brancaleone"

var main: Node = null            # main.gd
var world: Node = null           # world.gd
var game: Node = null            # game.gd
var _phase := "menu"
var _t := 0.0
var _targets: Array = []         # lair ids: the orc's, then the troll's
var _fights := 0                 # arenas entered


func _process(delta: float) -> void:
	_t += delta
	match _phase:
		"menu":
			if _t >= MENU_TIME:
				_go("start")
				main.menu_new_game("solo", KNIGHT)
		"start":
			if world.sim != null and world.sim.players.has(1) and not world.my_row().is_empty():
				_setup()
				_go("castle")
		"castle":
			if _t >= SHOP_AFTER and _t - delta < SHOP_AFTER and world.me.has("shop"):
				world.view.open_shop()
			if _t >= SHOP_AFTER + SHOP_TIME:
				if world.view.village.is_open():
					world.view.village.close()
				_go("walk")
		"walk", "fight", "loot":
			_follow_state()
		"defeat":
			if _t >= DEFEAT_TIME:
				_go("end")
				main._quit_gracefully()
	if _phase == "fight" and _fights == 2 and _t >= FIGHT_BACK and game._bot != null:
		game._bot = null          # out of breath and out of luck: no more guard, no more blows
		print("[trailer] the knight stops defending himself")


func _go(phase: String) -> void:
	print("[trailer] %s (after %.1f s in %s)" % [phase, _t, _phase])
	_phase = phase
	_t = 0.0


## Home at the Monti castle; its nearest Monti lair holds an orc (level 1), the next one a troll.
func _setup() -> void:
	var sim: WorldSim = world.sim
	var p: Dictionary = sim.players[1]
	p["home"] = HOME
	p["color"] = HOME
	p["pos"] = WorldSim.CASTLES[HOME]
	# Dressed for the part: chain mail and an iron shield, so the orc goes down every time.
	var inv: Dictionary = p["inv"]
	inv["armour"] = "maglia"
	inv["shield"] = "scudo_ferro"
	inv["gold"] = 140
	var castle: Vector2 = WorldSim.CASTLES[HOME]
	var near: Array = sim.lairs.filter(func(l: Dictionary) -> bool:
		return l["zone"] == "monti" and not bool(l.get("gone", false)))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return castle.distance_to(a["pos"]) < castle.distance_to(b["pos"]))
	for i in 2:
		var l: Dictionary = near[i]
		l["level"] = i + 1
		l["monster"] = WorldSim.MONSTERS["monti"][i]
		l["raided"] = false
		l["together"] = 1
		l["waves"] = 1
		_targets.append(int(l["id"]))
		print("[trailer] lair %d: %s, %.0f from the castle" % [l["id"], l["monster"], castle.distance_to(l["pos"])])
	world.receive_lairs.rpc(sim.public_lairs())


## Walk, fight, loot, walk, fight: follows the knight's state on the map.
func _follow_state() -> void:
	var state := int(world.me.get("state", WorldSim.PState.FREE))
	match state:
		WorldSim.PState.FIGHT:
			if _phase != "fight":
				_fights += 1
				_go("fight")
		WorldSim.PState.LOOT:
			if _phase != "loot":
				_go("loot")
		WorldSim.PState.DEAD:
			_go("defeat")
		WorldSim.PState.FREE:
			if _phase != "walk":
				_go("walk")


## The map input while walking: straight to the next lair, then E. The fighting bot is on
## for the arena that E opens.
func map_move() -> Vector2:
	if _phase != "walk" or _targets.size() <= _fights:
		return Vector2.ZERO
	var row: Array = world.my_row()
	if row.is_empty():
		return Vector2.ZERO
	var pos := Vector2(float(row[1]), float(row[2]))
	var target: Vector2 = world.sim.lairs[_targets[_fights]]["pos"]
	if pos.distance_to(target) < WorldSim.LAIR_RADIUS * 0.6:
		if _t > 0.6:          # a beat on the spot, the prompt showing, then in
			game.use_bot = true
			world._interact_seq += 1
			_t = -1000.0      # pressed once
		return Vector2.ZERO
	return pos.direction_to(target)


## The loot is taken once the loot screen has been seen for a while.
func loot_ok() -> bool:
	return _phase == "loot" and _t >= LOOT_TIME

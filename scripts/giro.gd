extends Node
## A tour of the game that plays itself (env GIRO=1, with a window and --write-movie: tools/giro.sh),
## to film the same take twice and compare looks: a new solo game at the Monti castle, into its
## courtyard, the armourer (a look at the goods, a buy), the tavern and a hand of dice, out of the
## gate onto the map, a look in the backpack, a walk to the nearest lair, the fight (won by the
## fighting bot), the loot, a few seconds of map, then it quits.
## Like scripts/trailer.gd it drives the game only through what a player does: key presses (the
## actions pressed and released here, before anything else reads them) and the map walk.
##
## GIRO=2 (tools/giro.sh <name> 1 2): the long gameplay take, one new game without cuts: the house
## screen (a look at each house, then the Roccabruna), the castle courtyard as above, the map on
## horseback, the first lair, then a ride to the nearest outpost of the next land (into its square
## and one of its merchants), the weather breaking over that land, and a second lair fought in it.

const WorldSim = preload("res://scripts/world_sim.gd")
const HOME := 3                  # the Monti castle (south-east)
const KNIGHT := "Brancaleone"
const MENU_TIME := 4.0
const BEAT := 0.7                # between two presses, so each one is seen
const LOOK := 2.5                # a pause to look at a place
const LOOT_TIME := 4.0

var main: Node = null            # main.gd
var world: Node = null           # world.gd
var game: Node = null            # game.gd (unused: the arena plays with the fighting bot)
var _phase := "menu"
var _t := 0.0
var _steps: Array = []           # the courtyard's script: [kind, arg], done one after another
var _step_t := 0.0
var _release: Array = []         # actions pressed this frame, released on the next
var _lair := -1
var _fought := false
var _long := OS.get_environment("GIRO") == "2"
var _fights := 0                 # lairs fought so far (the long take fights two)
var _town := -1                  # the long take's outpost (world.sim.towns index)
var _lair2 := -1                 # and the lair fought in the weather
var _target := Vector2.ZERO      # where the map walk goes


func _ready() -> void:
	process_priority = -100      # presses land before the village and the world read the keys


func _process(delta: float) -> void:
	for a: String in _release:
		Input.action_release(a)
	_release.clear()
	_t += delta
	match _phase:
		"menu":
			if _t >= MENU_TIME:
				_go("house" if _long else "start")
				main.menu_new_game("solo", KNIGHT)
		"house":   # the long take: a look at each house in turn, then the Roccabruna chosen
			if main._house_screen != null:
				var beat := 3.0
				for i in HOME + 1:
					if _t >= 1.5 + beat * i and _t - delta < 1.5 + beat * i:
						_event("ui_right")
				var pick := 1.5 + beat * (HOME + 1)
				if _t >= pick and _t - delta < pick:
					_event("ui_accept")
			elif _t > 1.0:
				_go("start")
		"start":
			if world.sim != null and world.sim.players.has(1) and not world.my_row().is_empty():
				_setup()
				_go("arrive")
		"arrive":   # the map's opening (tower, then castle), a beat on the castle, then in
			if not world.view.intro_playing() and world.me.has("shop") and _t >= 1.5:
				world.view.open_shop()
				_steps = _courtyard()
				_go("courtyard")
		"courtyard":
			_run_steps(delta)
		"map":
			if _t >= 1.5 and _t - delta < 1.5:
				world.view.open_pack()
			if _t >= 1.5 + LOOK + 2.0 and world.view.pack_open():
				_tap("inventory")
			if _t >= 1.5 + LOOK + 3.0 and not world.view.pack_open():
				_go("walk")
		"walk", "fight", "loot":
			_follow_state()
		"ride":   # the long take: to the outpost, then into its square
			if world.me.has("shop") and _t > 0.5 and not world.view.village.is_open():
				world.view.open_shop()
				_steps = _square()
				_go("square")
		"square":
			_run_steps(delta)
		"after":
			if _t >= (12.0 if _long else 4.0):
				_go("end")
				main._quit_gracefully()


func _go(phase: String) -> void:
	print("[giro] %s (after %.1f s in %s)" % [phase, _t, _phase])
	_phase = phase
	_t = 0.0


## Home at the Monti castle with gold to spend; its nearest Monti lair holds an orc (level 1).
func _setup() -> void:
	var sim: WorldSim = world.sim
	var p: Dictionary = sim.players[1]
	p["home"] = HOME
	p["color"] = HOME
	p["pos"] = WorldSim.CASTLES[HOME]
	var inv: Dictionary = p["inv"]
	inv["armour"] = "maglia"     # dressed so the orc goes down every time
	inv["shield"] = "scudo_ferro"
	inv["gold"] = 600
	if _long:
		inv["horse"] = true
		_plan_long()
	# The three potions already drunk (they last one fight), so the bot wins the take every time.
	p["buffs"] = {"forza": true, "vigore": true, "cura": true}
	var castle: Vector2 = WorldSim.CASTLES[HOME]
	var near: Array = sim.lairs.filter(func(l: Dictionary) -> bool:
		return l["zone"] == "monti" and not bool(l.get("gone", false)))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return castle.distance_to(a["pos"]) < castle.distance_to(b["pos"]))
	var l: Dictionary = near[0]
	l["level"] = 1
	l["monster"] = WorldSim.MONSTERS["monti"][0]
	l["raided"] = false
	if _long:   # as in any game: a level 1 lair sends a swarm (no count of its own), seen from farther
		l.erase("together")
		l.erase("waves")
	else:
		l["together"] = 1
		l["waves"] = 1
	_lair = int(l["id"])
	world.receive_lairs.rpc(sim.public_lairs())


## The long take's second half: the outpost of another land nearest to the castle, and the lair of
## that land nearest to the outpost (level 1, its land's first monster, sent as a swarm).
func _plan_long() -> void:
	var sim: WorldSim = world.sim
	var castle: Vector2 = WorldSim.CASTLES[HOME]
	var home_zone: String = WorldSim.ZONES[HOME]
	var best := INF
	for i in sim.towns.size():
		var t: Dictionary = sim.towns[i]
		if str(t["zone"]) != home_zone and castle.distance_to(t["pos"]) < best:
			best = castle.distance_to(t["pos"])
			_town = i
	var town: Dictionary = sim.towns[_town]
	var there: Array = sim.lairs.filter(func(l: Dictionary) -> bool:
		return l["zone"] == town["zone"] and not bool(l.get("gone", false)) and int(l["id"]) != _lair)
	there.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (town["pos"] as Vector2).distance_to(a["pos"]) < (town["pos"] as Vector2).distance_to(b["pos"]))
	var l: Dictionary = there[0]
	l["level"] = 1
	l["monster"] = WorldSim.MONSTERS[str(town["zone"])][0]
	l["raided"] = false
	l.erase("together")   # a swarm, as in any game
	l.erase("waves")
	_lair2 = int(l["id"])
	print("[giro] outpost %s (%s), %d away; then lair %d" % [town["name"], town["zone"], int(best), _lair2])


## Into the outpost's square: a few steps, one merchant's shop (a look, then out), out of the gate.
func _square() -> Array:
	var v = world.view.village
	var doors: Dictionary = v._layout["doors"]
	var merchants: Array = (world.sim.towns[_town]["merchants"] as Array).filter(func(m: String) -> bool: return doors.has(m))
	var m: String = merchants[0] if not merchants.is_empty() else str(doors.keys()[0])
	return [
		["wait", 1.5],
		["door", m], ["tap", "interact"], ["wait", LOOK + 1.5],
		["tap", "move_right"], ["wait", BEAT], ["tap", "move_right"], ["wait", BEAT * 2.0],
		["tap", "ui_cancel"], ["wait", 1.0],
		["walk", Vector2(doors[m][0], doors[m][1]) + Vector2(0, 90)],
		["walk", Vector2(v._layout["gate"][0], v._layout["gate"][1]) + Vector2(0, -60)], ["out", null],
	]


# --- The courtyard ---------------------------------------------------------------------------

## Walk to the armourer, look at his goods and buy one, walk to the tavern, play a hand of dice,
## walk out of the gate.
func _courtyard() -> Array:
	return [
		["wait", 1.5],
		["walk", Vector2(450, 470)], ["door", "armaiolo"], ["tap", "interact"],
		["wait", LOOK],
		["tap", "move_right"], ["wait", BEAT], ["tap", "move_right"], ["wait", BEAT],
		["tap", "move_right"], ["wait", BEAT], ["tap", "move_right"], ["wait", BEAT],
		["tap", "move_left"], ["wait", BEAT], ["tap", "move_left"], ["wait", BEAT],
		["tap", "interact"], ["wait", LOOK],          # buys the plate armour (third on the counter)
		["tap", "ui_cancel"], ["wait", 1.0],
		["walk", Vector2(450, 470)], ["walk", Vector2(900, 500)], ["door", "taverna"],
		["tap", "interact"], ["wait", LOOK],
		["select", "dice"], ["wait", BEAT], ["tap", "interact"],   # to the table
		["wait", 1.5], ["tap", "interact"],                         # the stake: rolls
		["until", "choose"], ["wait", 1.2],
		# The cursor starts on "Lancia" with every die kept: free the last two, back to "Lancia", throw.
		["tap", "move_left"], ["wait", BEAT], ["tap", "interact"], ["wait", BEAT],
		["tap", "move_left"], ["wait", BEAT], ["tap", "interact"], ["wait", BEAT],
		["tap", "move_right"], ["wait", BEAT], ["tap", "move_right"], ["wait", BEAT],
		["tap", "interact"],
		["until", "done"], ["wait", LOOK + 1.0],
		["tap", "ui_cancel"], ["wait", BEAT], ["tap", "ui_cancel"], ["wait", 1.0],
		["walk", Vector2(900, 560)], ["walk", Vector2(640, 610)], ["out", null],
	]


func _run_steps(delta: float) -> void:
	var v = world.view.village
	if _steps.is_empty():
		return
	_step_t += delta
	var s: Array = _steps[0]
	var done := false
	match str(s[0]):
		"wait":
			done = _step_t >= float(s[1])
		"tap":
			_tap(str(s[1]))
			done = true
		"walk":   # straight there, at full stick
			var to: Vector2 = s[1]
			var d: Vector2 = to - v._pos
			if d.length() < 30.0 or _step_t > 8.0:   # a door counts from 70 px away (village.gd)
				_move(Vector2.ZERO)
				done = true
			else:
				_move(d.normalized())
		"door":   # towards a shop's door until it can be entered (village.gd: 70 px away)
			var d: Array = v._layout["doors"][s[1]]
			if v._door_here() == str(s[1]) or _step_t > 8.0:
				_move(Vector2.ZERO)
				done = true
			else:
				_move((Vector2(d[0], d[1]) - v._pos).normalized())
		"select":   # → until the cursor is on the slot of this kind
			var want := -1
			for i in v._slots.size():
				if str(v._slots[i]["kind"]) == str(s[1]):
					want = i
			if want < 0 or int(v._sel) == want:
				done = true
			elif _step_t >= BEAT:
				_tap("move_right")
				_step_t = 0.0
		"until":   # the dice reach this phase and have stopped rolling
			done = not v._dice.is_empty() and str(v._dice.get("phase", "")) == str(s[1]) \
				and not v._table_view().busy()
			done = done or _step_t > 15.0
		"out":   # down through the gate: the square closes, the map is back
			_move(Vector2(0, 1))
			if not v.is_open() or _step_t > 6.0:
				_move(Vector2.ZERO)
				if _phase == "square":   # out of the outpost: the weather breaks over its land, to the lair
					_storm()
					_go("walk")
				else:
					_go("map")
				done = true
	if done:
		print("[giro]   %s %s: %.1f s (%s %s)" % [s[0], s[1], _step_t, v.mode, v.merchant])
		_steps.pop_front()
		_step_t = 0.0


func _tap(action: String) -> void:
	Input.action_press(action)
	_release.append(action)


## A press as an input event, for the screens that read events (the house screen), not the actions.
func _event(action: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)


func _move(dir: Vector2) -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	if dir.x < -0.05:
		Input.action_press("move_left", -dir.x)
	elif dir.x > 0.05:
		Input.action_press("move_right", dir.x)
	if dir.y < -0.05:
		Input.action_press("move_up", -dir.y)
	elif dir.y > 0.05:
		Input.action_press("move_down", dir.y)


# --- The map and the fight ---------------------------------------------------------------------

func _follow_state() -> void:
	var state := int(world.me.get("state", WorldSim.PState.FREE))
	match state:
		WorldSim.PState.FIGHT:
			if _phase != "fight":
				_fought = true
				_fights += 1
				_go("fight")
		WorldSim.PState.LOOT:
			if _phase != "loot":
				_go("loot")
		WorldSim.PState.DEAD:
			print("[giro] the knight fell")
			_go("after")
		WorldSim.PState.FREE:
			if _fought and _long and _fights == 1:   # the first lair done: to the outpost
				_fought = false
				_go("ride")
			elif _fought:
				_go("after")
			elif _phase != "walk":
				_go("walk")


## world.gd asks for the map input here: straight to the lair, a beat on its doorstep, then E
## with the fighting bot on.
func map_move() -> Vector2:
	var row: Array = world.my_row()
	if row.is_empty():
		return Vector2.ZERO
	var pos := Vector2(float(row[1]), float(row[2]))
	if _phase == "ride":   # to the outpost's middle
		var town: Vector2 = world.sim.towns[_town]["pos"]
		return Vector2.ZERO if world.me.has("shop") else pos.direction_to(town)
	if _phase != "walk" or _fought:
		return Vector2.ZERO
	var target: Vector2 = world.sim.lairs[_lair2 if _fights >= 1 else _lair]["pos"]
	if pos.distance_to(target) < WorldSim.LAIR_RADIUS * 0.6:
		if _t > 0.6 and _t < 1000.0:
			game.use_bot = true
			world._interact_seq += 1
			_t = 1000.0       # pressed once
		return Vector2.ZERO
	return pos.direction_to(target)


func loot_ok() -> bool:
	return _phase == "loot" and _t >= LOOT_TIME


## The long take: the weather of the outpost's land foretold now (it breaks a few seconds later, on
## the way to the lair), and the potions drunk again so the bot wins the second fight too.
func _storm() -> void:
	var sim: WorldSim = world.sim
	sim.force_weather(str(sim.towns[_town]["zone"]), 4.0)
	sim.players[1]["buffs"] = {"forza": true, "vigore": true, "cura": true}
	_t = 0.0

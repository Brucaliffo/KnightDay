extends Node
## A tour of the game that plays itself (env GIRO=1, with a window and --write-movie: tools/giro.sh),
## to film the same take twice and compare looks: a new solo game at the Monti castle, into its
## courtyard, the armourer (a look at the goods, a buy), the tavern and a hand of dice, out of the
## gate onto the map, a look in the backpack, a walk to the nearest lair, the fight (won by the
## fighting bot), the loot, a few seconds of map, then it quits.
## Like scripts/trailer.gd it drives the game only through what a player does: key presses (the
## actions pressed and released here, before anything else reads them) and the map walk.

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
				_go("start")
				main.menu_new_game("solo", KNIGHT)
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
		"after":
			if _t >= 4.0:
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
	l["together"] = 1
	l["waves"] = 1
	_lair = int(l["id"])
	world.receive_lairs.rpc(sim.public_lairs())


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
				_go("map")
				done = true
	if done:
		print("[giro]   %s %s: %.1f s (%s %s)" % [s[0], s[1], _step_t, v.mode, v.merchant])
		_steps.pop_front()
		_step_t = 0.0


func _tap(action: String) -> void:
	Input.action_press(action)
	_release.append(action)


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
				_go("fight")
		WorldSim.PState.LOOT:
			if _phase != "loot":
				_go("loot")
		WorldSim.PState.DEAD:
			print("[giro] the knight fell")
			_go("after")
		WorldSim.PState.FREE:
			if _fought:
				_go("after")
			elif _phase != "walk":
				_go("walk")


## world.gd asks for the map input here: straight to the lair, a beat on its doorstep, then E
## with the fighting bot on.
func map_move() -> Vector2:
	if _phase != "walk" or _fought:
		return Vector2.ZERO
	var row: Array = world.my_row()
	if row.is_empty():
		return Vector2.ZERO
	var pos := Vector2(float(row[1]), float(row[2]))
	var target: Vector2 = world.sim.lairs[_lair]["pos"]
	if pos.distance_to(target) < WorldSim.LAIR_RADIUS * 0.6:
		if _t > 0.6 and _t < 1000.0:
			game.use_bot = true
			world._interact_seq += 1
			_t = 1000.0       # pressed once
		return Vector2.ZERO
	return pos.direction_to(target)


func loot_ok() -> bool:
	return _phase == "loot" and _t >= LOOT_TIME

extends SceneTree
## How a bot knight fares against lair monsters, arena only, headless:
##   godot --headless --path . -s tests/bot_arena.gd
## Prints wins out of N for each monster and count (gear: sword and wooden shield).

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const BotBrain = preload("res://scripts/bot_brain.gd")
const Monsters = preload("res://scripts/monsters.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Game = preload("res://scripts/game.gd")

const N := 12


func _init() -> void:
	for kind: String in ["mantide", "scheletro", "spinoso", "orco", "annegato", "lupo_mannaro"]:
		for count in [1, 2]:
			var won := 0
			var t := 0.0
			for i in N:
				var r := _fight(kind, count, {"weapon": "spada", "shield": "scudo", "armour": ""})
				won += 1 if r[0] else 0
				t += r[1]
			print("%-14s x%d: won %2d/%d, %.0f s" % [kind, count, won, N, t / N])
	quit()


func _fight(kind: String, count: int, inv: Dictionary) -> Array:
	var sim := ArenaSim.new()
	sim.single_round = true
	var bots := {}
	var k := sim.add_fighter(1, "K")
	k.max_hp = WorldSim.knight_hp(inv)
	k.hp = k.max_hp
	var gs := WorldSim.gear_stats(inv)
	k.power = float(gs["weapon_power"])
	k.slow = float(gs["slow"]); k.cost_mult = float(gs["cost_mult"]); k.guard_mult = float(gs["guard_mult"])
	k.x = Game.SURROUNDED_KNIGHT.x if count >= 2 else Game.LAIR_KNIGHT.x
	k.z = Game.SURROUNDED_KNIGHT.y if count >= 2 else Game.LAIR_KNIGHT.y
	sim.hold_until = Game.COUNTDOWN
	sim.engage_at = Game.COUNTDOWN
	bots[1] = {"brain": BotBrain.new(), "a": 0, "d": 0}
	for n in count:
		var m := sim.add_fighter(-1000 - n, kind)
		m.kind = kind
		var prof := Monsters.info(kind)
		m.max_hp = Monsters.hp_of(Monsters.stat(kind, Monsters.HP)); m.hp = m.max_hp
		m.power = Monsters.power_of(Monsters.stat(kind, Monsters.DMG))
		m.max_stamina = Monsters.stamina_of(Monsters.stat(kind, Monsters.STA)); m.stamina = m.max_stamina
		m.regen = m.max_stamina / 100.0
		m.speed_mult = float(prof.get("speed", 1.0)); m.slow = float(prof.get("slow", 1.0))
		m.body = Monsters.body(kind); m.reach_bonus = float(prof.get("reach", 0.0))
		m.can_execute = Monsters.finishes(kind)
		if count >= 2:
			var side: int = Game.SURROUND_SIDES[n]
			m.x = k.x + side * (FighterSim.BODY_RADIUS + m.body + Game.SURROUND_GAP)
			m.z = Game.SURROUND_Z[n]
		else:
			m.x = k.x + FighterSim.BODY_RADIUS + m.body + Game.START_GAP
			m.z = Game.MONSTER_Z[n]
		m.x = clampf(m.x, ArenaSim.ARENA_MIN, ArenaSim.ARENA_MAX)
		m.facing = 1 if m.x < k.x else -1
		var b := BotBrain.new()
		b.profile = prof
		bots[m.id] = {"brain": b, "a": 0, "d": 0}
	var dt := 1.0 / 60.0
	while not sim.finished and sim.time < 240.0:
		var frame := {}
		for arr: Array in sim.snapshot():
			frame[int(arr[0])] = Game._fields(arr)
		for bid: int in bots:
			var b: Dictionary = bots[bid]
			var cmd: Dictionary = (b["brain"] as BotBrain).think(bid, frame, dt)
			if cmd["attack"]: b["a"] = int(b["a"]) + 1
			if cmd["dodge"]: b["d"] = int(b["d"]) + 1
			var f: FighterSim = sim.fighters.get(bid)
			if f != null:
				var mv: Vector2 = cmd["move"]
				f.apply_input(mv.x, mv.y, cmd["block"], cmd["held"], b["a"], b["d"])
		sim.step(dt)
	return [sim.winner_id == 1, sim.time]

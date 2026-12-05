extends SceneTree
## A player who wins by running away: thrust, two dodges back, wait, again (the pattern that beat
## the slow level 3 monsters, docs/design/attacchi-a-distanza.md). Headless:
##   godot --headless --path . -s tests/schema_fuga.gd [-- facile|medio|difficile]
## SOLO=<monster>: that one only. NODISTANZA=1: monsters without their blow from afar (to compare).
## NOPOZZE=1: the slime without going through its puddles. ARENA=1: on the arena's floor, not a long one.
## LONTANO=1: he only keeps away from it, 500 to 700 off, never striking.
## HOLD=, RECOVER=, WINDUP=: other numbers for the blow from afar. TRACCIA=1: the first seconds of the first fight.
## Prints, per monster: his blows that landed, the monster's that landed on him, how often roots held
## him and how often he dodged them, over ROUNDS fights of TIME seconds.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const BotBrain = preload("res://scripts/bot_brain.gd")
const Monsters = preload("res://scripts/monsters.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Game = preload("res://scripts/game.gd")

const DT := 1.0 / 60.0
const ROUNDS := 8
const TIME := 40.0
var _after_mud := 0.0   # a moment after its clod got him: a blow then got to him
const WAIT := 1.0   # back out of reach, he waits this long before the next thrust


func _init() -> void:
	var level := Difficulty.DEFAULT
	for a: String in OS.get_cmdline_user_args():
		level = a
	var only := OS.get_environment("SOLO")
	var kinds: Array = ["cornuto", "troll", "guardiano", "melmoide", "cavaliere_caduto"]
	for kind: String in kinds:
		if only != "" and kind != only:
			continue
		var r := _fight(kind, level)
		print("%-17s suoi colpi a segno %3d | colpi del mostro su di lui %3d | a distanza: preso %d (raggiunto %d), schivate %d | riemerso dalle pozze %d" % [
			kind, r["hit"], r["taken"], r["rooted"], r["reached"], r["dodged"], r["pools"]])
	quit()


func _fight(kind: String, level: String) -> Dictionary:
	var res := {"hit": 0, "taken": 0, "rooted": 0, "dodged": 0, "reached": 0, "pools": 0}
	var no_ranged := OS.get_environment("NODISTANZA") != ""
	for round_i in ROUNDS:
		var sim := ArenaSim.new()
		sim.single_round = true
		# A long floor: he always has room to back off (in the arena he circles round in depth too).
		sim.bounds = Rect2(-20000.0, ArenaSim.Z_MIN, 40000.0, ArenaSim.Z_MAX - ArenaSim.Z_MIN)
		if OS.get_environment("ARENA") != "":   # ARENA=1: the arena's own floor, the puddles pile up on it
			sim.bounds = ArenaSim.BOUNDS
		var k := sim.add_fighter(1, "K")
		var gs := WorldSim.gear_stats({"weapon": "spada", "shield": "scudo", "armour": ""})
		k.max_hp = 100000.0; k.hp = k.max_hp; k.power = 0.001
		k.slow = float(gs["slow"]); k.cost_mult = float(gs["cost_mult"]); k.reach_bonus = float(gs["reach_bonus"])
		k.weapon = "spada"
		var m := sim.add_fighter(-1000, kind)
		var prof := Monsters.info(kind)
		m.kind = kind
		m.max_hp = 100000.0; m.hp = m.max_hp; m.power = 0.001
		m.max_stamina = Monsters.stamina_of(Monsters.stat(kind, Monsters.STA)); m.stamina = m.max_stamina
		m.regen = m.max_stamina / 100.0
		m.speed_mult = float(prof.get("speed", 1.0)); m.slow = float(prof.get("slow", 1.0))
		m.body = Monsters.body(kind); m.reach_bonus = float(prof.get("reach", 0.0))
		m.ranged = {} if no_ranged else (prof.get("ranged", {}) as Dictionary).duplicate()
		m.ranged_alt = {} if no_ranged or OS.get_environment("NOPOZZE") != "" else prof.get("ranged_alt", {})
		for key in ["hold", "recover", "windup"]:   # HOLD=3 RECOVER=0.6 ...: to try other numbers
			if OS.get_environment(key.to_upper()) != "" and not m.ranged.is_empty():
				m.ranged[key] = float(OS.get_environment(key.to_upper()))
		m.parry_ok = false
		k.x = Game.LAIR_KNIGHT.x; k.z = Game.LAIR_KNIGHT.y
		m.x = k.x + FighterSim.BODY_RADIUS + m.body + Game.START_GAP; m.z = k.z
		m.facing = -1
		var brain := BotBrain.new()
		brain.profile = prof
		brain.level = Difficulty.of(level)
		brain._rng.seed = round_i + 1
		var ma := 0
		var md := 0
		var ms := 0
		var a_seq := 0
		var d_seq := 0
		var phase := "in"     # in: closing to thrust range; out: dodging back; wait
		var dodges := 0
		var wait_t := 0.0
		var t := 0.0
		while t < TIME:
			var frame := {}
			for arr: Array in sim.snapshot():
				frame[int(arr[0])] = Game._fields(arr)
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			if cmd["attack"]: ma += 1
			if cmd["dodge"]: md += 1
			if cmd.get("special", false): ms += 1
			var mv: Vector2 = cmd["move"]
			if cmd.get("pool", false):
				m.pool_press = true
			m.apply_input(mv.x, mv.y, cmd["block"], cmd["held"], ma, md, 0, ms)
			m.parry_ok = bool(cmd.get("parry", false))

			var dx := m.x - k.x
			var dz := m.z - k.z
			var go := Vector2(0.0, clampf(dz / 30.0, -1.0, 1.0))
			if OS.get_environment("LONTANO") != "":   # LONTANO=1: he keeps away (500-700), never strikes
				phase = "far"
			match phase:
				"far":
					var gap := absf(dx)
					if gap < 500.0:
						go.x = -signf(dx)
					elif gap > 700.0:
						go.x = signf(dx)
				"in":
					var thrust := k.reach_on("affondo", m)
					if absf(dx) > thrust - 20.0:
						go.x = signf(dx)
					elif k.state == FighterSim.State.IDLE and absf(dz) < 30.0:
						go.x = signf(dx)   # forward + attack: the thrust
						a_seq += 1
						phase = "out"
						dodges = 0
				"out":
					go = Vector2(-signf(dx), 0.0)
					if k.state == FighterSim.State.IDLE and dodges < 2 and k.attack == "":
						d_seq += 1
						dodges += 1
					elif dodges >= 2 and k.state == FighterSim.State.IDLE:
						phase = "wait"
						wait_t = 0.0
				"wait":
					wait_t += DT
					if wait_t >= WAIT:
						phase = "in"
			k.apply_input(go.x, go.y, false, false, a_seq, d_seq)
			if OS.get_environment("TRACCIA") != "" and round_i == 0 and int(t * 60) % 6 == 0 and t < 12.0:
				print("%5.2f %-5s k %-8s m %-8s %-8s gap %4d plan %s far %.1f cd %.1f" % [t, phase, FighterSim.State.keys()[k.state], FighterSim.State.keys()[m.state], m.attack, int(absf(dx) - k.reach_on("affondo", m)), brain._plan, brain._far_t, brain._ranged_cd])
			var was_rooted := k.state == FighterSim.State.ROOTED or k.state == FighterSim.State.HAUNTED
			var step_events := sim.step(DT)
			if was_rooted and k.state != FighterSim.State.ROOTED and k.state != FighterSim.State.HAUNTED and m.attack != "" and not m.is_ranged():
				res["reached"] += 1   # let go by its blow: it got to him in time
			_after_mud -= DT
			for e: Dictionary in step_events:
				var by_k := int(e.get("attacker", 0)) == 1
				match str(e["type"]):
					"pool_rise":
						res["pools"] += 1
					"hit", "kill", "downed":
						if by_k:
							res["hit"] += 1
						else:
							res["taken"] += 1
							if _after_mud > 0.0:
								res["reached"] += 1   # its blow while he was down in its mud
								_after_mud = 0.0
					"rooted", "haunted", "mudded", "slipped":
						res["rooted"] += 1
						if e["type"] == "mudded" or e["type"] == "slipped":
							_after_mud = FighterSim.SLIP_TIME + 0.5
					"dodge":
						if not by_k and m.is_ranged():
							res["dodged"] += 1
			t += DT
	return res

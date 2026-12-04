extends SceneTree
## A player who always plays the same pattern against every monster, headless, to see where
## the same moves give different results:
##   godot --headless --path . -s tests/schema_giocatore.gd [-- facile|medio|difficile]
## The pattern: he waits just out of reach; when the monster starts a blow he reacts after
## REACTION seconds (a guard with the shield, a dodge back with the two-handed sword); once its
## blow is over he steps in and answers with a two-cut chain.
## SOLO=<monster> in the environment: that monster only.
## "vario" after the level: he opens with a cut and a thrust by turns (a monster reads a habit).
## Prints, per monster and weapon: what his blows met (hit, block, parry, dodge, whiff), what the
## monster's blows did to him, and how many of his presses were swallowed (and in which state).

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const BotBrain = preload("res://scripts/bot_brain.gd")
const Monsters = preload("res://scripts/monsters.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Game = preload("res://scripts/game.gd")

const DT := 1.0 / 60.0
var varied := false   # "vario": he opens with a cut and a thrust by turns, instead of always the cut
const REACTION := 0.2
const ROUNDS := 8
const TIME := 30.0
const STATE_NAMES := ["IDLE", "WINDUP", "ACTIVE", "RECOVER", "BLOCK", "DODGE", "STAGGER", "HIT", "DEAD",
	"CHARGE", "DOWNED", "EXECUTING", "EXECUTED", "DRINK"]


func _init() -> void:
	var level := Difficulty.DEFAULT
	for a: String in OS.get_cmdline_user_args():
		if a == "vario":
			varied = true
		else:
			level = a
	var only := OS.get_environment("SOLO")
	var kinds: Array = Monsters.TYPES.keys().filter(func(k: String) -> bool:
		if only != "" and k != only: return false
		return Monsters.has_art(k) and not bool(Monsters.info(k).get("fixed", false)))
	var tot := {}
	for kind: String in kinds:
		for w: String in ["spada", "spadone"]:
			var r := _fight(kind, w, level)
			for lk: String in r["lost"]:
				var key := w + " " + lk.split(" (")[0]
				tot[key] = int(tot.get(key, 0)) + int(r["lost"][lk])
			for k: String in r:
				if r[k] is int:
					tot[w + " " + k] = int(tot.get(w + " " + k, 0)) + int(r[k])
					tot[k] = int(tot.get(k, 0)) + int(r[k])
			print("%-17s %-8s suoi colpi: a segno %d, parati %d, parate perfette %d, schivati %d, a vuoto %d | subiti %d (dopo una parata perfetta del mostro %d) | tasti persi: %s" % [
				kind, w, r["hit"], r["block"], r["parry"], r["dodge"], r["aria"], r["taken"], r["punished"], r["lost"]])
	var keys := tot.keys()
	keys.sort()
	for key: String in keys:
		print("  %-45s %d" % [key, tot[key]])
	quit()


func _knight(sim: ArenaSim, weapon: String) -> FighterSim:
	var k := sim.add_fighter(1, "K")
	var inv := {"weapon": weapon, "shield": "" if weapon == "spadone" else "scudo", "armour": ""}
	var gs := WorldSim.gear_stats(inv)
	k.max_hp = 100000.0
	k.hp = k.max_hp
	k.power = 0.001
	k.slow = float(gs["slow"]); k.cost_mult = float(gs["cost_mult"]); k.reach_bonus = float(gs["reach_bonus"])
	k.guard_mult = float(gs.get("guard_mult", 1.0))
	k.weapon = weapon
	return k


func _monster(sim: ArenaSim, kind: String) -> FighterSim:
	var m := sim.add_fighter(-1000, kind)
	m.kind = kind
	var prof := Monsters.info(kind)
	m.max_hp = 100000.0; m.hp = m.max_hp
	m.power = 0.001
	m.max_stamina = Monsters.stamina_of(Monsters.stat(kind, Monsters.STA)); m.stamina = m.max_stamina
	m.regen = m.max_stamina / 100.0
	m.speed_mult = float(prof.get("speed", 1.0)); m.slow = float(prof.get("slow", 1.0))
	m.body = Monsters.body(kind); m.reach_bonus = float(prof.get("reach", 0.0))
	m.parry_ok = false
	return m


func _fight(kind: String, weapon: String, level: String) -> Dictionary:
	var res := {"hit": 0, "block": 0, "parry": 0, "dodge": 0, "aria": 0, "taken": 0, "punished": 0, "lost_n": 0}
	var lost := {}
	for round_i in ROUNDS:
		var sim := ArenaSim.new()
		sim.single_round = true
		var k := _knight(sim, weapon)
		var m := _monster(sim, kind)
		k.x = Game.LAIR_KNIGHT.x; k.z = Game.LAIR_KNIGHT.y
		m.x = k.x + FighterSim.BODY_RADIUS + m.body + Game.START_GAP; m.z = k.z
		m.facing = -1
		var brain := BotBrain.new()
		brain.profile = Monsters.info(kind)
		brain.level = Difficulty.of(level)
		var ma := 0
		var md := 0
		var a_seq := 0
		var d_seq := 0
		var react_at := -1.0     # when he answers the monster's blow
		var answer_at := -1.0    # when he steps in to strike back
		var cuts := 0
		var parried_at := -10.0
		var pending: Array = []  # presses still to be taken: [kind, time, state at press]
		var prev_k := k.state
		var prev_m := m.state
		var swing_met := false
		var swing_at: Array = [0.0, 0.0, "", "", "", 0.0]
		var swing_from := 0.0
		var opened := 0
		var t := 0.0
		while t < TIME:
			var frame := {}
			for arr: Array in sim.snapshot():
				frame[int(arr[0])] = Game._fields(arr)
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			if cmd["attack"]: ma += 1
			if cmd["dodge"]: md += 1
			var mv: Vector2 = cmd["move"]
			m.apply_input(mv.x, mv.y, cmd["block"], cmd["held"], ma, md)
			m.parry_ok = bool(cmd.get("parry", false))

			# The player.
			var dx := m.x - k.x
			var dz := m.z - k.z
			var gap := absf(dx) - FighterSim.BODY_RADIUS - m.body
			var go := Vector2.ZERO
			var block := false
			if (m.state == FighterSim.State.WINDUP or m.state == FighterSim.State.CHARGE) and prev_m != m.state and react_at < 0.0:
				react_at = t + REACTION
			if react_at >= 0.0 and t >= react_at:
				if weapon == "spadone":
					d_seq += 1
					pending.append(["dodge", t, k.state, k.stamina])
					go = Vector2(-signf(dx), 0.0)
				react_at = -2.0   # done: now wait for its blow to end
			if react_at == -2.0:
				block = weapon != "spadone"
				if m.state != FighterSim.State.WINDUP and m.state != FighterSim.State.CHARGE and m.state != FighterSim.State.ACTIVE:
					react_at = -1.0
					answer_at = t
					cuts = 0
			if answer_at >= 0.0 and react_at == -1.0:
				var reach_ok := absf(dx) <= k.reach_on("fendente", m) - 15.0 and absf(dz) < 30.0
				go.x = signf(dx) if not reach_ok else 0.0
				if reach_ok and cuts < 2 and (k.state == FighterSim.State.IDLE or (k.state == FighterSim.State.RECOVER and cuts == 1)):
					a_seq += 1
					cuts += 1
					if varied and k.state == FighterSim.State.IDLE:
						opened += 1
						if opened % 2 == 0:
							go.x = signf(dx)   # forward + attack: the thrust
					pending.append(["attack", t, k.state, k.stamina])
				if cuts >= 2 and k.state == FighterSim.State.IDLE or t - answer_at > 2.0:
					answer_at = -1.0
			elif react_at == -1.0:
				# Waiting just out of reach.
				var want := k.reach_on("fendente", m) + 30.0
				go.x = signf(dx) if absf(dx) > want + 20.0 else (-signf(dx) if absf(dx) < want - 20.0 else 0.0)
			go.y = clampf(dz / 30.0, -1.0, 1.0)
			k.apply_input(go.x, go.y, block, false, a_seq, d_seq)

			prev_m = m.state
			var ks_before := k.state
			var step_events := sim.step(DT)
			if ks_before != FighterSim.State.WINDUP and k.state == FighterSim.State.WINDUP:
				swing_met = false
			for e: Dictionary in step_events:
				var by_k := int(e.get("attacker", 0)) == 1
				match str(e["type"]):
					"hit", "kill", "downed":
						if by_k:
							res["hit"] += 1; swing_met = true
						else:
							res["taken"] += 1
							if t - parried_at < 1.2:
								res["punished"] += 1
					"block", "guard_break":
						if by_k:
							res["block"] += 1; swing_met = true
					"parry":
						if by_k:
							res["parry"] += 1; swing_met = true; parried_at = t
					"dodge":
						if by_k:
							res["dodge"] += 1; swing_met = true
			# A press is taken when the state changes to what it asks for; it is lost once its buffer runs out.
			for p: Array in pending.duplicate():
				var took: bool = (p[0] == "dodge" and k.state == FighterSim.State.DODGE and ks_before != FighterSim.State.DODGE) \
					or (p[0] == "attack" and k.state == FighterSim.State.WINDUP and (ks_before != FighterSim.State.WINDUP or k.state_t < DT * 1.5))
				if took:
					pending.erase(p)
				elif t - float(p[1]) > FighterSim.INPUT_BUFFER + DT:
					pending.erase(p)
					var why := "%s in %s%s" % [p[0], STATE_NAMES[int(p[2])], " senza fiato" if float(p[3]) < (FighterSim.DODGE_COST if p[0] == "dodge" else 24.0 * k.cost_mult) else ""]
					lost[why] = int(lost.get(why, 0)) + 1
					res["lost_n"] += 1
			if ks_before == FighterSim.State.WINDUP and k.state == FighterSim.State.ACTIVE:
				swing_at = [absf(m.x - k.x) - k.reach_on(k.attack, m), absf(m.z - k.z), STATE_NAMES[m.state], brain._plan, k.attack, absf(m.x - k.x) - swing_from]
			if ks_before != FighterSim.State.WINDUP and k.state == FighterSim.State.WINDUP:
				swing_from = absf(m.x - k.x)
			if prev_k == FighterSim.State.ACTIVE and k.state != FighterSim.State.ACTIVE and not swing_met:
				res["aria"] += 1
				var why := "fuori portata" if float(swing_at[0]) > 0.0 else ("fuori corsia" if float(swing_at[1]) > FighterSim.HIT_DEPTH else "?")
				why += " (mostro %s/%s, %s)" % [swing_at[2], swing_at[3], "si è allontanato" if float(swing_at[5]) > 5.0 else "fermo"]
				lost["VUOTO " + why] = int(lost.get("VUOTO " + why, 0)) + 1
			prev_k = k.state
			t += DT
	res["lost"] = lost
	return res

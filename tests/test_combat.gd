extends SceneTree
## Headless rules test. Run:  godot --headless --path . -s tests/test_combat.gd
## Exits non-zero on the first failure.

const BotBrain = preload("res://scripts/bot_brain.gd")
const Monsters = preload("res://scripts/monsters.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Game = preload("res://scripts/game.gd")
const DT := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_hit()
	_test_out_of_range()
	_test_depth_miss()
	_test_body_depth()
	_test_monster_from_the_side()
	_test_block()
	_test_parry()
	_test_out_of_breath()
	_test_dodge()
	_test_dodge_never_lost()
	_test_monster_reads_habits()
	_test_round_end_and_reset()
	_test_input_is_clamped()
	_test_thrust_reach()
	_test_combo_chain()
	_test_heavy_charge()
	_test_heavy_cannot_be_parried()
	_test_shield_bash_breaks_guard()
	_test_execution()
	_test_film_holds_the_end()
	_test_finish_from_afar()
	_test_slow_finisher()
	_test_first_level_no_finisher()
	_test_downed_ignores_hits()
	_test_monster_body()
	_test_cut_lands_on_every_monster()
	_test_knight_space()
	_test_monster_blocked()
	_test_guard_rules()
	_test_two_monsters()
	_test_healing_potion()
	_test_vigour()
	_test_weapons_and_shields()
	_test_opening()
	_test_guard_turns()
	_test_player_turns()
	_test_back_hit()
	_test_block_cancels_windup()
	_test_monster_tactics()
	_test_difficulty()
	_test_dragon()
	_test_roots()
	_test_mud()
	_test_pool()
	_test_haunt()
	_test_gaze()
	_test_step()
	_test_zap()
	if _failures == 0:
		print("ALL TESTS PASSED")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)


func _dmg(kind: String) -> float:
	return float(FighterSim.ATTACKS[kind]["damage"])


func _duel(distance: float) -> ArenaSim:
	var sim := ArenaSim.new()
	var a := sim.add_fighter(1, "A")
	var b := sim.add_fighter(2, "B")
	a.x = 600.0
	b.x = 600.0 + distance
	a.z = 80.0
	b.z = 80.0
	sim.step(DT)  # settle facing
	return sim


func _run(sim: ArenaSim, seconds: float) -> Array:
	var events: Array = []
	for i in int(seconds / DT):
		events.append_array(sim.step(DT))
	return events


func _types(events: Array) -> Array:
	return events.map(func(e: Dictionary) -> String: return e["type"])


## move_x, move_z, block, attack_held, attack_seq, dodge_seq
func _in(f: FighterSim, mx: float, block: bool, held: bool, atk: int, dodge: int, mz := 0.0) -> void:
	f.apply_input(mx, mz, block, held, atk, dodge)


## A knight's cut lands on every monster, with every weapon, when the bodies are a short step apart
## (the blade on screen is well inside it), and not from twice that far.
func _test_cut_lands_on_every_monster() -> void:
	print("a cut lands on every monster")
	for kind: String in Monsters.TYPES.keys():
		if not Monsters.has_art(kind):
			continue
		for weapon: String in ["spada", "ascia", "mazza", "spadone"]:
			for gap: float in [80.0, 200.0]:
				var sim := ArenaSim.new()
				var k := sim.add_fighter(1, "K")
				var m := sim.add_fighter(-1000, kind)
				m.kind = kind
				m.body = Monsters.body(kind)
				k.reach_bonus = float(WorldSim.WEAPONS[weapon]["reach"])
				k.x = 400.0
				m.x = k.x + FighterSim.BODY_RADIUS + m.body + gap
				k.z = 90.0
				m.z = 90.0
				sim.step(DT)
				_in(k, 0, false, false, 1, 0)
				var ev := _run(sim, 0.7)
				var hit := ev.any(func(e: Dictionary) -> bool: return e["type"] == "hit" and int(e["attacker"]) == 1)
				_check(hit == (gap < 100.0), "%s with %s, %d apart: %s" % [kind, weapon, int(gap), "lands" if gap < 100.0 else "too far"])


func _test_hit() -> void:
	print("hit")
	var sim := _duel(80.0)
	var b: FighterSim = sim.fighters[2]
	_in(sim.fighters[1], 0.0, false, false, 1, 0)
	var ev := _run(sim, 1.0)
	_check(b.hp == FighterSim.MAX_HP - _dmg("fendente"), "defender loses one fendente of damage")
	_check(_types(ev).count("hit") == 1, "exactly one hit event per swing")


func _test_out_of_range() -> void:
	print("out of range")
	var sim := _duel(220.0)
	_in(sim.fighters[1], 0.0, false, false, 1, 0)
	_run(sim, 1.0)
	_check(sim.fighters[2].hp == FighterSim.MAX_HP, "no damage beyond reach")


func _test_depth_miss() -> void:
	print("depth")
	var sim := _duel(80.0)
	var b: FighterSim = sim.fighters[2]
	b.z = 80.0 + FighterSim.depth_band() * 2.0 + 10.0  # same x distance, another depth lane (past the aim too)
	_in(sim.fighters[1], 0.0, false, false, 1, 0)
	_run(sim, 1.0)
	_check(b.hp == FighterSim.MAX_HP, "no hit when not aligned in depth")
	var sim2 := _duel(300.0)
	var a2: FighterSim = sim2.fighters[1]
	var start_z := a2.z
	_in(a2, 0.0, false, false, 0, 0, 1.0)
	_run(sim2, 0.4)
	_check(a2.z > start_z, "knight walks toward the front")
	_check(a2.z - start_z <= FighterSim.WALK_SPEED * FighterSim.DEPTH_FACTOR * 0.4 + 1.0, "depth speed is reduced")


## The same depth band for every blow: a few pixels is not a dodge, a lane away is.
func _test_body_depth() -> void:
	print("body depth")
	var band := FighterSim.depth_band()
	# A knight drawing a blow follows the other's line in depth (ArenaSim._aim_knights): a little off
	# it still lands, another lane does not.
	for case: Array in [[32.0, true], [band + 15.0, true], [band * 2.0 + 10.0, false]]:
		var sim := _duel(100.0)
		var b: FighterSim = sim.fighters[2]
		b.z = 80.0 + float(case[0])
		_in(sim.fighters[1], 0.0, false, false, 1, 0)
		_run(sim, 1.0)
		_check((b.hp < FighterSim.MAX_HP) == case[1], "%d off in depth: %s" % [case[0], "hit" if case[1] else "out of the blow"])
	for monster_hits: bool in [true, false]:
		var sim := _duel(0.0)
		var a: FighterSim = sim.fighters[1]
		var b: FighterSim = sim.fighters[2]
		var big := a if monster_hits else b
		big.kind = "annegato"
		big.body = 150.0
		b.x = a.x   # _duel's first step pushed them apart
		a.z = 40.0
		b.z = 40.0 + (a.body + b.body) / 2.0   # right below, body against body
		_in(a, 0.0, false, false, 1, 0)
		_run(sim, 1.0)
		# One depth band for everyone: right below a big body is out of reach both ways.
		_check(b.hp == FighterSim.MAX_HP, "%d apart in depth is out of reach (%s)" % [int(b.z - a.z), "monster swings" if monster_hits else "knight swings"])


## Straight above or below a monster is no safe spot, and no place to kneel unfinished.
func _test_monster_from_the_side() -> void:
	print("monster from the side")
	for x: float in [ArenaSim.ARENA_MIN, 640.0, ArenaSim.ARENA_MAX]:
		for kneeling: bool in [false, true]:
			var sim := _duel(0.0)
			var m: FighterSim = sim.fighters[1]
			var k: FighterSim = sim.fighters[2]
			m.kind = "annegato"
			m.body = Monsters.body(m.kind)
			m.x = x
			k.x = x
			m.z = 30.0
			k.z = 30.0 + (m.body + k.body) / 2.0
			if kneeling:
				k.hp = 0.0
				k.enter(FighterSim.State.DOWNED)
			var brain := BotBrain.new()
			brain.profile = Monsters.info(m.kind)
			brain._rng.seed = 7
			var presses := 0
			var types: Array = []
			for i in int(3.5 / DT):
				var frame := {}
				for f: FighterSim in [m, k]:
					frame[f.id] = {"x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind, "attack": f.attack}
				var cmd: Dictionary = brain.think(1, frame, DT)
				presses += int(cmd["attack"])
				m.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], presses, 0)
				types.append_array(_types(sim.step(DT)))
			var want := "execution_start" if kneeling else "hit"
			_check(types.has(want), "from the side at x %d: %s" % [x, want])


func _test_block() -> void:
	print("block")
	var sim := _duel(80.0)
	var b: FighterSim = sim.fighters[2]
	_in(b, 0.0, true, false, 0, 0)
	_run(sim, 0.5)  # hold block well past the parry window
	_in(sim.fighters[1], 0.0, false, false, 1, 0)
	var ev := _run(sim, 1.0)
	_check(b.hp == FighterSim.MAX_HP, "blocked hit does no damage")
	_check(_types(ev).has("block"), "block event emitted")
	_check(b.stamina < FighterSim.MAX_STAMINA, "block costs stamina")


func _test_parry() -> void:
	print("parry")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 0.30)  # a is mid-windup
	_in(b, 0.0, true, false, 0, 0)  # block raised just before the swing lands
	var ev := _run(sim, 0.2)
	_check(_types(ev).has("parry"), "late block becomes a parry")
	_check(a.state == FighterSim.State.STAGGER, "attacker is staggered")
	_check(b.hp == FighterSim.MAX_HP, "parried hit does no damage")
	# A bot whose difficulty gives no parries: the same late guard is only a block.
	var sim2 := _duel(80.0)
	var a2: FighterSim = sim2.fighters[1]
	var b2: FighterSim = sim2.fighters[2]
	b2.parry_ok = false
	_in(a2, 0.0, false, false, 1, 0)
	_run(sim2, 0.30)
	_in(b2, 0.0, true, false, 0, 0)
	var ev2 := _types(_run(sim2, 0.2))
	_check(not ev2.has("parry") and ev2.has("block") and a2.state != FighterSim.State.STAGGER, "no parry without parry_ok: a block")


## A blow that does not start for lack of stamina says so, once per press.
func _test_out_of_breath() -> void:
	print("out of breath")
	var sim := _duel(300.0)
	var a: FighterSim = sim.fighters[1]
	a.stamina = 5.0
	a.regen = 0.0
	_in(a, 0.0, false, false, 1, 0)
	var ev := _types(_run(sim, 0.3))
	_check(ev.count("tired") == 1 and a.state == FighterSim.State.IDLE, "one 'tired' for one press, no swing")
	_in(a, 0.0, false, false, 2, 0)
	ev = _types(_run(sim, 0.3))
	_check(ev.count("tired") == 1, "a new press tells it again")


func _test_dodge() -> void:
	print("dodge")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 0.30)
	_in(b, -1.0, false, false, 0, 1)  # roll through the attacker
	_run(sim, 1.0)
	_check(b.hp == FighterSim.MAX_HP, "dodge i-frames avoid the hit")


## A knight's dodge is never swallowed: it calls off his own blow being drawn (as his guard does),
## a press made while he reels waits until he can move, and one refused for breath says so.
func _test_dodge_never_lost() -> void:
	print("dodge never lost")
	var sim := _duel(300.0)
	var a: FighterSim = sim.fighters[1]
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 0.1)
	_check(a.state == FighterSim.State.WINDUP, "drawing a blow")
	_in(a, 0.0, false, false, 1, 1)
	_run(sim, 2.0 * DT)
	_check(a.state == FighterSim.State.DODGE, "a dodge calls the blow off")
	# Hit: the press made at once is kept until he is free (HIT_TIME is longer than INPUT_BUFFER).
	var sim2 := _duel(80.0)
	var k: FighterSim = sim2.fighters[1]
	var m: FighterSim = sim2.fighters[2]
	_in(m, 0.0, false, false, 1, 0)
	var hit_at := -1
	for i in int(1.0 / DT):
		sim2.step(DT)
		if k.state == FighterSim.State.HIT:
			hit_at = i
			break
	_check(hit_at >= 0, "the knight is hit")
	_in(k, 0.0, false, false, 0, 1)
	var dodged := false
	for i in int(0.6 / DT):
		sim2.step(DT)
		dodged = dodged or k.state == FighterSim.State.DODGE
	_check(dodged, "a dodge pressed while hit starts when he is free")
	# Out of breath: told once.
	var sim3 := _duel(300.0)
	var t: FighterSim = sim3.fighters[1]
	t.stamina = 5.0
	t.regen = 0.0
	_in(t, 0.0, false, false, 0, 1)
	var ev := _types(_run(sim3, 0.4))
	_check(ev.count("tired") == 1 and t.state == FighterSim.State.IDLE, "a dodge refused for breath says so, once")
	_in(t, 0.0, true, false, 0, 1)
	ev = _types(_run(sim3, 0.2))
	_check(ev.count("tired") == 1 and t.state == FighterSim.State.IDLE, "so does a guard")


## A monster parries only a habit: the same opening again and again ("learn" times, by difficulty).
## Openings that change are met by chance, never with a perfect parry.
func _test_monster_reads_habits() -> void:
	print("monsters read a habit, never parry by chance")
	for varied: bool in [false, true]:
		var brain := BotBrain.new()
		brain.profile = Monsters.info("orco")   # it blocks
		brain.level = Difficulty.of("medio")
		brain.level = brain.level.duplicate()
		brain.level["none"] = 0.0
		var parries: Array = []
		for n in 6:
			var atk := "affondo" if varied and n % 2 == 1 else "fendente"
			var windup := float(FighterSim.ATTACKS[atk]["windup"])
			var parried := false
			for st: float in [-1.0, 0.0, windup * 0.5, windup - 0.05]:
				var frame := {
					-1000: {"id": -1000, "x": 700.0, "z": 80.0, "state": FighterSim.State.IDLE, "state_t": 1.0,
						"kind": "orco", "attack": "", "hp": 100.0, "max_hp": 100.0, "stamina": 100.0},
					1: {"id": 1, "x": 700.0 - Monsters.body("orco") - 60.0, "z": 80.0, "kind": "", "hp": 100.0,
						"state": FighterSim.State.IDLE if st < 0.0 else FighterSim.State.WINDUP,
						"state_t": maxf(st, 0.0), "attack": "" if st < 0.0 else atk, "slow": 1.0}}
				var cmd: Dictionary = brain.think(-1000, frame, DT)
				parried = parried or (cmd["block"] and cmd["parry"])
			parries.append(parried)
		if varied:
			_check(not parries.has(true), "openings that change: no perfect parry %s" % [parries])
		else:
			_check(parries == [false, false, true, true, true, true], "the third same opening is parried %s" % [parries])


func _test_round_end_and_reset() -> void:
	print("round (bleed out)")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	b.hp = _dmg("fendente")
	_in(a, 0.0, false, false, 1, 0)
	var ev := _run(sim, 1.0)
	_check(_types(ev).has("downed"), "lethal blow drops the knight to his knees")
	_check(b.state == FighterSim.State.DOWNED, "victim is kneeling")
	_check(not _types(ev).has("round_end"), "round is not over while he kneels")
	ev = _run(sim, FighterSim.DOWN_TIME)
	_check(_types(ev).has("bled_out"), "nobody executes him: he collapses")
	_check(_types(ev).has("round_end"), "round ends")
	_check(a.wins == 1, "winner scores")
	ev = _run(sim, ArenaSim.ROUND_RESET_DELAY + 0.1)
	_check(_types(ev).has("round_start"), "next round starts")
	_check(b.is_alive() and b.hp == FighterSim.MAX_HP, "loser is restored")


## A monster with a finisher from afar (the Testimone's "exec_b"): it lifts a knight kneeling at
## striking distance from farther off, and plays the near version when he is right against it.
func _test_finish_from_afar() -> void:
	print("finisher from afar")
	for gap: float in [150.0, 60.0]:
		var sim := _duel(80.0)
		var a: FighterSim = sim.fighters[1]
		var b: FighterSim = sim.fighters[2]
		a.kind = "testimone"
		a.finish = 1
		a.exec_hit = 3.21
		a.exec_time = 5.9
		a.exec_far = 200.0
		a.exec_back_time = 0.9
		a.exec_near = [3.0, 5.0]
		a.exec_hits = [4.17, 3.21, 3.0]
		a.exec_hits_1mano = [3.42, 3.08, 3.4]
		b.weapon = "ascia" if gap > 100.0 else ""   # one-handed set from afar, two-handed sword near
		b.hp = _dmg("fendente")
		_in(a, 0.0, false, false, 1, 0)
		_run(sim, 1.2)
		_check(b.state == FighterSim.State.DOWNED, "victim kneels")
		a.x = b.x - gap
		var b_before := b.x
		_in(a, 0.0, false, false, 2, 0)
		_types(_run(sim, 0.05))
		var near := float(FighterSim.ATTACKS["pesante"]["reach"]) + a.extra() + b.extra()
		if gap > near * ArenaSim.NEAR_FINISH:
			_check(a.finish == 1 and b.x - a.x < gap + 30.0, "from afar: it starts where it stood")
			_check(a.exec_hit == 3.08, "a knight with an axe: the one-handed film's hit")
			_check(is_equal_approx(b.x, b_before), "the knight stays on his knees where he is")
			_run(sim, 0.9)
			_check(is_equal_approx(b.x - a.x, near + 200.0), "it has backed away to the film's distance")
			_check(b.state == FighterSim.State.EXECUTED and a.state == FighterSim.State.EXECUTING, "the finisher goes on")
			_run(sim, 3.08)
			_check(not b.is_alive(), "and kills after its film's hit")
		else:
			_check(a.finish == 2 and is_equal_approx(b.x - a.x, near) and a.exec_hit == 3.0, "right against it: the near finisher")


func _test_execution() -> void:
	print("execution")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	b.hp = _dmg("fendente")
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 1.2)
	_check(b.state == FighterSim.State.DOWNED, "victim kneels")
	a.x = b.x - 160.0   # a little away: still within execution range
	a.hp = 50.0
	var hp_before := a.hp
	_in(a, 0.0, false, false, 2, 0)
	var ev := _run(sim, 0.1)
	_check(_types(ev).has("execution_start"), "attack near a kneeling enemy starts an execution")
	_check(a.state == FighterSim.State.EXECUTING and b.state == FighterSim.State.EXECUTED, "both are locked")
	# Knight against knight: the executor's film (the two-handed sword against the two-handed sword).
	var film: Array = FighterSim.KNIGHT_FILMS["spadone"]
	_check(a.exec_back > 0.0 and b.x - a.x < 200.0, "he does not jump: he steps to the film's distance")
	_check(a.facing == 1 and b.facing == -1, "they face each other")
	_run(sim, a.exec_back - 0.05)
	_check(is_equal_approx(b.x - a.x, film[0]), "at the film's distance when it starts")
	ev = _run(sim, film[2] - 0.1)
	_check(not _types(ev).has("executed"), "not before the film's blow")
	ev = _run(sim, 0.2)
	_check(_types(ev).has("executed") and b.state == FighterSim.State.DEAD, "the blow lands and kills")
	_check(a.hp > hp_before, "executing heals a little")
	_check(a.state == FighterSim.State.EXECUTING, "the film plays on")
	_run(sim, FighterSim.KNIGHT_FILM_TIME - film[2] + 0.1)
	_check(a.state == FighterSim.State.IDLE, "attacker recovers")


func _test_film_holds_the_end() -> void:
	print("a knight's film holds the end of a map fight")
	var sim := _duel(80.0)
	sim.single_round = true
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	b.enter(FighterSim.State.DOWNED)
	b.hp = 0.0
	b.weapon = "mazza"
	a.weapon = "spada"
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 0.1)
	var film: Array = FighterSim.KNIGHT_FILMS["spada"]
	_run(sim, a.exec_back + film[1] + ArenaSim.ROUND_RESET_DELAY + 0.5)
	_check(b.state == FighterSim.State.DEAD and not sim.finished, "dead, but the film plays on")
	_run(sim, FighterSim.KNIGHT_FILM_TIME - film[1] - ArenaSim.ROUND_RESET_DELAY - 0.5 + ArenaSim.AFTER_FINISHER + 0.2)
	_check(sim.finished, "over a moment after the film")


func _test_slow_finisher() -> void:
	print("slow finisher")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	a.kind = "melmoide"   # a monster's own timing (a knight's comes from his film)
	a.exec_hit = 3.5
	a.exec_time = 4.4
	b.enter(FighterSim.State.DOWNED)
	b.hp = 0.0
	_in(a, 0.0, false, false, 1, 0)
	var ev := _run(sim, 3.2)
	_check(b.state == FighterSim.State.EXECUTED and not _types(ev).has("executed"), "held past the kneeling time, still being eaten")
	ev = _run(sim, 0.5)
	_check(_types(ev).has("executed") and b.state == FighterSim.State.DEAD, "dies at the last bite")
	_check(a.state == FighterSim.State.EXECUTING, "the monster is still busy")
	_run(sim, 0.9)
	_check(a.state == FighterSim.State.IDLE, "then it is free")


func _test_first_level_no_finisher() -> void:
	print("first level: no finisher")
	for kind in ["mantide", "scheletro", "spinoso", "orco"]:
		_check(not Monsters.finishes(kind), "%s does not finish" % kind)
	for kind in ["", "annegato", "melmoide", "troll"]:
		_check(Monsters.finishes(kind), "'%s' finishes" % kind)
	var sim := _duel(80.0)
	var m: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	m.kind = "mantide"
	m.can_execute = Monsters.finishes(m.kind)
	b.enter(FighterSim.State.DOWNED)
	b.hp = 0.0
	var brain := BotBrain.new()
	brain.profile = Monsters.info(m.kind)
	var cmd: Dictionary = brain.think(1, {1: {"x": m.x, "z": m.z, "state": m.state, "kind": m.kind},
		2: {"x": b.x, "z": b.z, "state": b.state, "kind": ""}}, DT)
	_check(not cmd["attack"] and cmd["move"] == Vector2.ZERO, "it leaves the kneeling knight alone")
	_in(m, 0.0, false, false, 1, 0)
	var ev := _run(sim, FighterSim.DOWN_TIME + 0.2)
	_check(not _types(ev).has("execution_start"), "even pressed, no execution")
	_check(_types(ev).has("bled_out") and b.state == FighterSim.State.DEAD, "he falls by himself")


func _test_downed_ignores_hits() -> void:
	print("downed vs hits")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	b.enter(FighterSim.State.DOWNED)
	b.hp = 0.0
	a.facing = 1
	a.apply_input(0.0, 0.0, false, false, 0, 0)
	# A swing (not an execution) cannot touch a kneeling knight.
	a.attack = "fendente"
	a.enter(FighterSim.State.ACTIVE)
	a.attack = "fendente"
	var ev := _run(sim, 0.2)
	_check(not _types(ev).has("hit"), "normal swings pass over a kneeling knight")


func _test_input_is_clamped() -> void:
	print("input")
	var sim := _duel(300.0)
	var a: FighterSim = sim.fighters[1]
	var start := a.x
	_in(a, -50.0, false, false, 0, 0)  # cheating client
	_run(sim, 0.5)
	_check(start - a.x <= FighterSim.WALK_SPEED * 0.5 + 1.0, "move input clamped to walk speed")


func _test_thrust_reach() -> void:
	print("affondo")
	var sim := _duel(140.0)  # too far for a fendente
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 1.0, false, false, 1, 0)  # forward + attack
	_run(sim, 0.05)
	_check(a.attack == "affondo", "forward + attack starts a thrust")
	_in(a, 0.0, false, false, 1, 0)
	var ev := _run(sim, 1.0)
	_check(b.hp == FighterSim.MAX_HP - _dmg("affondo"), "thrust lands at long range")
	_check(ev.any(func(e: Dictionary) -> bool: return e.get("attack", "") == "affondo"), "event names the attack")
	_check(a.state != FighterSim.State.STAGGER, "a thrust that lands does not throw him off balance")
	# A thrust into thin air: he stumbles forward, and cannot raise his guard while he does.
	var far := _duel(700.0)
	var c: FighterSim = far.fighters[1]
	_in(c, 1.0, false, false, 1, 0)
	_run(far, 0.05)
	_in(c, 0.0, false, false, 1, 0)
	var t := 0.0
	while c.state != FighterSim.State.STAGGER and t < 1.0:
		_run(far, 0.02)
		t += 0.02
	_check(c.state == FighterSim.State.STAGGER, "a missed thrust: off balance")
	_in(c, 0.0, true, false, 1, 0)
	_run(far, 0.3)
	_check(c.state == FighterSim.State.STAGGER, "off balance, no guard")
	_run(far, FighterSim.LUNGE_MISS_TIME)
	_check(c.state == FighterSim.State.BLOCK, "then the guard comes up")


func _test_combo_chain() -> void:
	print("combo")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 0.45)          # first cut lands
	_in(a, 0.0, false, false, 2, 0)  # press again during recovery
	_run(sim, 0.2)
	_check(a.attack == "rovescio" and a.combo == 2, "second press chains a rovescio")
	var hp_before := b.hp
	_run(sim, 1.0)
	_check(b.hp < hp_before, "the chained cut also hits")


func _test_heavy_charge() -> void:
	print("charge")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 0.0, false, true, 1, 0)   # press and keep holding
	_run(sim, 0.5)
	_check(a.state == FighterSim.State.CHARGE, "holding attack charges")
	_run(sim, 0.4)
	_in(a, 0.0, false, false, 1, 0)  # release
	_run(sim, 0.6)
	_check(b.hp == FighterSim.MAX_HP - _dmg("pesante"), "released charge deals heavy damage")


func _test_heavy_cannot_be_parried() -> void:
	print("heavy vs parry")
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 0.0, false, true, 1, 0)
	_run(sim, 0.9)
	_in(a, 0.0, false, false, 1, 0)
	_in(b, 0.0, true, false, 0, 0)   # perfect-timed block
	var ev := _run(sim, 0.4)
	_check(not _types(ev).has("parry"), "heavy blow is not parried")
	_check(_types(ev).has("guard_break"), "heavy blow breaks the guard")
	_check(b.state == FighterSim.State.STAGGER, "blocker is staggered")


func _test_shield_bash_breaks_guard() -> void:
	print("spallata")
	var sim := _duel(70.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(b, 0.0, true, false, 0, 0)
	_run(sim, 0.5)
	_in(a, 0.0, true, false, 1, 0)   # block held + attack
	_run(sim, 0.05)
	_check(a.attack == "spallata", "block + attack is a shield bash")
	var ev := _run(sim, 0.5)
	_check(_types(ev).has("guard_break"), "bash breaks a full-stamina guard")
	_check(b.hp == FighterSim.MAX_HP, "bash on a blocker does no damage")
	# The Mountains' shield (bash ×2, +0.5 s): on an open foe it hurts twice as much and he reels longer.
	for heavy: bool in [false, true]:
		var s2 := _duel(70.0)
		var k: FighterSim = s2.fighters[1]
		var foe: FighterSim = s2.fighters[2]
		k.weapon = "spada"
		if heavy:
			k.bash = 2.0
			k.bash_stun = 0.5
		_in(k, 0.0, true, false, 1, 0)
		var reel := 0.0
		for i in int(0.9 / DT):
			s2.step(DT)
			if foe.state == FighterSim.State.STAGGER or foe.state == FighterSim.State.HIT:
				reel += DT
		var lost := FighterSim.MAX_HP - foe.hp
		if heavy:
			_check(is_equal_approx(lost, _dmg("spallata") * 2.0) and reel > FighterSim.HIT_TIME + 0.4,
				"the Mountains' shield: the bash does twice the damage and stuns longer (%.2f s)" % reel)
		else:
			_check(is_equal_approx(lost, _dmg("spallata")) and reel < FighterSim.HIT_TIME + 0.1, "a plain shield bash (%.2f s)" % reel)


## Two knights cannot press one on top of the other, and their blows land from that guard's length
## and a step back.
func _test_knight_space() -> void:
	print("knight space")
	var sim := _duel(20.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	_in(a, 1.0, false, false, 0, 0)
	_run(sim, 0.5)
	var gap := FighterSim.BODY_RADIUS * 2.0 + FighterSim.KNIGHT_SPACE
	_check(absf(b.x - a.x) >= gap - 1.0, "two knights keep a guard's length apart")
	var sim2 := _duel(gap + FighterSim.KNIGHT_LUNGE + FighterSim.REACH - FighterSim.BODY_RADIUS * 2.0 - 2.0)
	_in(sim2.fighters[1], 0.0, false, false, 1, 0)
	_run(sim2, 1.0)
	_check(sim2.fighters[2].hp < FighterSim.MAX_HP, "a knight's cut lands a step back from that space")


## A big monster keeps a knight further away and reaches further, by the extra body size.
func _test_monster_body() -> void:
	print("monster body")
	var sim := _duel(40.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	b.kind = "melmoide"
	b.body = 78.0
	_run(sim, 0.5)
	_check(absf(b.x - a.x) >= a.body + b.body - 1.0, "bodies pushed apart by both sizes")
	_check(absf(b.x - a.x) > FighterSim.BODY_RADIUS * 2.0 + 20.0, "a monster is wider than a knight")
	var sim2 := _duel(FighterSim.REACH + 30.0)
	var m: FighterSim = sim2.fighters[1]
	m.kind = "melmoide"
	m.body = 78.0
	_in(m, 0.0, false, false, 1, 0)
	_run(sim2, 1.0)
	_check(sim2.fighters[2].hp < FighterSim.MAX_HP, "the big monster hits from further away")


## A monster's blow on a raised guard: the monster goes on (no daze), the knight loses a lot of
## stamina and is pinned behind the guard for BLOCK_STUN. The wind-up is stretched by "slow".
func _test_monster_blocked() -> void:
	print("monster blow on a guard")
	var sim := _duel(90.0)
	var m: FighterSim = sim.fighters[1]
	var k: FighterSim = sim.fighters[2]
	m.kind = "annegato"
	m.slow = 1.6
	_in(k, 0.0, true, false, 0, 0)
	_run(sim, 0.5)   # past the perfect-parry window
	_in(m, 0.0, false, false, 1, 0)
	_run(sim, 0.4)
	_check(m.state == FighterSim.State.WINDUP, "a slow monster is still winding up after 0.4 s")
	var blocked := false
	for i in 60:
		if _types(sim.step(DT)).has("block"):
			blocked = true
			break
	_check(blocked, "the blow is blocked")
	_check(m.state != FighterSim.State.STAGGER, "the monster is not dazed")
	_check(is_equal_approx(k.stamina, FighterSim.MAX_STAMINA - float(FighterSim.ATTACKS["fendente"]["guard_dmg"])),
		"the guard pays the blow's guard_dmg in stamina")
	_in(k, 0.0, true, false, 1, 0)   # tries to strike back at once
	_run(sim, FighterSim.BLOCK_STUN * 0.5)
	_check(k.state == FighterSim.State.BLOCK, "pinned behind the guard for a moment")
	_run(sim, FighterSim.BLOCK_STUN)
	_in(k, 0.0, false, false, 2, 0)
	_run(sim, 0.05)
	_check(k.state == FighterSim.State.WINDUP, "then free to strike")


## Out of breath the guard cannot be raised; a broken guard reels for GUARD_BROKEN_TIME; a dodge
## costs less than a blocked blow.
func _test_guard_rules() -> void:
	print("guard rules")
	var sim := _duel(200.0)
	var k: FighterSim = sim.fighters[2]
	k.stamina = FighterSim.GUARD_MIN - 10.0   # it comes back about 3 points in the 0.1 s
	_in(k, 0.0, true, false, 0, 0)
	_run(sim, 0.1)
	_check(k.state != FighterSim.State.BLOCK, "no guard without stamina")
	_check(FighterSim.DODGE_COST < float(FighterSim.ATTACKS["fendente"]["guard_dmg"]), "a dodge costs less than a blocked blow")
	var sim2 := _duel(70.0)
	var a: FighterSim = sim2.fighters[1]
	var b: FighterSim = sim2.fighters[2]
	_in(b, 0.0, true, false, 0, 0)
	_run(sim2, 0.5)
	_in(a, 0.0, true, false, 1, 0)   # shield bash
	var ev := _run(sim2, 0.5)
	_check(_types(ev).has("guard_break"), "the bash breaks the guard")
	_in(b, 0.0, false, false, 0, 0)
	_run(sim2, 0.6)
	_check(b.state == FighterSim.State.STAGGER, "a broken guard still reels after a second")
	_run(sim2, FighterSim.GUARD_BROKEN_TIME)
	_check(b.state != FighterSim.State.STAGGER, "and recovers after GUARD_BROKEN_TIME")


## Two monsters of a lair are one side: they do not hurt each other, and the fight is not
## over while one of them still stands.
func _test_two_monsters() -> void:
	print("two monsters")
	var sim := ArenaSim.new()
	sim.single_round = true
	var k := sim.add_fighter(1, "K")
	var m1 := sim.add_fighter(-1000, "M1")
	var m2 := sim.add_fighter(-1001, "M2")
	for m: FighterSim in [m1, m2]:
		m.kind = "scheletro"
	k.x = 300.0
	m1.x = 700.0
	m2.x = 790.0
	for f: FighterSim in [k, m1, m2]:
		f.z = 90.0
	_run(sim, 0.3)
	_check(m2.facing == -1, "the back monster faces the knight, not its friend")
	m2.facing = -1
	_in(m2, 0.0, false, false, 1, 0)
	_run(sim, 1.5)
	_check(m1.hp == m1.max_hp, "a monster does not hit its friend")
	m1.hp = 0.0
	m1.enter(FighterSim.State.DEAD)
	_run(sim, 0.1)
	_check(sim.winner_id == 0 and not sim.finished, "one monster down: the fight goes on")
	m2.hp = 0.0
	m2.enter(FighterSim.State.DEAD)
	_run(sim, ArenaSim.ROUND_RESET_DELAY + 0.2)
	_check(sim.finished and sim.winner_id == 1, "both down: the knight wins")


func _test_healing_potion() -> void:
	print("healing potion")
	var sim := _duel(300.0)
	var a: FighterSim = sim.fighters[1]
	a.hp = 50.0
	a.potions = 2
	a.apply_input(0, 0, false, false, 0, 0, 1)
	var ev := _run(sim, FighterSim.DRINK_TIME + 0.1)
	_check(a.hp == 90.0 and a.potions == 1, "Q: +40 HP after half a second, one potion used")
	_check(_types(ev).has("drink") and _types(ev).has("healed"), "drink and healed events")
	a.hp = 95.0
	a.apply_input(0, 0, false, false, 0, 0, 2)
	_run(sim, FighterSim.DRINK_TIME + 0.1)
	_check(a.hp == FighterSim.MAX_HP and a.potions == 0, "never above max HP")
	a.hp = 50.0
	a.apply_input(0, 0, false, false, 0, 0, 3)
	_run(sim, FighterSim.DRINK_TIME + 0.1)
	_check(a.hp == 50.0, "no potions left: nothing happens")
	# Hit while drinking: the potion is wasted.
	var sim2 := _duel(80.0)
	var k: FighterSim = sim2.fighters[2]
	k.hp = 50.0
	k.potions = 1
	_in(sim2.fighters[1], 0.0, false, false, 1, 0)
	_run(sim2, 0.2)
	k.apply_input(0, 0, false, false, 0, 0, 1)
	_run(sim2, 1.0)
	_check(k.potions == 0 and k.hp == 50.0 - _dmg("fendente"), "hit while drinking: potion lost, no healing")


func _test_vigour() -> void:
	print("vigour")
	var sim := _duel(300.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	a.regen = 2.0
	a.stamina = 0.0
	b.stamina = 0.0
	_run(sim, 1.0)
	_check(absf(a.stamina - 2.0 * b.stamina) < 1.0, "vigour: stamina comes back twice as fast")


## Stamina a blocker loses to one fendente, with given gear on both sides.
func _guard_loss(guard_break: float, guard_mult: float) -> float:
	var sim := _duel(80.0)
	var a: FighterSim = sim.fighters[1]
	var b: FighterSim = sim.fighters[2]
	a.guard_break = guard_break
	b.guard_mult = guard_mult
	_in(b, 0.0, true, false, 0, 0)
	_run(sim, 0.5)
	b.stamina = FighterSim.MAX_STAMINA
	b.regen = 0.0
	_in(a, 0.0, false, false, 1, 0)
	_run(sim, 1.0)
	return FighterSim.MAX_STAMINA - b.stamina


func _test_weapons_and_shields() -> void:
	print("weapons and shields")
	var base := _guard_loss(1.0, 1.0)
	_check(_guard_loss(1.7, 1.0) > base * 1.5, "a mace takes much more stamina from a guard")
	_check(_guard_loss(1.0, 0.6) < base * 0.7, "an iron shield loses less stamina")
	var sim := _duel(FighterSim.REACH + 20.0)
	sim.fighters[1].reach_bonus = 25.0
	_in(sim.fighters[1], 0.0, false, false, 1, 0)
	_run(sim, 1.0)
	_check(sim.fighters[2].hp < FighterSim.MAX_HP, "a greatsword reaches farther")
	var sim2 := _duel(300.0)
	var a: FighterSim = sim2.fighters[1]
	a.cost_mult = 1.5
	_in(a, 0.0, false, false, 1, 0)
	_run(sim2, 0.05)
	_check(absf(FighterSim.MAX_STAMINA - a.stamina - float(FighterSim.ATTACKS["fendente"]["cost"]) * 1.5) < 1.5, "a heavier weapon costs more stamina per blow")


## A lair fight opens with a "get ready" countdown (Game.COUNTDOWN) in which nobody moves,
## at a distance: then the monster walks up and strikes once in reach.
func _test_opening() -> void:
	print("opening of a lair fight")
	var sim := _duel(80.0)
	var m: FighterSim = sim.fighters[1]
	m.kind = "scheletro"
	sim.engage_at = sim.time + 1.0
	_in(m, 0.0, false, false, 1, 0)
	_run(sim, 0.5)
	_check(m.state == FighterSim.State.IDLE and sim.fighters[2].hp == FighterSim.MAX_HP,
		"a monster in reach cannot start a blow while sizing the knight up")
	for rush: bool in [false, true]:
		var s2 := ArenaSim.new()
		s2.single_round = true
		var k := s2.add_fighter(1, "K")
		var mon := s2.add_fighter(-1000, "M")
		mon.kind = "lupo_mannaro"   # the fastest
		var profile := Monsters.info(mon.kind)
		mon.body = Monsters.body(mon.kind)
		mon.speed_mult = float(profile["speed"])
		mon.slow = float(profile["slow"])
		k.x = Game.LAIR_KNIGHT.x
		k.z = Game.LAIR_KNIGHT.y
		mon.x = k.x + FighterSim.BODY_RADIUS + mon.body + Game.START_GAP
		mon.z = Game.MONSTER_Z[0]
		s2.hold_until = Game.COUNTDOWN
		s2.engage_at = Game.COUNTDOWN
		var start_k := k.x
		var start_m := mon.x
		_check(mon.x - k.x - k.body - mon.body >= 300.0, "the monster starts well away from the knight")
		var brain := BotBrain.new()
		brain.profile = profile
		brain._rng.seed = 3
		var presses := 0
		var first_hit := -1.0
		var close_at := -1.0
		var still := true
		for i in int((Game.COUNTDOWN + 5.0) / DT):
			var frame := {}
			for f: FighterSim in [k, mon]:
				frame[f.id] = {"x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind, "attack": f.attack}
			var cmd: Dictionary = brain.think(mon.id, frame, DT)
			presses += int(cmd["attack"])
			mon.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], presses, 0)
			k.apply_input(1.0 if rush else 0.0, 0.0, false, false, 0, 0)
			var t := _types(s2.step(DT))
			if s2.time < Game.COUNTDOWN and (k.x != start_k or mon.x != start_m or k.state != FighterSim.State.IDLE \
					or mon.state != FighterSim.State.IDLE):
				still = false
			if close_at < 0.0 and absf(mon.x - k.x) - k.body - mon.body < FighterSim.REACH:
				close_at = s2.time
			if first_hit < 0.0 and (t.has("hit") or t.has("downed")):
				first_hit = s2.time
		var how := "knight rushing" if rush else "knight waiting"
		_check(still, "%s: nobody moves nor strikes during the countdown" % how)
		_check(close_at > Game.COUNTDOWN + 0.5, "%s: the monster needs a while to close in (%.2f s)" % [how, close_at])
		_check(first_hit >= Game.COUNTDOWN + 0.5, "%s: no blow before the countdown is over and it has walked up (first at %.2f s)" % [how, first_hit])
		_check(first_hit > 0.0 and first_hit < Game.COUNTDOWN + 5.0, "%s: then it attacks" % how)


## A raised guard turns to whoever swings at the knight (two monsters, one behind him), and
## stamina comes back behind it, slower than with the guard down.
func _test_guard_turns() -> void:
	print("guard turns to the swing")
	var sim := ArenaSim.new()
	var k := sim.add_fighter(1, "K")
	var front := sim.add_fighter(-1000, "orco")
	var back := sim.add_fighter(-1001, "orco")
	front.kind = "orco"
	back.kind = "orco"
	k.x = 600.0
	front.x = 680.0
	back.x = 515.0
	for f: FighterSim in [k, front, back]:
		f.z = 80.0
	sim.step(DT)
	_in(k, 0.0, true, false, 0, 0)
	_run(sim, 0.1)
	_check(k.state == FighterSim.State.BLOCK and k.facing == 1, "guard up towards the nearest (in front)")
	_in(back, 0.0, false, false, 1, 0)
	var ev := _run(sim, 0.2)
	_check(k.facing == -1, "the one behind swings: the guard turns to him")
	ev.append_array(_run(sim, 0.7))
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] in ["block", "parry"] and int(e["target"]) == 1)
		and not ev.any(func(e: Dictionary) -> bool: return e["type"] == "hit" and int(e["target"]) == 1), "and his blow is stopped")
	k.stamina = 40.0
	var before := k.stamina
	_run(sim, 1.0)
	_check(k.state != FighterSim.State.BLOCK or k.stamina <= before,
		"behind the guard stamina does not come back (%.0f -> %.0f)" % [before, k.stamina])


## A player's knight (steer) turns only when told: left / right turn him, with "retreat" held he
## steps back facing where he was; a monster behind him swinging does not turn him round.
func _test_player_turns() -> void:
	print("the player turns the knight")
	var sim := ArenaSim.new()
	var k := sim.add_fighter(1, "K")
	var front := sim.add_fighter(-1000, "orco")
	var back := sim.add_fighter(-1001, "orco")
	front.kind = "orco"
	back.kind = "orco"
	k.x = 600.0
	front.x = 700.0
	back.x = 480.0
	for f: FighterSim in [k, front, back]:
		f.z = 80.0
	k.steer = true
	k.facing = 1
	sim.step(DT)
	_in(back, 0.0, false, false, 1, 0)
	_run(sim, 0.3)
	_check(k.facing == 1, "the one behind swings: he does not turn by himself")
	back.x = 200.0
	front.x = 1000.0
	_run(sim, 1.5)
	k.in_retreat = true
	var x0 := k.x
	_in(k, -1.0, false, false, 0, 0)
	_run(sim, 0.3)
	_check(k.facing == 1 and k.x < x0 - 5.0, "Shift + left: he steps back still facing right (x %.0f -> %.0f)" % [x0, k.x])
	k.in_retreat = false
	_run(sim, 0.1)
	_check(k.facing == -1, "left alone: he turns round")
	_in(k, 1.0, false, false, 0, 0)
	_run(sim, 0.1)
	_check(k.facing == 1, "right: he turns back")


## A blow in the back costs a knight half again its damage; the same blow from in front, the plain one.
func _test_back_hit() -> void:
	print("struck in the back")
	var lost := {}
	for face: int in [1, -1]:
		var sim := ArenaSim.new()
		var k := sim.add_fighter(1, "K")
		var m := sim.add_fighter(-1000, "orco")
		m.kind = "orco"
		k.x = 600.0
		m.x = 520.0
		k.z = 80.0
		m.z = 80.0
		k.steer = true
		sim.step(DT)
		k.facing = face
		m.facing = 1
		var hp0 := k.hp
		_in(m, 0.0, false, false, 1, 0)
		_run(sim, 0.8)
		lost[face] = hp0 - k.hp
	_check(lost[-1] > 0.0 and absf(lost[1] - lost[-1] * ArenaSim.BACK_HIT) < 0.01,
		"facing it %.1f, back to it %.1f" % [lost[-1], lost[1]])


func _test_block_cancels_windup() -> void:
	print("raising the guard calls off a blow being drawn")
	var sim := ArenaSim.new()
	var k := sim.add_fighter(1, "K")
	var m := sim.add_fighter(-1000, "orco")
	m.kind = "orco"
	k.x = 600.0
	m.x = 900.0
	sim.step(DT)
	_in(k, 0.0, false, false, 1, 0)
	_run(sim, 0.1)
	_check(k.state == FighterSim.State.WINDUP, "the blow is being drawn")
	_in(k, 0.0, true, false, 1, 0)
	_run(sim, 0.05)
	_check(k.state == FighterSim.State.BLOCK, "guard pressed: it turns into a guard")
	_in(k, 0.0, true, false, 2, 0)
	_run(sim, 0.1)
	_check(k.state == FighterSim.State.WINDUP and k.attack == "spallata", "guard held, then attack: a shoulder bash")
	_run(sim, 0.1)
	_check(k.attack == "spallata", "the guard still held does not call the bash off")


func _test_monster_tactics() -> void:
	print("monsters size the knight up and break a raised guard")
	for guard: bool in [true, false]:
		var sim := ArenaSim.new()
		var k := sim.add_fighter(1, "K")
		var m := sim.add_fighter(-1000, "troll")
		m.kind = "troll"
		var profile := Monsters.info("troll")
		m.body = float(profile["body"])
		k.x = 500.0
		m.x = 800.0
		k.z = 60.0
		m.z = 60.0
		var brain := BotBrain.new()
		brain.profile = profile
		brain._rng.seed = 11
		var presses := 0
		var heavy := false
		var out_of_reach := 0
		var steps := int(12.0 / DT)
		for i in steps:
			var frame := {}
			for f: FighterSim in [k, m]:
				frame[f.id] = {"x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind,
					"attack": f.attack, "hp": f.hp, "max_hp": f.max_hp, "stamina": f.stamina}
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			presses += int(cmd["attack"])
			m.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], presses, 0)
			k.apply_input(0.0, 0.0, guard, false, 0, 0)
			k.hp = k.max_hp   # keep him standing
			k.stamina = k.max_stamina
			sim.step(DT)
			heavy = heavy or m.attack == "pesante"
			# As the brain measures it: centre distance as if both were knights.
			if absf(m.x - k.x) - (k.body + m.body - 2.0 * FighterSim.BODY_RADIUS) > FighterSim.REACH:
				out_of_reach += 1
		if guard:
			_check(heavy, "against a raised guard the troll charges the unblockable blow")
		else:
			_check(out_of_reach > steps / 5, "it does not just stand in reach: it circles and backs off (%d%%)" % (100 * out_of_reach / steps))


## The three difficulties climb: monsters tougher and harder-hitting, bots quicker to defend,
## to parry and to press; medium is the game as it was tuned.
func _test_difficulty() -> void:
	print("difficulty")
	var e := Difficulty.of("facile")
	var m := Difficulty.of("medio")
	var h := Difficulty.of("difficile")
	_check(Difficulty.of("") == m and Difficulty.of("boh") == m, "an unknown choice is medium")
	_check(m["power"] == 1.0 and m["hp"] == 1.0 and m["pace"] == 1.0, "medium changes nothing")
	for k: String in ["power", "hp", "skill", "combo"]:
		_check(float(e[k]) <= float(m[k]) and float(m[k]) <= float(h[k]) and float(e[k]) < float(h[k]), "%s grows with difficulty" % k)
	for k: String in ["none", "pace", "learn"]:
		_check(float(e[k]) > float(m[k]) and float(m[k]) > float(h[k]), "%s shrinks with difficulty" % k)
	# On easy a lair's boss is much softer: a knight in full plate (185 HP with a cure) is not felled
	# in four blows, and his axe with strength (x1.56) does not need twelve.
	_check(m["boss_hp"] == 1.0 and m["boss_power"] == 1.0 and h["boss_hp"] == 1.0, "bosses change only on easy")
	var boss_hp: float = Monsters.hp_of(Monsters.stat("cavaliere_caduto", Monsters.HP)) * WorldSim.LAIR3_HP * float(e["hp"]) * float(e["boss_hp"])
	var boss_power: float = Monsters.power_of(Monsters.stat("cavaliere_caduto", Monsters.DMG)) * WorldSim.LAIR3_POWER * float(e["power"]) * float(e["boss_power"])
	var to_fell_knight := ceili(185.0 / (FighterSim.ATTACKS["fendente"]["damage"] * boss_power))
	var to_fell_boss := ceili(boss_hp / (FighterSim.ATTACKS["fendente"]["damage"] * 1.25 * 1.25))
	_check(to_fell_knight >= 6 and to_fell_boss <= 8, "easy boss: %d blows fell the knight, %d the boss" % [to_fell_knight, to_fell_boss])


## The Red Dragon (monsters.gd "drago"): planted past the right edge, it never moves; its fire falls
## where its flames reach, through a guard, halved by the dragon gear; a dodge saves; its bite reaches
## under its head; its brain breathes on a knight far off and bites one close; a knight on his knees
## anywhere in front of it is burnt where he kneels.
func _dragon_fight(knight_x: float) -> Array:
	var sim := ArenaSim.new()
	sim.single_round = true
	var k := sim.add_fighter(1, "K")
	var d := sim.add_fighter(-998, "drago")
	var p := Monsters.info("drago")
	d.kind = "drago"
	d.body = Monsters.body("drago")
	d.fixed = true
	d.fire_zone = p["fire"]
	d.gust = p["gust"]
	d.exec_hit = float(p["exec_hit"])
	d.exec_time = float(p["exec_time"])
	d.exec_zones = p["exec_zones"]
	d.exec_hits = [float(p["exec_hit"]), float(p["exec_b"][0]), float(p["exec_c"][0])]
	d.exec_times = [float(p["exec_time"]), float(p["exec_b"][1]), float(p["exec_c"][1])]
	d.max_hp = 2000.0
	d.hp = d.max_hp
	d.max_stamina = 300.0
	d.stamina = 300.0
	Game._plant_fixed(sim)
	k.x = knight_x
	sim.step(DT)
	return [sim, k, d]


func _breathe(sim: ArenaSim, d: FighterSim) -> Array:
	_in(d, 0, false, true, 1, 0)
	var ev := _run(sim, 0.9)
	_in(d, 0, false, false, 1, 0)
	ev.append_array(_run(sim, 1.2))
	return ev


func _test_dragon() -> void:
	print("the dragon")
	var p := Monsters.info("drago")
	var at: Array = p["at"]
	var r := _dragon_fight(600.0)
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var d: FighterSim = r[2]
	_check(d.x == float(at[0]) and d.facing == -1, "planted where its \"at\" says, facing the knights")
	_in(k, 1, false, false, 0, 0)
	_run(sim, 6.0)
	_check(d.x == float(at[0]), "a knight pushing at it does not move it")
	_check(k.x <= d.x - d.body - k.body + 1.0 and k.x > d.x - d.body - k.body - 30.0, "its body stops him at its chest (%d)" % int(d.x - k.x))
	_in(k, 0, false, false, 1, 0)
	var ev := _run(sim, 1.0)
	_check(_types(ev).has("hit") and d.hp < d.max_hp, "he reaches it from there")
	# Its fire, from afar, through a raised guard; half with the dragon's armour; a dodge saves.
	var far := float(at[0]) - (float(p["fire"][0]) + float(p["fire"][1])) * 0.5
	for mult: float in [1.0, 0.5]:
		r = _dragon_fight(far)
		sim = r[0]
		k = r[1]
		d = r[2]
		k.fire_mult = mult
		k.max_hp = 500.0
		k.hp = 500.0
		_in(k, 0, true, false, 0, 0)
		ev = _breathe(sim, d)
		var lost := 500.0 - k.hp
		_check(ev.any(func(e: Dictionary) -> bool: return e.get("fire", false)), "the fire lands (x%.1f)" % mult)
		_check(is_equal_approx(lost, FighterSim.FIRE_DAMAGE * d.power * mult), "through the guard, %.0f x%.1f (%.0f)" % [FighterSim.FIRE_DAMAGE, mult, lost])
	r = _dragon_fight(far)
	sim = r[0]
	k = r[1]
	d = r[2]
	_in(d, 0, false, true, 1, 0)
	_run(sim, 0.9)
	_in(d, 0, false, false, 1, 0)
	var dodged := false
	for i in int(1.2 / DT):
		if d.state == FighterSim.State.WINDUP and d.attack == "pesante" and not dodged \
				and d.state_t >= float(d.attack_data()["windup"]) - 0.1:
			_in(k, 0, false, false, 0, 1)
			dodged = true
		sim.step(DT)
	_check(k.hp == k.max_hp, "a dodge just before the flames saves him")
	r = _dragon_fight(float(at[0]) - float(p["fire"][0]) + 120.0)
	sim = r[0]
	k = r[1]
	d = r[2]
	_breathe(sim, d)
	_check(k.hp == k.max_hp, "right under its head the flames pass over him")
	# Its brain: fire on the knight far off, the bite on the one close.
	for dist: float in [far, float(at[0]) - 350.0]:
		r = _dragon_fight(dist)
		sim = r[0]
		k = r[1]
		d = r[2]
		var brain := BotBrain.new()
		brain.profile = p
		brain._rng.seed = 5
		var presses := 0
		var fire := false
		var bite := false
		for i in int(8.0 / DT):
			var frame := {}
			for f: FighterSim in [k, d]:
				frame[f.id] = {"x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind,
					"attack": f.attack, "hp": f.hp, "max_hp": f.max_hp, "stamina": f.stamina}
			var cmd: Dictionary = brain.think(d.id, frame, DT)
			presses += int(cmd["attack"])
			d.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], presses, 0)
			k.hp = k.max_hp
			sim.step(DT)
			fire = fire or d.attack == "pesante"
			bite = bite or d.attack == "fendente" and d.state == FighterSim.State.ACTIVE
		if dist == far:
			_check(fire, "it breathes fire on a knight far off")
		else:
			_check(bite, "it bites a knight under its head")
	# Between its jaws and its fire (nothing else reaches him there): its wings blow him into its fire.
	r = _dragon_fight(400.0)
	sim = r[0]
	k = r[1]
	d = r[2]
	var gap := (Monsters.hit_reach("drago", "fendente", FighterSim.REACH) - 20.0 + float(p["fire"][0])) * 0.5
	k.x = d.x - gap
	var wings := BotBrain.new()
	wings.profile = p
	wings._rng.seed = 5
	var pressed := 0
	var thrown := false
	for i in int(4.0 / DT):
		var frame := {}
		for f: FighterSim in [k, d]:
			frame[f.id] = {"x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind,
				"attack": f.attack, "hp": f.hp, "max_hp": f.max_hp, "stamina": f.stamina}
		var cmd: Dictionary = wings.think(d.id, frame, DT)
		pressed += int(cmd["attack"])
		d.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], pressed, 0)
		k.hp = k.max_hp
		sim.step(DT)
		thrown = thrown or k.thrown
	var now := absf(k.x - d.x)
	_check(thrown and now >= float(p["fire"][0]) and now <= float(p["fire"][1]),
		"a knight %d from it (neither jaws nor fire) is blown into its fire: %d" % [int(gap), int(now)])
	# Its finisher: the knight kneeling anywhere in front of it is burnt where he is.
	r = _dragon_fight(400.0)
	sim = r[0]
	k = r[1]
	d = r[2]
	k.hp = 0.0
	k.enter(FighterSim.State.DOWNED)
	_in(d, 0, false, false, 1, 0)
	var knelt := k.x
	ev = _run(sim, float(p["exec_hit"]) + 0.3)
	_check(_types(ev).has("execution_start") and is_equal_approx(k.x, knelt), "the knight is not moved (%d)" % int(k.x - knelt))
	_check(_types(ev).has("executed") and k.state == FighterSim.State.DEAD, "and burnt")
	_check(d.finish == 0, "far off: its fire")
	_check(d.x == float(at[0]), "it never moved")
	# Nearer: its jaws, and right in front of it its foot (monsters.gd "exec_zones").
	var zones: Array = p["exec_zones"]
	for want: Array in [[float(zones[0]) - 60.0, 2, "under its foot"], [float(zones[1]) - 60.0, 1, "in its jaws"]]:
		r = _dragon_fight(400.0)
		sim = r[0]
		k = r[1]
		d = r[2]
		k.x = d.x - float(want[0])
		k.hp = 0.0
		k.enter(FighterSim.State.DOWNED)
		_in(d, 0, false, false, 1, 0)
		knelt = k.x
		ev = _run(sim, 1.2)
		_check(d.finish == int(want[1]) and _types(ev).has("executed") and is_equal_approx(k.x, knelt),
			"a knight %d from it dies %s (finisher %d)" % [int(want[0]), want[2], d.finish])

	# Between its jaws' reach and where only fire reaches: fire and jaws by turns.
	for turn: Array in [[false, 0], [true, 1]]:
		r = _dragon_fight(400.0)
		sim = r[0]
		k = r[1]
		d = r[2]
		d.zone_turn = turn[0]
		k.x = d.x - (float(zones[1]) + float(zones[2])) * 0.5
		k.hp = 0.0
		k.enter(FighterSim.State.DOWNED)
		_in(d, 0, false, false, 1, 0)
		ev = _run(sim, 1.2)
		_check(d.finish == int(turn[1]) and d.zone_turn != bool(turn[0]),
			"between jaws and fire: finisher %d, then the other (got %d)" % [int(turn[1]), d.finish])


## The horned one's roots (monsters.gd "ranged", docs/design/attacchi-a-distanza.md): they hold a knight
## far off in front of it, through a guard, for "hold" at most; the ground stirs first; a dodge as they
## come up saves him, one too early does not; they let go when it starts another blow; its brain
## raises them on a knight who keeps away, not on one who fights it.
func _cornuto_fight(knight_x: float, monster_x := 1000.0, kind := "cornuto") -> Array:
	var sim := ArenaSim.new()
	sim.single_round = true
	var k := sim.add_fighter(1, "K")
	var m := sim.add_fighter(-997, kind)
	var p := Monsters.info(kind)
	m.kind = kind
	m.body = Monsters.body(kind)
	m.slow = float(p["slow"])
	m.speed_mult = float(p["speed"])
	m.ranged = p["ranged"]
	m.max_hp = 600.0
	m.hp = m.max_hp
	m.max_stamina = Monsters.stamina_of(Monsters.stat(kind, Monsters.STA))
	m.stamina = m.max_stamina
	k.x = knight_x
	m.x = monster_x
	k.z = 60.0
	m.z = 120.0
	sim.step(DT)
	return [sim, k, m]


func _roots(m: FighterSim, n: int) -> void:
	m.apply_input(0, 0, false, false, 0, 0, 0, n)


func _test_roots() -> void:
	print("the horned one's roots")
	var r := _cornuto_fight(300.0)
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var ranged: Dictionary = m.ranged
	var windup := float(ranged["windup"])
	var stamina := m.stamina
	_roots(m, 1)
	var ev := _run(sim, windup + 0.1)
	var types := _types(ev)
	_check(m.attack == "radici" and m.stamina < stamina, "it raises its roots, and it costs it breath")
	_check(types.has("rumble") and types.has("rooted") and types.find("rumble") < types.find("rooted"),
		"the ground stirs under him before the roots come up")
	_check(k.state == FighterSim.State.ROOTED, "far off, at another depth, the knight is held")
	var at := Vector2(k.x, k.z)
	for i in int(1.0 / DT):
		_in(k, -1.0, false, false, i / 20, i / 15, 1.0)   # walk, swing, dodge: nothing
		sim.step(DT)
	_check(k.state == FighterSim.State.ROOTED and Vector2(k.x, k.z) == at, "held: he does not move, swing or dodge")
	_run(sim, float(ranged["hold"]))
	_check(k.state != FighterSim.State.ROOTED, "the roots let him go after %.1f s" % float(ranged["hold"]))
	# A raised guard does not stop them.
	r = _cornuto_fight(300.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	_in(k, 0, true, false, 0, 0)
	_roots(m, 1)
	_run(sim, windup + 0.1)
	_check(k.state == FighterSim.State.ROOTED, "the guard does not stop them")
	# A blow on it while it raises them does not stop it.
	r = _cornuto_fight(700.0, 900.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	m.z = k.z
	_roots(m, 1)
	sim.step(DT)
	_in(k, 0, false, false, 1, 0)
	ev = _run(sim, windup + 0.1)
	_check(_types(ev).has("hit") and k.state == FighterSim.State.ROOTED, "a blow on it does not stop the roots")
	# A dodge as they come up saves him; one too early does not.
	for early: float in [0.12, 0.8]:
		r = _cornuto_fight(300.0)
		sim = r[0]
		k = r[1]
		m = r[2]
		_roots(m, 1)
		var dodged := false
		ev = []
		for i in int((windup + 0.3) / DT):
			if not dodged and m.state == FighterSim.State.WINDUP and m.state_t >= windup - early:
				_in(k, 0, false, false, 0, 1, 1.0)
				dodged = true
			ev.append_array(sim.step(DT))
		if early < 0.5:
			_check(k.state != FighterSim.State.ROOTED and _types(ev).has("dodge"), "a dodge as they come up saves him")
		else:
			_check(k.state == FighterSim.State.ROOTED, "a dodge %.1f s early does not" % early)
	# Its next blow keeps him held until it has passed: from afar it misses, then they let go.
	r = _cornuto_fight(300.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	_run(sim, windup + float(ranged["active"]) + float(ranged["recover"]) + 0.15)
	_check(k.state == FighterSim.State.ROOTED, "still held when it is done raising them")
	k.state_t = k.root_for - 0.05   # his time nearly up as it starts the blow
	_in(m, 0, false, false, 1, 0)
	sim.step(DT)
	var held_on := m.state == FighterSim.State.WINDUP
	while m.state == FighterSim.State.WINDUP or m.state == FighterSim.State.CHARGE or m.state == FighterSim.State.ACTIVE:
		held_on = held_on and k.state == FighterSim.State.ROOTED
		sim.step(DT)
	_check(held_on, "its blow keeps him held past his time while it comes")
	sim.step(DT)
	_check(k.state != FighterSim.State.ROOTED, "once it has missed, they let go (%s)" % FighterSim.State.keys()[k.state])
	# Got to him, the blow lands: no guard, no dodge.
	r = _cornuto_fight(300.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	_run(sim, windup + float(ranged["active"]) + float(ranged["recover"]) + 0.15)
	m.x = k.x + m.reach_of("fendente") * 0.6
	m.z = k.z
	var hp0 := k.hp
	_in(m, 0, false, false, 2, 0)
	ev = []
	for i in int(2.5 / DT):
		_in(k, 0, true, false, 0, 1 + i)   # guard and dodge pressed all along: nothing comes of them
		ev.append_array(sim.step(DT))
		if k.state != FighterSim.State.ROOTED:
			break
	_check(k.hp < hp0 and k.state == FighterSim.State.HIT, "its blow lands on him held (%s, hp %.0f of %.0f)" % [FighterSim.State.keys()[k.state], k.hp, hp0])
	# Its brain: roots for the knight who keeps away, none for the one who fights it.
	for keep_away: bool in [true, false]:
		r = _cornuto_fight(300.0 if keep_away else 700.0, 1000.0)
		sim = r[0]
		k = r[1]
		m = r[2]
		var brain := BotBrain.new()
		brain.profile = Monsters.info("cornuto")
		brain._rng.seed = 7
		var a := 0
		var s := 0
		var raised := 0.0
		for i in int(8.0 / DT):
			var frame := {}
			for f: FighterSim in [k, m]:
				frame[f.id] = {"id": f.id, "x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind,
					"attack": f.attack, "hp": f.hp, "max_hp": f.max_hp, "stamina": f.stamina, "slow": f.slow}
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			a += int(cmd["attack"])
			s += int(cmd["special"])
			m.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], a, 0, 0, s)
			if keep_away:   # backs off to the wall and waits there
				k.apply_input(-1.0, 0, false, false, 0, 0)
			k.hp = k.max_hp
			sim.step(DT)
			if m.attack == "radici" and raised == 0.0:
				raised = float(i) * DT
		if keep_away:
			_check(raised > 0.0, "it raises its roots on a knight who keeps away (after %.1f s)" % raised)
		else:
			_check(raised == 0.0, "none for a knight who stands and fights it")


## The fallen knight's spectres (FighterSim "spettri"): on every knight in front of it, through a guard;
## a dodge as they rise saves him; caught, he struggles on the spot and loses HAUNT_DPS a second, until
## its blow has struck him or the hold is over.
func _test_haunt() -> void:
	print("the fallen knight's spectres")
	var r := _cornuto_fight(300.0, 1000.0, "cavaliere_caduto")
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var ranged: Dictionary = m.ranged
	var windup := float(ranged["windup"])
	var stamina := m.stamina
	_in(k, 0, true, false, 0, 0)   # the guard up: it does not help
	_roots(m, 1)
	var ev := _run(sim, windup + 0.1)
	var types := _types(ev)
	_check(m.attack == "spettri" and m.stamina < stamina, "it plants its sword and calls, and it costs it breath")
	_check(types.has("haunt_warn") and types.has("haunted") and types.find("haunt_warn") < types.find("haunted"),
		"the ground stirs under him before the spectres rise")
	_check(k.state == FighterSim.State.HAUNTED, "far off, at another depth, behind his guard, they are on him")
	var at := Vector2(k.x, k.z)
	var hp := k.hp
	for i in int(1.0 / DT):
		_in(k, -1.0, false, false, i / 20, i / 15, 1.0)   # walk, swing, dodge: nothing
		sim.step(DT)
	_check(k.state == FighterSim.State.HAUNTED and Vector2(k.x, k.z) == at, "held: he does not move, swing or dodge")
	_check(absf(hp - k.hp - FighterSim.HAUNT_DPS * m.power) < 0.2, "they hurt him %.1f a second" % (hp - k.hp))
	_run(sim, float(ranged["hold"]))
	_check(k.state != FighterSim.State.HAUNTED, "they let him go after %.1f s" % float(ranged["hold"]))
	# A dodge as they rise saves him.
	r = _cornuto_fight(300.0, 1000.0, "cavaliere_caduto")
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	ev = []
	for i in int((windup + 0.2) / DT):
		if m.attack == "spettri" and m.state == FighterSim.State.WINDUP and absf(windup - m.state_t - 0.05) < DT * 0.5:
			_in(k, 0, false, false, 0, 1, 1.0)
		ev.append_array(sim.step(DT))
	_check(_types(ev).has("dodge") and k.state != FighterSim.State.HAUNTED, "a dodge as they rise saves him")
	# Its blow lets him go once it has struck him.
	r = _cornuto_fight(700.0, 900.0, "cavaliere_caduto")
	sim = r[0]
	k = r[1]
	m = r[2]
	m.z = k.z
	_roots(m, 1)
	_run(sim, windup + float(ranged["active"]) + float(ranged["recover"]) + 0.15)
	var held := k.state == FighterSim.State.HAUNTED
	_in(m, 0, false, false, 1, 0)
	ev = _run(sim, 1.5)
	_check(held and _types(ev).has("hit") and k.state != FighterSim.State.HAUNTED, "its blow strikes him and lets him go")


## The stone guardian's gaze (FighterSim "sguardo"): on every knight in front of it, through a guard;
## a dodge as the beam goes saves him; caught, he is a statue (no damage) until the hold is over, and
## its blow on him shatters the stone and hurts PETRIFY_STRIKE times as much.
func _test_gaze() -> void:
	print("the stone guardian's gaze")
	var r := _cornuto_fight(300.0, 1000.0, "guardiano")
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var ranged: Dictionary = m.ranged
	var windup := float(ranged["windup"])
	var stamina := m.stamina
	_in(k, 0, true, false, 0, 0)   # the guard up: it does not help
	_roots(m, 1)
	var ev := _run(sim, windup + 0.1)
	var types := _types(ev)
	_check(m.attack == "sguardo" and m.stamina < stamina, "its runes light up, and it costs it breath")
	_check(types.has("gaze_warn") and types.has("petrified") and types.find("gaze_warn") < types.find("petrified"),
		"its eyes blaze before the beam")
	var warn: Dictionary = ev[types.find("gaze_warn")]
	_check(absf(float(warn["flight"]) - FighterSim.GAZE_WARN) < DT * 1.5, "the eyes blaze %.2f s before" % float(warn["flight"]))
	_check(k.state == FighterSim.State.PETRIFIED, "far off, at another depth, behind his guard, he is turned to stone")
	var at := Vector2(k.x, k.z)
	var hp := k.hp
	for i in int(1.0 / DT):
		_in(k, -1.0, false, false, i / 20, i / 15, 1.0)   # walk, swing, dodge: nothing
		sim.step(DT)
	_check(k.state == FighterSim.State.PETRIFIED and Vector2(k.x, k.z) == at, "a statue: he does not move, swing or dodge")
	_check(k.hp == hp, "the stone does not hurt him")
	ev = _run(sim, float(ranged["hold"]))
	_check(k.state != FighterSim.State.PETRIFIED and _types(ev).has("unpetrified"), "the stone crumbles off him after %.1f s" % float(ranged["hold"]))
	# A dodge as the beam goes saves him.
	r = _cornuto_fight(300.0, 1000.0, "guardiano")
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	ev = []
	for i in int((windup + 0.2) / DT):
		if m.attack == "sguardo" and m.state == FighterSim.State.WINDUP and absf(windup - m.state_t - 0.05) < DT * 0.5:
			_in(k, 0, false, false, 0, 1, 1.0)
		ev.append_array(sim.step(DT))
	_check(_types(ev).has("dodge") and k.state != FighterSim.State.PETRIFIED, "a dodge as the beam goes saves him")
	# Its blow shatters the stone, harder.
	r = _cornuto_fight(700.0, 900.0, "guardiano")
	sim = r[0]
	k = r[1]
	m = r[2]
	m.z = k.z
	_roots(m, 1)
	_run(sim, windup + float(ranged["active"]) + float(ranged["recover"]) + 0.15)
	var held := k.state == FighterSim.State.PETRIFIED
	hp = k.hp
	_in(m, 0, false, false, 1, 0)
	ev = _run(sim, 2.0)
	var hit := -1
	for i in ev.size():
		if str(ev[i]["type"]) == "hit" and int(ev[i]["target"]) == k.id:
			hit = i
			break
	var plain := float(FighterSim.ATTACKS["fendente"]["damage"]) * m.power
	_check(held and hit >= 0 and bool(ev[hit].get("shatter", false)) and k.state != FighterSim.State.PETRIFIED,
		"its blow shatters the stone and frees him")
	_check(hit >= 0 and absf(hp - k.hp - plain * FighterSim.PETRIFY_STRIKE) < 1.0,
		"...and hurts %.1f times as much (%.0f, a plain blow %.0f)" % [FighterSim.PETRIFY_STRIKE, hp - k.hp, plain])


## The Witness's step (FighterSim "passo"): it fades out (nothing touches it), a shadow spreads
## behind the knight and follows him till it is held, and it comes back there facing him, drawing its
## blow at once: a blow like any other, parried with him turned round, missed if he walked out of it.
func _test_step() -> void:
	print("the witness's step")
	var r := _cornuto_fight(700.0, 1100.0, "testimone")
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var ranged: Dictionary = m.ranged
	var windup := float(ranged["windup"])
	var stamina := m.stamina
	var behind := 700.0 - ArenaSim.step_dist(m)
	_roots(m, 1)
	var ev := _run(sim, FighterSim.STEP_VANISH + 0.05)
	var types := _types(ev)
	_check(m.attack == "passo" and m.stamina < stamina and types.has("step_warn"), "it starts to fade, and a shadow spreads behind him")
	_check(m.vanished() and not m.can_be_hit(), "gone into smoke, nothing touches it")
	ev = _run(sim, windup - FighterSim.STEP_VANISH)
	types = _types(ev)
	_check(types.has("step_lock") and types.has("step_appear"), "the shadow is held, and it comes back")
	_check(absf(m.x - behind) < 2.0 and m.facing == 1, "behind him (x %.0f, shadow %.0f), facing him" % [m.x, behind])
	_check(m.attack == "fendente" and m.state == FighterSim.State.WINDUP and k.facing == -1,
		"drawing its blow at once; he has turned round to it")
	var hp := k.hp
	ev = _run(sim, 1.0)
	_check(k.hp < hp, "the blow lands on him if he does nothing (%.0f)" % (hp - k.hp))
	# Turned round, his guard takes it.
	r = _cornuto_fight(700.0, 1100.0, "testimone")
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	_run(sim, windup + 0.1)
	hp = k.hp
	_in(k, 0, true, false, 0, 0)
	ev = _run(sim, 0.8)
	_check((_types(ev).has("block") or _types(ev).has("parry")) and hp - k.hp < 10.0,
		"turned round, his guard takes it (%.0f through)" % (hp - k.hp))
	# Walking out of the shadow once it is held: the blow falls short.
	r = _cornuto_fight(700.0, 1100.0, "testimone")
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	_run(sim, windup - FighterSim.STEP_LOCK + 0.02)
	hp = k.hp
	for i in int(1.2 / DT):
		_in(k, 1.0, false, false, 0, 0)
		sim.step(DT)
	_check(k.hp == hp, "walking away from the held shadow, the blow falls short")
	# Against the edge: it comes back in front of him.
	r = _cornuto_fight(300.0, 900.0, "testimone")
	sim = r[0]
	k = r[1]
	m = r[2]
	_roots(m, 1)
	_run(sim, windup + 0.1)
	_check(m.x > k.x and absf(m.x - (300.0 + ArenaSim.step_dist(m))) < 2.0, "no room behind him: in front (x %.0f)" % m.x)


## The Witness's lightning (FighterSim "fulmine", its rage's blow from afar, in turn with the step): its
## hand crackles, then a stream to the nearest knight in front for "active": he stands shaking and
## loses ZAP_DPS a second; his guard turned to it takes it on his stamina; a dodge as it starts misses it.
func _zap_fight(knight_x := 500.0) -> Array:
	var r := _cornuto_fight(knight_x, 900.0, "testimone")
	var m: FighterSim = r[2]
	m.ranged_alt = Monsters.info("testimone")["rage"]["ranged"]
	m.alt_next = true
	return r


func _test_zap() -> void:
	print("the witness's lightning")
	var r := _zap_fight()
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var windup := float(m.ranged_alt["windup"])
	var active := float(m.ranged_alt["active"])
	var hp := k.hp
	_roots(m, 1)
	var ev := _run(sim, windup - 0.05)
	_check(m.attack == "fulmine" and _types(ev).has("zap_warn") and k.hp == hp, "its hand crackles first, nothing yet")
	ev = _run(sim, 0.3)
	_check(_types(ev).has("zap_start") and k.state == FighterSim.State.HIT, "the stream reaches him: he stands shaking")
	ev = _run(sim, active)
	var lost := hp - k.hp
	var want := FighterSim.ZAP_DPS * m.power * active
	_check(absf(lost - want) < 1.5 and _types(ev).has("zap_end"), "%.1f lost over the stream (%.1f)" % [lost, want])
	_run(sim, 1.0)
	_roots(m, 2)
	_run(sim, 0.1)
	_check(m.attack == "passo", "the next blow from afar is the step, in turn")
	# Behind his guard, facing it: his stamina takes it.
	r = _zap_fight()
	sim = r[0]
	k = r[1]
	m = r[2]
	hp = k.hp
	var sta := k.stamina
	_in(k, 0, true, false, 0, 0)
	_roots(m, 1)
	ev = _run(sim, windup + active + 0.1)
	_check(k.hp == hp and k.stamina < sta - 10.0 and _types(ev).has("zap_guard"),
		"his guard takes it: no life lost, %.0f stamina" % (sta - k.stamina))
	# A dodge as it starts: missed altogether.
	r = _zap_fight()
	sim = r[0]
	k = r[1]
	m = r[2]
	hp = k.hp
	_roots(m, 1)
	_run(sim, windup - 0.1)
	_in(k, 0, false, false, 0, 1)
	ev = _run(sim, active + 0.3)
	var start: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "zap_start")
	_check(k.hp == hp and start.size() == 1 and bool(start[0]["miss"]), "dodged as it starts: it misses him")
	# Out of its reach: nothing.
	r = _zap_fight()
	sim = r[0]
	k = r[1]
	m = r[2]
	m.x = ArenaSim.ARENA_MAX
	k.x = ArenaSim.ARENA_MIN   # the floor's two ends: 1000 apart
	hp = k.hp
	_roots(m, 1)
	_run(sim, windup + active)
	_check(k.hp == hp, "out of its reach (%.0f away), nothing" % absf(m.x - k.x))


## The slime's clod (FighterSim "zolla"): it lands where he stood when it took aim, through a guard;
## stepping away after the cue, or a dodge as it lands, saves him; hit, he slips; hit or miss, a
## puddle stays there MUD_LIFE seconds, and stepping into it he slips.
func _slime_fight(knight_x: float, monster_x := 1000.0) -> Array:
	var r := _cornuto_fight(knight_x, monster_x, "melmoide")
	(r[1] as FighterSim).z = 80.0
	(r[2] as FighterSim).z = 80.0
	return r


## Throws (n) and runs until the clod has landed: the events.
func _throw_clod(sim: ArenaSim, m: FighterSim, k: FighterSim, on_aim := Callable(), on_step := Callable()) -> Array:
	_roots(m, 1)
	var ev := []
	var aimed := false
	for i in int((float(m.ranged["windup"]) + float(m.ranged["active"]) + FighterSim.MUD_FLIGHT + 0.1) / DT):
		if on_step.is_valid():
			on_step.call()
		ev.append_array(sim.step(DT))
		if not aimed and _types(ev).has("mud_aim"):
			aimed = true
			if on_aim.is_valid():
				on_aim.call()
	return ev


## The slime through its puddles (FighterSim "pozza"): a puddle near a knight who keeps away.
func _pool_fight(stay_in: bool) -> Array:
	var r := _slime_fight(300.0, 1000.0)
	var sim: ArenaSim = r[0]
	var m: FighterSim = r[2]
	m.ranged_alt = Monsters.info("melmoide")["ranged_alt"]
	var at := Vector2(r[1].x + (0.0 if stay_in else 40.0), r[1].z)
	sim.puddles.append({"x": at.x, "z": at.y, "until": sim.time + FighterSim.MUD_LIFE})
	(r[1] as FighterSim).in_mud = true   # standing in it already: he does not slip as it is laid
	sim.step(DT)
	return r + [at]


func _test_pool() -> void:
	print("the slime through its puddles")
	var r := _pool_fight(true)
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var pool: Vector2 = r[3]
	_check(m.pool_ready, "a puddle near the knight, far from it: it could go through it")
	_roots(m, 1)
	sim.step(DT)
	_check(m.attack == "zolla", "asked for its blow from afar alone, it still throws its clod")
	r = _pool_fight(true)
	sim = r[0]
	k = r[1]
	m = r[2]
	pool = r[3]
	var from := Vector2(m.x, m.z)
	m.pool_press = true
	_roots(m, 1)
	var ev := _run(sim, 0.1)
	_check(m.attack == "pozza", "asked for the puddles, it sinks into the mud")
	_check(_types(ev).has("mud_land") and sim.puddles.size() == 2, "...leaving a puddle where it stood")
	ev = _run(sim, FighterSim.POOL_SINK)
	_check(m.vanished() and not m.can_be_hit(), "melted down, it is gone: nothing touches it")
	_check(_types(ev).has("pool_warn"), "the puddle near him bubbles: the cue")
	var hp0 := k.hp
	ev = _run(sim, float(m.ranged_alt["windup"]) - FighterSim.POOL_SINK + 0.1)
	var types := _types(ev)
	_check(types.has("pool_rise") and Vector2(m.x, m.z).distance_to(from) > 300.0 and absf(m.x - pool.x) <= FighterSim.MUD_RX * 1.5,
		"it rises out of that puddle, at its edge (pushed off him a little) (%.0f from it)" % absf(m.x - pool.x))
	_check(types.has("slipped") and k.state == FighterSim.State.SLIPPED, "standing in it, he slips")
	_check(sim.puddles.size() == 1, "the puddle it rose from is gone (the one it left stays)")
	_check(m.attack == "fendente" and m.state == FighterSim.State.WINDUP, "it draws its blow at once")
	ev = _run(sim, 1.5)
	_check(k.hp < hp0, "down in the mud beside it, its blow gets him (hp %.0f of %.0f)" % [k.hp, hp0])
	# Out of the bubbling puddle: up it comes, but he is not there.
	r = _pool_fight(true)
	sim = r[0]
	k = r[1]
	m = r[2]
	m.pool_press = true
	_roots(m, 1)
	_run(sim, FighterSim.POOL_SINK + 0.05)
	_in(k, -1.0, false, false, 0, 1)   # a dodge out of it: walking out from its middle takes too long
	ev = _run(sim, float(m.ranged_alt["windup"]) - FighterSim.POOL_SINK + 0.1)
	_check(_types(ev).has("pool_rise") and not _types(ev).has("slipped"), "dodging out of it after the cue, he does not slip")
	_in(k, 0, false, false, 0, 0)


func _test_mud() -> void:
	print("the slime's clod")
	var r := _slime_fight(300.0)
	var sim: ArenaSim = r[0]
	var k: FighterSim = r[1]
	var m: FighterSim = r[2]
	var stamina := m.stamina
	var hp0 := k.hp
	var stood := Vector2(k.x, k.z)
	_in(k, 0, true, false, 0, 0)   # the guard up: it does not help
	var ev := _throw_clod(sim, m, k)
	var types := _types(ev)
	_check(m.stamina < stamina, "it throws its clod (it costs it breath)")
	_check(types.find("mud_aim") >= 0 and types.find("mud_aim") < types.find("mud_throw") and types.find("mud_throw") < types.find("mud_land"),
		"it takes aim, throws, the clod lands")
	var aim: Dictionary = ev[types.find("mud_aim")]
	_check(Vector2(float(aim["x"]), float(aim["z"])).distance_to(stood) < 1.0, "where he stood when it took aim")
	_check(types.has("mudded") and k.state == FighterSim.State.SLIPPED and k.hp < hp0,
		"far off and behind his guard, it gets him: he slips (hp %.0f of %.0f)" % [k.hp, hp0])
	_check(sim.puddles.size() == 1 and ArenaSim.in_splash(float(sim.puddles[0]["x"]), float(sim.puddles[0]["z"]), k.x, k.z),
		"a puddle where it landed, under him")
	_in(k, 0, false, false, 0, 0)
	ev = _run(sim, FighterSim.SLIP_TIME + 1.0)
	_check(k.state == FighterSim.State.IDLE and not _types(ev).has("slipped"), "he gets up, and standing in it he does not slip again")
	# Out of it and back in: he slips.
	_in(k, -1.0, false, false, 0, 0)
	_run(sim, 1.0)
	_check(not ArenaSim.in_splash(float(sim.puddles[0]["x"]), float(sim.puddles[0]["z"]), k.x, k.z), "he walks out of it")
	_in(k, 1.0, false, false, 0, 0)
	ev = _run(sim, 1.0)
	_check(_types(ev).has("slipped") and k.state == FighterSim.State.SLIPPED, "walking back into it, he slips")
	_check(not _types(ev).has("mudded") and k.hp == hp0 - float(FighterSim.ATTACKS["zolla"]["damage"]) * m.power,
		"slipping in a puddle does not hurt him")
	_in(k, 0, false, false, 0, 0)
	_run(sim, FighterSim.MUD_LIFE)
	_check(sim.puddles.is_empty(), "the puddle dries up after %.0f s" % FighterSim.MUD_LIFE)
	# Away after the cue: it misses him, the puddle is where he stood.
	r = _slime_fight(300.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	stood = Vector2(k.x, k.z)
	var kk := k
	ev = _throw_clod(sim, m, k, func() -> void: _in(kk, 0, false, false, 0, 0, 1.0))
	_check(not _types(ev).has("mudded") and k.state != FighterSim.State.SLIPPED and sim.puddles.size() == 1
		and Vector2(float(sim.puddles[0]["x"]), float(sim.puddles[0]["z"])).distance_to(stood) < 1.0,
		"stepping away after the cue, it misses him: the puddle is where he stood")
	# A dodge as it lands saves him.
	r = _slime_fight(300.0)
	sim = r[0]
	k = r[1]
	m = r[2]
	kk = k
	var mm := m
	var dodged := [false]
	ev = _throw_clod(sim, m, k, Callable(), func() -> void:
		var lands := INF
		if mm.attack == "zolla" and mm.state == FighterSim.State.WINDUP:
			lands = float(mm.ranged["windup"]) - mm.state_t + FighterSim.MUD_FLIGHT
		elif not sim.clods.is_empty():
			lands = FighterSim.MUD_FLIGHT - float(sim.clods[0]["t"])
		if not dodged[0] and lands <= 0.08:
			_in(kk, 0, false, false, 0, 1, 1.0)   # a dodge across
			dodged[0] = true)
	_check(_types(ev).has("dodge") and not _types(ev).has("mudded") and k.state != FighterSim.State.SLIPPED,
		"a dodge as it lands saves him")
	# Its brain: the clod for the knight who keeps away, none for the one who fights it.
	for keep_away: bool in [true, false]:
		r = _slime_fight(300.0 if keep_away else 780.0, 1000.0)
		sim = r[0]
		k = r[1]
		m = r[2]
		var brain := BotBrain.new()
		brain.profile = Monsters.info("melmoide")
		brain._rng.seed = 7
		var a := 0
		var s := 0
		var shot := 0.0
		for i in int(8.0 / DT):
			var frame := {}
			for f: FighterSim in [k, m]:
				frame[f.id] = {"id": f.id, "x": f.x, "z": f.z, "state": f.state, "state_t": f.state_t, "kind": f.kind,
					"attack": f.attack, "hp": f.hp, "max_hp": f.max_hp, "stamina": f.stamina, "slow": f.slow}
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			a += int(cmd["attack"])
			s += int(cmd["special"])
			m.apply_input(cmd["move"].x, cmd["move"].y, cmd["block"], cmd["held"], a, 0, 0, s)
			if keep_away:
				k.apply_input(-1.0, 0, false, false, 0, 0)
			k.hp = k.max_hp
			sim.step(DT)
			if m.attack == "zolla" and shot == 0.0:
				shot = float(i) * DT
		if keep_away:
			_check(shot > 0.0, "it throws its clod at a knight who keeps away (after %.1f s)" % shot)
		else:
			_check(shot == 0.0, "none for a knight who stands and fights it")

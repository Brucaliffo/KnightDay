extends SceneTree
## How many of a knight's blows land, every weapon against every monster, arena only, headless:
##   godot --headless --path . -s tests/misura_colpi.gd [-- passivo|vivo]
## passivo: the monster stands still; the knight walks into it at a few depths off its line and
##   swings a three-blow chain. Every blow should land: a miss here is a miss the player sees.
## vivo: the monster fights back (bot_brain.gd); the knight walks in and swings when he is as
##   close as a player would think enough (touching the monster's drawn body). Prints how each
##   blow ended: hit, blocked, dodged or in the air (whiff), and the whiffs' gap/depth apart.
##   A number after vivo: the gap at which he swings (30 by default; 60 is a player swinging early).

const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const BotBrain = preload("res://scripts/bot_brain.gd")
const Monsters = preload("res://scripts/monsters.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Game = preload("res://scripts/game.gd")

const DT := 1.0 / 60.0
const WEAPONS := ["spada", "ascia", "mazza", "spadone"]
const DEPTHS := [0.0, 20.0, 40.0, 60.0]

var swing_gap := 30.0   # vivo: the knight swings when this close to the monster's body (a number after "vivo")


func _init() -> void:
	var mode := "passivo"
	for a: String in OS.get_cmdline_user_args():
		if a.is_valid_float():
			swing_gap = float(a)
		else:
			mode = a
	var kinds: Array = Monsters.TYPES.keys().filter(func(k: String) -> bool: return Monsters.has_art(k))
	var total_bad := 0
	for kind: String in kinds:
		var line := "%-17s" % kind
		for w: String in WEAPONS:
			var r := _passive(kind, w) if mode == "passivo" else _live(kind, w)
			line += "  %s %s" % [w, r[0]]
			total_bad += int(r[1])
		print(line)
	print("colpi a vuoto: %d" % total_bad)
	quit()


func _knight(sim: ArenaSim, weapon: String) -> FighterSim:
	var k := sim.add_fighter(1, "K")
	var inv := {"weapon": weapon, "shield": "" if weapon == "spadone" else "scudo", "armour": ""}
	var gs := WorldSim.gear_stats(inv)
	k.max_hp = 1000.0
	k.hp = k.max_hp
	k.power = 0.01   # the monster must not die: only whether a blow touches counts
	k.slow = float(gs["slow"]); k.cost_mult = float(gs["cost_mult"]); k.reach_bonus = float(gs["reach_bonus"])
	k.weapon = weapon
	k.max_stamina = 10000.0
	k.stamina = k.max_stamina
	return k


func _monster(sim: ArenaSim, kind: String) -> FighterSim:
	var m := sim.add_fighter(-1000, kind)
	m.kind = kind
	var prof := Monsters.info(kind)
	m.max_hp = 100000.0; m.hp = m.max_hp
	m.power = Monsters.power_of(Monsters.stat(kind, Monsters.DMG)) * 0.0001
	m.max_stamina = Monsters.stamina_of(Monsters.stat(kind, Monsters.STA)); m.stamina = m.max_stamina
	m.regen = m.max_stamina / 100.0
	m.speed_mult = float(prof.get("speed", 1.0)); m.slow = float(prof.get("slow", 1.0))
	m.body = Monsters.body(kind); m.reach_bonus = float(prof.get("reach", 0.0))
	return m


## Standing monster: walk in (stop when pushed back), then chain three blows. "landed/swung" per depth.
func _passive(kind: String, weapon: String) -> Array:
	var out := ""
	var bad := 0
	for dz: float in DEPTHS:
		var sim := ArenaSim.new()
		sim.single_round = true
		var k := _knight(sim, weapon)
		var m := _monster(sim, kind)
		k.x = 500.0; k.z = 150.0
		m.x = 500.0 + 36.0 + m.body + 120.0; m.z = 150.0 + dz
		var seq := 0
		var swings := 0
		var landed := 0
		var prev := k.state
		var t := 0.0
		while t < 3.0:
			var walking := t < 1.2
			if not walking and t > 1.3 and seq < 3 and fmod(t - 1.3, 0.3) < DT:
				seq += 1
			k.apply_input(1.0 if walking else 0.0, 0.0, false, false, seq, 0)
			m.apply_input(0.0, 0.0, false, false, 0, 0)
			for e: Dictionary in sim.step(DT):
				if int(e.get("attacker", 0)) == 1 and e["type"] in ["hit", "kill", "downed", "block", "dodge", "guard_break", "parry"]:
					landed += 1
			if prev != FighterSim.State.ACTIVE and k.state == FighterSim.State.ACTIVE:
				swings += 1
			prev = k.state
			t += DT
		bad += swings - landed
		out += "%d/%d " % [landed, swings]
	return [out.strip_edges(), bad]


## A monster that fights back: the knight steps in until he touches its drawn body and swings.
func _live(kind: String, weapon: String) -> Array:
	var res := {"hit": 0, "block": 0, "dodge": 0, "aria": 0}
	var far: Array = []
	for round_i in 6:
		var sim := ArenaSim.new()
		sim.single_round = true
		var k := _knight(sim, weapon)
		var m := _monster(sim, kind)
		k.x = Game.LAIR_KNIGHT.x; k.z = Game.LAIR_KNIGHT.y + (round_i % 3 - 1) * 30.0
		m.x = k.x + FighterSim.BODY_RADIUS + m.body + Game.START_GAP; m.z = Game.MONSTER_Z[0]
		m.facing = -1
		var brain := BotBrain.new()
		brain.profile = Monsters.info(kind)
		brain.seed_rng(round_i) if brain.has_method("seed_rng") else null
		var ma := 0
		var md := 0
		var seq := 0
		var prev := k.state
		var swing_landed := false
		var swing_dx := 0.0
		var t := 0.0
		while t < 25.0 and m.is_alive():
			var frame := {}
			for arr: Array in sim.snapshot():
				frame[int(arr[0])] = Game._fields(arr)
			var cmd: Dictionary = brain.think(m.id, frame, DT)
			if cmd["attack"]: ma += 1
			if cmd["dodge"]: md += 1
			var mv: Vector2 = cmd["move"]
			m.apply_input(mv.x, mv.y, cmd["block"], cmd["held"], ma, md)
			# The player: towards it (in depth too), and a blow when the bodies touch on screen.
			var dx := m.x - k.x
			var dz := m.z - k.z
			var close := absf(dx) <= FighterSim.BODY_RADIUS + m.body + swing_gap and absf(dz) < 40.0
			var idle := k.state == FighterSim.State.IDLE
			if close and idle:
				seq += 1
			var go := Vector2(signf(dx) if not close else 0.0, clampf(dz / 30.0, -1.0, 1.0))
			k.apply_input(go.x if idle else 0.0, go.y, false, false, seq, 0)
			var before := k.state
			if before == FighterSim.State.WINDUP and prev != FighterSim.State.WINDUP:
				swing_landed = false
			for e: Dictionary in sim.step(DT):
				if int(e.get("attacker", 0)) == 1:
					match str(e["type"]):
						"hit", "kill", "downed":
							res["hit"] += 1; swing_landed = true
						"block", "guard_break", "parry":
							res["block"] += 1; swing_landed = true
						"dodge":
							res["dodge"] += 1; swing_landed = true
			if prev != FighterSim.State.ACTIVE and k.state == FighterSim.State.ACTIVE:
				swing_dx = absf(m.x - k.x) - FighterSim.BODY_RADIUS - m.body
			if k.state == FighterSim.State.ACTIVE and OS.get_environment("DEBUG_COLPI") != "":
				print("  %s t%.2f %s dx %.0f reach %.0f dz %.0f band %.0f facing %d mstate %d hitbl %s" % [kind, t, k.attack, m.x - k.x,
					k.reach_on(k.attack, m), m.z - k.z, FighterSim.depth_band(), k.facing, m.state, m.can_be_hit()])
			if prev == FighterSim.State.ACTIVE and k.state != FighterSim.State.ACTIVE and not swing_landed:
				res["aria"] += 1
				far.append("%d/%d" % [roundi(swing_dx), roundi(absf(m.z - k.z))])
			prev = k.state
			t += DT
	var s := "%d colpiti %d parati %d schivati %d a vuoto" % [res["hit"], res["block"], res["dodge"], res["aria"]]
	if not far.is_empty():
		s += " (" + ", ".join(far.slice(0, 6)) + ")"
	return [s + "\n                 ", res["aria"]]

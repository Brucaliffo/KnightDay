extends RefCounted
## A simple client-side bot that produces the same inputs a player would.
## Used for headless network tests and for practising alone. Uses the whole moveset:
## thrust from range, shield bash against a blocker, combos, charged blows, and it
## sidesteps a charged blow instead of trying to block it.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

## Monster tactics: how far out of reach it circles, how long it sizes the knight up.
const PROBE_GAP := 45.0
const PROBE_TIME := Vector2(0.3, 0.9)
const RETREAT_TIME := Vector2(0.25, 0.5)

## Its blow from afar (monsters.gd "ranged", _ranged): when the knight has kept this far past its
## reach for FAR_TIME, or backs off this far within STRUCK_TIME of hitting it (hit and run).
const FAR_GAP := 120.0
const FAR_TIME := 1.5
const RUN_GAP := 60.0
const STRUCK_TIME := 3.0
const FIRST_RANGED := 3.0    # not in the first seconds of the fight
const RAGE_RANGED := 0.7     # under half its life, its pause between them times this
const POOL_CD := 0.8         # the slime's trips through its puddles: this share of that pause
const POOL_FAR_TIME := 0.6   # ...once the knight has kept out of its reach (FAR_GAP) this long
const POOL_AFTER_SLIP := 1.2 # ...and not this soon after he was down in its mud (it walks up to strike him)

## A blow is started well inside its depth band: the knight keeps moving while it winds up.
const AIM := 0.5
## Closer than this along x (share of both half-widths) he is beside us, not in front.
const BESIDE := 0.7

var _attack_cd: float = 0.5
var _reaction: String = ""
var _hold_t: float = 0.0        # > 0 while charging a heavy blow
var _combo_left: int = 0
var _rng := RandomNumberGenerator.new()
## A monster's tactic (knights fight the old way): "probe" circles just out of reach, "commit"
## steps in to strike, "retreat" backs off after a blow.
var _plan: String = "probe"
var _plan_t: float = 0.0
var _strafe: float = 1.0
var back_z: float = ArenaSim.Z_MIN   # the floor's back edge in this painting (ArenaSim.back_z)
var floor_x := Vector2(ArenaSim.ARENA_MIN, ArenaSim.ARENA_MAX)   # its ends along x (wider seen from further back)
var _open_seen := false   # this opening was already weighed
## A monster's moveset (scripts/monsters.gd TYPES entry); empty = a knight, uses everything.
var profile: Dictionary = {}
var level: Dictionary = Difficulty.of(Difficulty.DEFAULT)   # how hard it fights (difficulty.gd)
var _late_guard := false   # this block waits for the last moment: a parry
## The knight's habits (_read): the blow he opened with last, how many times in a row, and his
## state a moment ago (to see a new opening start).
var _o_id := 0
var _o_prev := -1
var _last_open := ""
var _same_open := 0
var _far_t := 0.0                 # how long the knight has kept out of its reach (FAR_GAP)
var _struck_t := INF              # since the knight last hit it
var _my_hp := -1.0
var _ranged_cd := FIRST_RANGED
var _pool_cd := FIRST_RANGED   # the slime: its time to the next trip through its puddles
var _since_slip := INF         # ...and since the knight was last down in its mud


func _can(attack: String) -> bool:
	return profile.is_empty() or (profile["attacks"] as Array).has(attack)


func _defence() -> String:
	return "any" if profile.is_empty() else str(profile["defence"])


func _init() -> void:
	_rng.randomize()
	_plan_t = _rng.randf_range(PROBE_TIME.x, PROBE_TIME.y)   # first it sizes the knight up


func think(my_id: int, frame: Dictionary, delta: float) -> Dictionary:
	# parry: this guard is meant as a perfect parry (FighterSim.parry_ok); any other is a plain block.
	# special: its blow from afar (FighterSim.ranged).
	var cmd := {"move": Vector2.ZERO, "block": false, "held": false, "attack": false, "dodge": false, "parry": false,
		"special": false}
	if not frame.has(my_id):
		return cmd
	var me: Dictionary = frame[my_id]
	var my_state := int(me["state"])
	if my_state == FighterSim.State.DEAD or my_state == FighterSim.State.DOWNED \
			or my_state == FighterSim.State.EXECUTED or my_state == FighterSim.State.EXECUTING:
		_hold_t = 0.0
		_combo_left = 0
		return cmd

	var finishes := Monsters.finishes(str(me.get("kind", "")))
	var other: Dictionary = {}
	var best := INF
	for id: int in frame:
		var f: Dictionary = frame[id]
		var fs := int(f["state"])
		if id == my_id or fs == FighterSim.State.DEAD or fs == FighterSim.State.EXECUTED:
			continue
		if fs == FighterSim.State.DOWNED and not finishes:
			continue   # nothing more to do to him: he falls by himself
		if not str(me.get("kind", "")).is_empty() and not str(f.get("kind", "")).is_empty():
			continue   # fellow monster
		var d := Vector2(float(f["x"]) - float(me["x"]), (float(f["z"]) - float(me["z"])) * 2.0).length()
		if d < best:
			best = d
			other = f
	if other.is_empty():
		return cmd
	if bool(profile.get("fixed", false)):
		return _fixed_tactics(cmd, me, other, delta)

	var dx := float(other["x"]) - float(me["x"])
	var dz := float(other["z"]) - float(me["z"])
	# Distances are compared as if both were knights: bigger bodies reach further.
	var my_kind := str(me.get("kind", ""))
	var other_kind := str(other.get("kind", ""))
	var my_body := Monsters.body(my_kind) if not my_kind.is_empty() else FighterSim.BODY_RADIUS
	var other_body := Monsters.body(other_kind) if not other_kind.is_empty() else FighterSim.BODY_RADIUS
	var contact := my_body + other_body
	var size_extra := contact - FighterSim.BODY_RADIUS * 2.0
	var dist := maxf(absf(dx) - size_extra, 0.0)
	if my_kind.is_empty() and other_kind.is_empty():
		# Two knights keep a guard's length between them, and their blows carry it too.
		dist = maxf(dist - FighterSim.KNIGHT_SPACE, 0.0)
	# A monster's own blows reach as far as its art (monsters.gd "hit"): its attack distances are
	# counted from there (reach_gap), its sizing-up stays out of the knight's reach (dist).
	var reach_gap := 0.0
	if not my_kind.is_empty():
		reach_gap = Monsters.hit_reach(my_kind, "fendente", FighterSim.REACH + my_body - FighterSim.BODY_RADIUS) \
			- (FighterSim.REACH + my_body - FighterSim.BODY_RADIUS)
	var dir := signf(dx)
	var band := FighterSim.depth_band()
	var aligned := absf(dz) < band * AIM
	# Straight above or below him, walking at him only pushes: step out to a side to come round.
	var round_x := 0.0
	if absf(dz) > 8.0 and absf(dx) < contact * BESIDE:
		round_x = -dir if absf(dx) > 4.0 else 1.0
		var to_x := float(me["x"]) + round_x * 40.0
		if to_x < floor_x.x or to_x > floor_x.y:
			round_x = -round_x
	var o_state := int(other["state"])
	var o_attack: String = other.get("attack", "")
	_read(other, o_state, o_attack)
	_attack_cd -= delta

	# Someone is on his knees: walk up and finish him.
	if o_state == FighterSim.State.DOWNED:
		_hold_t = 0.0
		_combo_left = 0
		var mv := Vector2(dir if dist > FighterSim.EXEC_RANGE - 30.0 else round_x, signf(dz) if absf(dz) > 10.0 else 0.0)
		cmd["move"] = mv
		if dist <= FighterSim.EXEC_RANGE - 10.0 and absf(dz) < FighterSim.EXEC_DEPTH - 10.0 \
				and my_state == FighterSim.State.IDLE and _attack_cd <= 0.0:
			cmd["attack"] = true
			_attack_cd = 0.4
		return cmd

	# A fellow monster already stands between us and the knight: go round him and take
	# the knight from the other side (or wait a step back if the knight's back is to a wall).
	if not profile.is_empty() and _hold_t <= 0.0:
		var flank := _flank(me, other, frame)
		if flank != Vector2.INF:
			cmd["move"] = flank
			return cmd

	# Keep holding a charge until it is ready.
	if _hold_t > 0.0:
		_hold_t -= delta
		cmd["held"] = true
		if absf(dz) > 6.0:
			cmd["move"] = Vector2(0.0, signf(dz))
		return cmd

	# Chain the next cut during our own recovery.
	if my_state == FighterSim.State.RECOVER and _combo_left > 0 and float(me["state_t"]) > 0.07:
		_combo_left -= 1
		cmd["attack"] = true
		return cmd

	# React to a threat.
	var threat := (o_state == FighterSim.State.WINDUP or o_state == FighterSim.State.CHARGE) \
		and dist < 170.0 and absf(dz) < band
	if threat:
		if _reaction.is_empty():
			var heavy := o_state == FighterSim.State.CHARGE or o_attack == "pesante"
			var r := _rng.randf()
			var none := float(level["none"])
			# A blow it has read (the same opening again and again) it meets for sure, and a
			# guard against it is a perfect parry; any other is a roll, and never a parry.
			var read := _same_open >= int(level.get("learn", 3))
			if read and not heavy and o_attack != "spallata":
				_reaction = "block"
			elif read or heavy or o_attack == "spallata":
				_reaction = "dodge" if read or r >= none else "none"
			elif r < none:
				_reaction = "none"
			else:
				_reaction = "block" if (r - none) / (1.0 - none) < 0.67 else "dodge"
			_late_guard = read
			# A monster only does what its clips show.
			var def := _defence()
			if def == "":
				_reaction = "none"
			elif def == "block" and _reaction == "dodge":
				_reaction = "none" if heavy else "block"
			elif def == "dodge" and _reaction == "block":
				_reaction = "dodge"
			if _reaction == "dodge":
				cmd["dodge"] = true
				# Sidestep out of the opponent's depth lane, the classic brawler escape.
				cmd["move"] = Vector2(0.0, -signf(dz) if dz != 0.0 else 1.0)
				return cmd
		if _reaction == "block" and not (_late_guard and _too_early(other, o_state, o_attack)):
			cmd["block"] = true
			cmd["parry"] = _late_guard
	else:
		_reaction = ""

	if not profile.is_empty():
		return _monster_tactics(cmd, me, other, dist, dir, dz, round_x, aligned, delta, reach_gap)

	var mv := Vector2.ZERO
	if dist > FighterSim.REACH - 20.0:
		mv.x = dir
	elif round_x != 0.0:
		mv.x = round_x
	elif dist < 55.0:
		mv.x = -dir * 0.5
	if absf(dz) > 8.0:
		mv.y = signf(dz)
	cmd["move"] = mv

	var can_act: bool = my_state == FighterSim.State.IDLE and _attack_cd <= 0.0 and not cmd["block"] and aligned
	if not can_act:
		return cmd

	var thrust_range: float = FighterSim.ATTACKS["affondo"]["reach"]
	if o_state == FighterSim.State.BLOCK and dist < 90.0 and _rng.randf() < 0.7 and _can("spallata"):
		cmd["block"] = true                       # block + attack = shield bash
		cmd["attack"] = true
	elif dist > FighterSim.REACH and dist < thrust_range - 10.0 and _can("affondo"):
		cmd["move"] = Vector2(dir, 0.0)           # forward + attack = thrust
		cmd["attack"] = true
	elif dist <= FighterSim.REACH - 5.0:
		cmd["attack"] = true
		if _rng.randf() < 0.2 and bool(profile.get("heavy", true)):
			_hold_t = _charge_hold()              # keep holding: charged blow
			cmd["held"] = true
		else:
			_combo_left = _chain()
	if cmd["attack"]:
		_attack_cd = _rng.randf_range(0.6, 1.4) * float(level["pace"])
	return cmd


## Where to walk to get round a fellow monster that is closer to the target on our side;
## Vector2.INF when nobody is in the way.
func _flank(me: Dictionary, target: Dictionary, frame: Dictionary) -> Vector2:
	var mx := float(me["x"])
	var mz := float(me["z"])
	var tx := float(target["x"])
	var tz := float(target["z"])
	var my_side := signf(mx - tx)
	var blocker: Dictionary = {}
	for id: int in frame:
		var f: Dictionary = frame[id]
		if f == me or str(f.get("kind", "")).is_empty():
			continue
		var fs := int(f["state"])
		if fs == FighterSim.State.DEAD:
			continue
		var fx := float(f["x"])
		if signf(fx - tx) == my_side and absf(fx - tx) < absf(mx - tx):
			blocker = f
	if blocker.is_empty():
		return Vector2.INF
	var goal_x := tx - my_side * 150.0
	if goal_x < floor_x.x + 40.0 or goal_x > floor_x.y - 40.0:
		# No room behind the knight: keep a step back, ready to take over.
		var keep := tx + my_side * 260.0
		return Vector2(signf(keep - mx) if absf(keep - mx) > 20.0 else 0.0, 0.0)
	# Walk past in the depth lane away from the blocker, then cross behind the knight.
	var lane := back_z + 10.0 if float(blocker["z"]) > tz else ArenaSim.Z_MAX - 10.0
	var mv := Vector2(signf(goal_x - mx), 0.0)
	if absf(mz - lane) > 8.0 and absf(mx - tx) > 60.0:
		mv.y = signf(lane - mz)
	elif absf(mx - goal_x) < 30.0:
		mv = Vector2(0.0, signf(tz - mz) if absf(tz - mz) > 8.0 else 0.0)
	return mv


## Long enough to come out of the wind-up and charge past CHARGE_MIN (slow monsters wind up longer:
## a fixed 0.9 s let go before the charge counted, and the heavy blow never came).
func _charge_hold() -> float:
	var windup := float(FighterSim.ATTACKS["fendente"]["windup"]) * float(profile.get("slow", 1.0))
	return windup + FighterSim.CHARGE_MIN + 0.15


## 0.45 for a first-level monster (8 stat points), 0.7 at the second (12), 1 at the third (18),
## moved by the difficulty.
func _skill() -> float:
	var pts := 0
	for v in profile.get("stats", [2, 2, 2, 2]):
		pts += int(v)
	return clampf(0.45 + (pts - 8) * 0.0625 + float(level["skill"]), 0.1, 1.0)


## Keeps count of how the knight opens: the same blow started from rest (not chained) again and
## again is a habit a monster reads (difficulty "learn"). Another blow, or another knight, starts over.
func _read(other: Dictionary, o_state: int, o_attack: String) -> void:
	var oid := int(other.get("id", 0))
	if oid != _o_id:
		_o_id = oid
		_o_prev = -1
		_last_open = ""
		_same_open = 0
	var drawing := o_state == FighterSim.State.WINDUP or o_state == FighterSim.State.CHARGE
	var busy := _o_prev == FighterSim.State.WINDUP or _o_prev == FighterSim.State.CHARGE \
		or _o_prev == FighterSim.State.ACTIVE or _o_prev == FighterSim.State.RECOVER
	if drawing and _o_prev != -1 and not busy and not o_attack.is_empty():
		_same_open = _same_open + 1 if o_attack == _last_open else 1
		_last_open = o_attack
	_o_prev = o_state


## A guard meant as a parry stays down until the blow is about to land (inside the parry window).
func _too_early(other: Dictionary, o_state: int, o_attack: String) -> bool:
	if o_state != FighterSim.State.WINDUP or o_attack.is_empty():
		return false
	var slow := float(other.get("slow", Monsters.info(str(other.get("kind", ""))).get("slow", 1.0)))
	var left := float(FighterSim.timing(o_attack, slow)["windup"]) - float(other["state_t"])
	return left > FighterSim.PARRY_WINDOW * 0.6


## How many more cuts to chain: a random number up to the profile's longest, or (harder bots) the longest.
func _chain() -> int:
	var most := int(profile.get("combo", 2))
	return most if _rng.randf() < float(level["combo"]) else _rng.randi_range(0, most)


func _new_plan(plan: String, span: Vector2) -> void:
	_plan = plan
	_plan_t = _rng.randf_range(span.x, span.y)
	if plan == "probe" and _rng.randf() < 0.5:
		_strafe = -_strafe


## A monster sizes the knight up instead of walking straight in: it circles just out of reach,
## steps in to strike, backs off; it punishes a missed blow, answers a raised guard with the
## unblockable charged blow, and grows careful when hurt.
func _monster_tactics(cmd: Dictionary, me: Dictionary, other: Dictionary, dist: float, dir: float,
		dz: float, round_x: float, aligned: bool, delta: float, reach_gap: float = 0.0) -> Dictionary:
	var hit_dist := maxf(dist - reach_gap, 0.0)   # how far from landing its own blow
	# Its strong blow has its own reach (shorter or longer than the cut): only from where it lands.
	var kind := str(me.get("kind", ""))
	var heavy_reach := float(FighterSim.ATTACKS["pesante"]["reach"])
	var heavy_base := heavy_reach + Monsters.body(kind) - FighterSim.BODY_RADIUS
	var heavy_dist := maxf(dist - (Monsters.hit_reach(kind, "pesante", heavy_base) - heavy_base), 0.0)
	var can_heavy := bool(profile.get("heavy", true)) and float(me.get("stamina", 0.0)) >= FighterSim.CHARGE_COST
	# Against a raised guard it closes in to where its strong blow lands.
	var want_heavy := can_heavy and int(other["state"]) == FighterSim.State.BLOCK
	var my_state := int(me["state"])
	var o_state := int(other["state"])
	var hurt := float(me.get("hp", 100.0)) / maxf(float(me.get("max_hp", 100.0)), 1.0)
	var o_tired := float(other.get("stamina", 100.0)) < 25.0
	_plan_t -= delta
	# He is down in the mud (FighterSim.SLIPPED): it goes for him, to strike as he gets up.
	if o_state == FighterSim.State.SLIPPED and _plan != "commit":
		_plan = "commit"
		_plan_t = maxf(_plan_t, FighterSim.SLIP_TIME + 0.8)
	if _through_pool(me, other, hit_dist, delta):
		cmd["special"] = true   # FighterSim.next_ranged: "pozza", with a puddle near him
		cmd["pool"] = true
		cmd["move"] = Vector2.ZERO
		_plan = "commit"   # out of the mud beside him, then at him
		_plan_t = float(profile["ranged_alt"].get("windup", 1.5)) + 1.5
	elif _ranged(me, other, hit_dist, hurt, delta):
		cmd["special"] = true
		cmd["move"] = Vector2.ZERO
		# Then it walks up to him while the roots hold him (or he is down in its mud), and strikes.
		_plan = "commit"
		var r: Dictionary = profile["ranged"]
		_plan_t = float(r.get("windup", 1.5)) + float(r.get("recover", 1.0)) + float(r.get("hold", 1.5))
		_attack_cd = 0.0
		return cmd
	# Openings: a knight that just swung, reels or is out of breath gets it now.
	var open := o_state == FighterSim.State.RECOVER or o_state == FighterSim.State.HIT \
		or o_state == FighterSim.State.STAGGER or o_tired
	# Stronger monsters (more stat points: a higher lair) see more of them.
	if open and not _open_seen and dist < FighterSim.REACH + PROBE_GAP + 40.0 and _plan != "commit":
		_open_seen = true
		if _rng.randf() < _skill():
			_plan = "commit"
			_plan_t = 1.2
			_attack_cd = minf(_attack_cd, 0.05)
	elif not open:
		_open_seen = false
	if _plan_t <= 0.0:
		match _plan:
			"retreat":
				_new_plan("probe", PROBE_TIME * (1.6 if hurt < 0.35 else 1.0))
			"probe":
				_new_plan("commit", Vector2(2.5, 4.0))
			_:
				_new_plan("probe", PROBE_TIME)
	var mv := Vector2.ZERO
	match _plan:
		"retreat":
			mv.x = -dir
		"probe":
			# Just out of his reach, drifting up and down the depth to come at him from an angle.
			var want := FighterSim.REACH + PROBE_GAP
			if dist > want + 25.0:
				mv.x = dir
			elif dist < want - 25.0:
				mv.x = -dir
			mv.y = _strafe * 0.6
			var z := float(me["z"])
			if z <= back_z + 15.0:
				_strafe = 1.0
			elif z >= ArenaSim.Z_MAX - 15.0:
				_strafe = -1.0
		_:
			if hit_dist > FighterSim.REACH - 35.0 or (want_heavy and heavy_dist > heavy_reach - 25.0):
				mv.x = dir
			elif round_x != 0.0:
				mv.x = round_x
			if absf(dz) > 8.0:
				mv.y = signf(dz)
	if _reaction == "none":
		# Caught by a blow it does not answer: it takes it where it stands, it does not drift
		# out of it (the knight's blow would go through the air with nothing shown to say why).
		if mv.x * dir < 0.0:
			mv.x = 0.0
		if _plan != "commit":
			mv.y = 0.0
	var rkinds := [str(profile.get("ranged", {}).get("kind", "-")), str(profile.get("ranged_alt", {}).get("kind", "-"))]
	if str(me.get("attack", "")) in rkinds and my_state != FighterSim.State.IDLE:
		mv = Vector2.ZERO   # raising its roots, drawing back its clod: planted
	elif my_state == FighterSim.State.WINDUP or my_state == FighterSim.State.CHARGE:
		# Drawing the blow: keep on him, so stepping back is not enough to make it miss.
		mv = Vector2(dir if hit_dist > 30.0 else 0.0, signf(dz) if absf(dz) > 6.0 else 0.0)
	if cmd["block"]:
		mv = Vector2(-dir * 0.4, mv.y)   # under a blow: give ground behind the guard
	cmd["move"] = mv
	if _plan != "commit" or my_state != FighterSim.State.IDLE or _attack_cd > 0.0 or cmd["block"] or not aligned:
		return cmd

	# Its thrust plays the same clip as its cut: it lands no further (no stepping in to thrust).
	var thrust_range: float = FighterSim.REACH if profile.has("hit") else float(FighterSim.ATTACKS["affondo"]["reach"])
	var heavy_ok := can_heavy and heavy_dist <= heavy_reach - 10.0
	if o_state == FighterSim.State.BLOCK and heavy_ok and _rng.randf() < 0.65:
		cmd["move"] = Vector2(0.0, mv.y)           # standing still: forward + attack is the thrust
		cmd["attack"] = true                       # a raised guard: the blow it cannot stop
		cmd["held"] = true
		_hold_t = _charge_hold()
	elif hit_dist > FighterSim.REACH and hit_dist < thrust_range - 10.0 and _can("affondo") and _rng.randf() < 0.5:
		cmd["move"] = Vector2(dir, 0.0)
		cmd["attack"] = true
	elif hit_dist <= FighterSim.REACH - 20.0 and not want_heavy:   # a raised guard: it saves itself for the breaker
		cmd["move"] = Vector2(0.0, mv.y)
		cmd["attack"] = true
		if heavy_ok and _rng.randf() < 0.25:
			cmd["held"] = true
			_hold_t = _charge_hold()
		else:
			_combo_left = _chain()
	if cmd["attack"]:
		_attack_cd = _rng.randf_range(0.25, 0.7) * float(level["pace"])
		# Hit and run: quick monsters and hurt ones back off after the blow, the others press on.
		var run := 0.15 + (0.25 if hurt < 0.4 else 0.0) + 0.2 * (float(profile.get("speed", 1.0)) - 1.0)
		if _hold_t <= 0.0 and _rng.randf() < run:
			_plan = "retreat"
			_plan_t = _rng.randf_range(RETREAT_TIME.x, RETREAT_TIME.y) \
				+ float(FighterSim.ATTACKS["fendente"]["recover"]) * float(profile.get("slow", 1.0))
		else:
			_plan_t = maxf(_plan_t, 0.6)
	return cmd


## Whether to raise its blow from afar now (monsters.gd "ranged"): the knight keeps out of its reach
## (FAR_GAP for FAR_TIME), or hit it and backed off (hit and run). Never with him at hand, held, or
## down; once in a while (difficulty "ranged_cd"), more often in its rage.
func _ranged(me: Dictionary, other: Dictionary, hit_dist: float, hurt: float, delta: float) -> bool:
	if not profile.has("ranged"):
		return false
	var hp := float(me.get("hp", 0.0))
	if _my_hp >= 0.0 and hp < _my_hp - 0.5:
		_struck_t = 0.0
	_my_hp = hp
	_struck_t += delta
	_ranged_cd -= delta
	_far_t = _far_t + delta if hit_dist > FighterSim.REACH + FAR_GAP else 0.0
	var o_state := int(other["state"])
	if int(me["state"]) != FighterSim.State.IDLE or _ranged_cd > 0.0 \
			or float(me.get("stamina", 0.0)) < float(FighterSim.ATTACKS[str(profile["ranged"].get("kind", "radici"))]["cost"]) \
			or o_state == FighterSim.State.ROOTED or o_state == FighterSim.State.HAUNTED or o_state == FighterSim.State.PETRIFIED or o_state == FighterSim.State.SLIPPED or o_state == FighterSim.State.DOWNED \
			or o_state == FighterSim.State.EXECUTED or o_state == FighterSim.State.DEAD:
		return false
	var run := _struck_t < STRUCK_TIME and hit_dist > FighterSim.REACH + RUN_GAP
	if _far_t < FAR_TIME and not run:
		return false
	var cd: Array = level.get("ranged_cd", [5.0, 8.0])
	_ranged_cd = _rng.randf_range(float(cd[0]), float(cd[1])) * (RAGE_RANGED if hurt < 0.5 else 1.0)
	_far_t = 0.0
	_struck_t = INF
	return true


## The slime goes through its puddles (monsters.gd "ranged_alt" "pozza") whenever one lies near the
## knight and he keeps out of its reach (FighterSim.pool_ready, "pool" in its frame), on his feet (down in
## its mud, it walks up to him): on a pause of its own, not the one of its blows from afar.
func _through_pool(me: Dictionary, other: Dictionary, hit_dist: float, delta: float) -> bool:
	if str(profile.get("ranged_alt", {}).get("kind", "")) != "pozza":
		return false
	_pool_cd -= delta
	var o_state := int(other["state"])
	_since_slip = 0.0 if o_state == FighterSim.State.SLIPPED else _since_slip + delta
	if not bool(me.get("pool", false)) or _pool_cd > 0.0 or int(me["state"]) != FighterSim.State.IDLE \
			or hit_dist <= FighterSim.REACH + FAR_GAP or _far_t < POOL_FAR_TIME or _since_slip < POOL_AFTER_SLIP \
			or float(me.get("stamina", 0.0)) < float(FighterSim.ATTACKS["pozza"]["cost"]) \
			or o_state == FighterSim.State.ROOTED or o_state == FighterSim.State.HAUNTED or o_state == FighterSim.State.PETRIFIED \
			or o_state == FighterSim.State.SLIPPED or o_state == FighterSim.State.DOWNED or o_state == FighterSim.State.EXECUTED \
			or o_state == FighterSim.State.DEAD:
		return false
	var cd: Array = level.get("ranged_cd", [5.0, 8.0])
	_pool_cd = _rng.randf_range(float(cd[0]), float(cd[1])) * POOL_CD
	return true


## A monster too big to move (monsters.gd "fixed": the dragon): it bites whoever comes under its
## head, breathes fire on whoever stands where its flames fall ("fire"), and burns a knight left on
## his knees in front of it.
func _fixed_tactics(cmd: Dictionary, me: Dictionary, other: Dictionary, delta: float) -> Dictionary:
	_attack_cd -= delta
	var my_state := int(me["state"])
	if _hold_t > 0.0:   # drawing its breath: hold it until the fire is ready
		_hold_t -= delta
		cmd["held"] = true
		return cmd
	if my_state == FighterSim.State.RECOVER and _combo_left > 0 and float(me["state_t"]) > 0.07:
		_combo_left -= 1
		cmd["attack"] = true
		return cmd
	# A knight winding up a blow that reaches it: now and then it dodges (planted, it only pulls
	# its head back: its clip "difesa", and the dodge's i-frames). Decided once per blow.
	var o_state := int(other["state"])
	var gap := absf(float(other["x"]) - float(me["x"]))
	var reach := float(profile.get("body", FighterSim.BODY_RADIUS)) + FighterSim.REACH + 80.0
	if (o_state == FighterSim.State.WINDUP or o_state == FighterSim.State.CHARGE) and gap <= reach:
		if _reaction.is_empty():
			_reaction = "dodge" if _rng.randf() < 0.45 * (1.0 - float(level["none"])) else "none"
		if _reaction == "dodge" and my_state == FighterSim.State.IDLE:
			_reaction = "done"   # once: not again when the dodge ends and he still winds up
			cmd["dodge"] = true
			return cmd
	else:
		_reaction = ""
	if my_state != FighterSim.State.IDLE or _attack_cd > 0.0:
		return cmd
	if int(other["state"]) == FighterSim.State.DOWNED:
		cmd["attack"] = true
		_attack_cd = 0.4
		return cmd
	var kind := str(me.get("kind", ""))
	var dist := absf(float(other["x"]) - float(me["x"]))
	var bite := Monsters.hit_reach(kind, "fendente", FighterSim.REACH) - 20.0
	var fire: Array = profile.get("fire", [])
	var can_fire := fire.size() >= 2 and float(me.get("stamina", 0.0)) >= FighterSim.CHARGE_COST \
		and dist >= float(fire[0]) and dist <= float(fire[1]) - 20.0
	# A knight under it (nearer than "gust"): now and then it blows him away with its wings, out
	# into its fire (block + attack = its shove, FighterSim "gust").
	# Between its jaws and its fire nothing else reaches him: always the wings there.
	var gust: Array = profile.get("gust", [])
	var dead := fire.size() >= 2 and dist > bite and dist < float(fire[0])
	if gust.size() >= 1 and dist <= float(gust[0]) - 30.0 and float(me.get("stamina", 0.0)) >= 20.0 \
			and (dead or _rng.randf() < 0.4):
		cmd["attack"] = true
		cmd["block"] = true
		_attack_cd = _rng.randf_range(1.5, 2.5) * float(level["pace"])
		return cmd
	if dist <= bite and (not can_fire or _rng.randf() < 0.6):
		cmd["attack"] = true
		_combo_left = _chain()
	elif can_fire and _rng.randf() < 0.7:
		cmd["attack"] = true
		cmd["held"] = true
		_hold_t = _charge_hold()
	else:
		_attack_cd = 0.3
		return cmd
	_attack_cd = _rng.randf_range(0.8, 1.8) * float(level["pace"])
	return cmd

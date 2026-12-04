extends RefCounted
## Authoritative arena simulation: up to 4 knights, hit resolution and rounds.
## Runs only on the server. step() returns plain-data events to broadcast.
##
## The floor is x (left/right) by z (depth). floor_y() maps depth to screen height,
## so the same numbers drive the simulation and the 2.5D drawing.

const GUARD_TURN_RANGE := 420.0   # how far a swing can be for a raised guard to turn to it
## A knight drawing a blow on a monster keeps on it (_aim_knights): this fast in depth and along
## the floor, if it is no further than this past the blow's reach.
const AIM_Z := 60.0
const AIM_X := 150.0
const AIM_PAST := 70.0
const FighterSim = preload("res://scripts/fighter_sim.gd")

const ARENA_MIN := 140.0
const ARENA_MAX := 1140.0
const NEAR_FINISH := 0.75   # a knight kneeling closer than this share of the striking distance: near finisher
const Z_MIN := 0.0
const Z_MAX := 170.0
const FLOOR_TOP_Y := 480.0       # screen y of the back edge of the walkable floor
const FLOOR_BOTTOM_Y := 650.0    # screen y of the front edge
const BOUNDS := Rect2(ARENA_MIN, Z_MIN, ARENA_MAX - ARENA_MIN, Z_MAX - Z_MIN)
const MAX_FIGHTERS := 4
const ROUND_RESET_DELAY := 3.0
const AFTER_FINISHER := 1.0       # a finisher still playing holds the round's end until this long after it
const SPAWN := [Vector2(400, 70), Vector2(880, 100), Vector2(560, 140), Vector2(720, 30)]

var fighters: Dictionary = {}  # int peer id -> FighterSim
var time: float = 0.0
var round_number: int = 1
var _round_over_at: float = -1.0
var single_round: bool = false   # map fights: one round, then the match is over
var finished: bool = false       # single_round: set once the post-round pause is over
var reserve: int = 0             # monsters still to come in (lair waves): the fight goes on
var winner_id: int = 0
## Sim time before which monsters cannot start a blow: the opening moments of a lair fight,
## while they size the knight up and close in (game.gd sets it; 0 = straight away).
var engage_at: float = 0.0
## Sim time before which nobody moves nor acts: the "get ready" countdown at the start of a
## map fight (game.gd sets it; 0 = straight away).
var hold_until: float = 0.0
## The walkable floor. A fixed monster standing past the right edge (the dragon) widens it to
## where it stands (game.gd): bodies keep the knights out of it.
var bounds: Rect2 = BOUNDS


static func floor_y(z: float) -> float:
	return lerpf(FLOOR_TOP_Y, FLOOR_BOTTOM_Y, z / Z_MAX)


## Characters further back are drawn a little smaller.
static func depth_scale(z: float) -> float:
	return lerpf(0.88, 1.08, z / Z_MAX)


func add_fighter(id: int, p_name: String) -> FighterSim:
	if fighters.size() >= MAX_FIGHTERS:
		return null
	var idx := _free_color()
	# The place by how many are in, not by colour: the game gives each knight his own colour
	# afterwards (his castle's), so the next free colour could be the first one's place again.
	var s: Vector2 = SPAWN[fighters.size() % SPAWN.size()]
	var f := FighterSim.new(id, p_name, idx, s.x, s.y)
	fighters[id] = f
	return f


func remove_fighter(id: int) -> void:
	fighters.erase(id)


func has_free_slot() -> bool:
	return fighters.size() < MAX_FIGHTERS


func _free_color() -> int:
	var used := {}
	for f: FighterSim in fighters.values():
		used[f.color_index] = true
	for i in MAX_FIGHTERS:
		if not used.has(i):
			return i
	return 0


func step(delta: float) -> Array:
	var events: Array = []
	time += delta
	var list: Array = fighters.values()
	# The countdown, and once the round is won: whatever is pressed (by a player or a bot), everyone
	# stays put; the winner holds his victory pose (or his finisher's last frame).
	if time < hold_until or _round_over_at >= 0.0:
		for f: FighterSim in list:
			f.hold()
	elif time < engage_at:
		for f: FighterSim in list:
			if not f.kind.is_empty():
				f.drop_attack()
	_update_facing(list)
	_start_executions(list, events)
	_release_roots()   # before the knights' clocks run: a blow on its way keeps him held
	var was_downed := {}
	for f: FighterSim in list:
		was_downed[f.id] = f.state == FighterSim.State.DOWNED
		f.tick(delta, bounds)
		if was_downed[f.id] and f.state == FighterSim.State.DEAD:
			events.append({"type": "bled_out", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
		if f.drink_event != 0:
			events.append({"type": "drink" if f.drink_event == 1 else "healed", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
			f.drink_event = 0
		if f.tired_event:
			events.append({"type": "tired", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
			f.tired_event = false
	_land_executions(events)
	_rumble_roots(list, events)
	_aim_knights(list, delta)
	for a: FighterSim in list:
		if a.state == FighterSim.State.ACTIVE:
			_resolve_swing(a, list, events)
	_separate(list, delta)
	_update_round(list, events)
	return events


func snapshot() -> Array:
	var out: Array = []
	for f: FighterSim in fighters.values():
		out.append(f.to_array())
	return out


## An attack press next to a kneeling enemy becomes an execution: both knights are locked,
## the attacker is snapped to the striking distance, facing the victim.
func _start_executions(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if not a.can_execute:
			continue
		if not (a.state == FighterSim.State.IDLE or a.state == FighterSim.State.BLOCK) or not a.attack_pressed():
			continue
		var victim: FighterSim = null
		for b: FighterSim in list:
			if b == a or a.ally(b) or b.state != FighterSim.State.DOWNED:
				continue
			# A monster that cannot walk up to him finishes him where he kneels in front of it.
			if a.fixed and (b.x - a.x) * a.facing > 0.0 \
					or absf(b.x - a.x) <= FighterSim.EXEC_RANGE + a.extra() + b.extra() and absf(b.z - a.z) <= FighterSim.EXEC_DEPTH:
				if victim == null or absf(b.x - a.x) < absf(victim.x - a.x):
					victim = b
		if victim == null:
			continue
		var side := 1 if a.x <= victim.x else -1
		a.facing = side
		victim.facing = -side
		# A monster strikes with its strong blow, from that blow's distance.
		var base: float = FighterSim.EXEC_DIST if a.kind.is_empty() else float(FighterSim.ATTACKS["pesante"]["reach"])
		var near := base + a.extra() + victim.extra()
		if a.kind.is_empty():
			# A knight: against a knight his film (its distance and timing), else his own blow.
			var film: Array = FighterSim.KNIGHT_FILMS.get(a.weapon, FighterSim.KNIGHT_FILMS["spadone"]) \
					if victim.kind.is_empty() else []
			a.exec_hit = FighterSim.EXEC_HIT if film.is_empty() else float(film[1 if FighterSim.ONE_HANDED.has(victim.weapon) else 2])
			a.exec_time = FighterSim.EXEC_TIME if film.is_empty() else FighterSim.KNIGHT_FILM_TIME
			if not film.is_empty():
				near = float(film[0])
		var far := a.exec_far
		# A finisher from afar with a near version: that one if the knight is right up against it
		# (closer than NEAR_FINISH of its striking distance; it walks in to about that distance).
		if a.finish == 1 and not a.exec_near.is_empty() and absf(victim.x - a.x) < near * NEAR_FINISH:
			a.finish = 2
			a.exec_hit = float(a.exec_near[0])
			a.exec_time = float(a.exec_near[1])
			far = 0.0
		# A monster that picks its finisher by how far he kneels (the dragon: foot, jaws or fire).
		if not a.exec_zones.is_empty():
			var d := absf(victim.x - a.x)
			a.finish = 2 if d < float(a.exec_zones[0]) else (1 if d < float(a.exec_zones[1]) else 0)
			if a.finish == 0 and a.exec_zones.size() > 2 and d < float(a.exec_zones[2]):
				# Where its fire and its jaws both reach (the dragon: 860-1000): by turns.
				a.finish = 1 if a.zone_turn else 0
				a.zone_turn = not a.zone_turn
			a.exec_time = float(a.exec_times[a.finish])
		# Its films for the knight with a one-handed set may kill at another moment.
		var hits: Array = a.exec_hits_1mano if FighterSim.ONE_HANDED.has(victim.weapon) \
				and a.exec_hits_1mano.size() > a.finish else a.exec_hits
		if hits.size() > a.finish:
			a.exec_hit = float(hits[a.finish])
		var dist := near + far
		var from := a.x
		if a.fixed:   # it stays put and so does he: its finisher reaches him where he kneels
			far = 0.0
		else:
			a.x = clampf(victim.x - side * dist, bounds.position.x, bounds.end.x)
			a.z = victim.z
			victim.x = a.x + side * dist
		a.knock_v = 0.0
		victim.knock_v = 0.0
		a.start_execution(victim.id)
		if a.kind.is_empty() and victim.kind.is_empty() and absf(from - a.x) > 6.0:
			# A knight's film starts at its own distance: he steps back (or in) to it first,
			# as the Testimone does, instead of jumping there.
			a.exec_back = clampf(absf(from - a.x) / FighterSim.FILM_STEP_SPEED, 0.2, 0.9)
			a.exec_from = from
			a.exec_to = a.x
			a.x = from
		elif far > 0.0 and not a.fixed:
			# From afar: the knight stays on his knees, the monster first backs away to the
			# film's distance (FighterSim.exec_back), then the finisher starts.
			a.exec_back = a.exec_back_time
			a.exec_from = from
			a.exec_to = a.x
			a.x = from
		victim.enter(FighterSim.State.EXECUTED)
		events.append({"type": "execution_start", "attacker": a.id, "target": victim.id,
			"x": victim.x, "z": victim.z, "dir": a.facing, "weapon": "spada" if a.kind.is_empty() else "mostro"})


func _land_executions(events: Array) -> void:
	# A victim whose executor vanished (disconnected) goes back to kneeling.
	for v: FighterSim in fighters.values():
		if v.state != FighterSim.State.EXECUTED:
			continue
		var held := false
		for a: FighterSim in fighters.values():
			if a.state == FighterSim.State.EXECUTING and a.exec_target == v.id:
				held = true
		if not held:
			v.enter(FighterSim.State.DOWNED)
	for a: FighterSim in fighters.values():
		if a.state != FighterSim.State.EXECUTING or a.exec_done or a.state_t < a.exec_back + a.exec_hit:
			continue
		a.exec_done = true
		var v: FighterSim = fighters.get(a.exec_target)
		if v == null or v.state != FighterSim.State.EXECUTED:
			continue
		v.hp = 0.0
		v.enter(FighterSim.State.DEAD)
		a.hp = minf(a.max_hp, a.hp + 15.0)   # a finisher is worth the risk
		events.append({"type": "executed", "attacker": a.id, "target": v.id,
			"x": v.x, "z": v.z, "dir": a.facing, "weapon": "spada" if a.kind.is_empty() else "mostro"})


## A knight drawing a blow keeps on the monster in front of him, as a monster drawing its own keeps
## on him (FighterSim MONSTER_AIM, MONSTER_STEP): one that drifts off his line in depth, or a step
## back out of reach, while he winds up is followed, so the same blow from the same place lands.
func _aim_knights(list: Array, delta: float) -> void:
	for a: FighterSim in list:
		if not a.kind.is_empty() or not (a.state == FighterSim.State.WINDUP or a.state == FighterSim.State.CHARGE):
			continue
		var best: FighterSim = null
		for b: FighterSim in list:
			if b == a or b.kind.is_empty() or b.fixed or not b.can_be_hit():
				continue
			var dx := b.x - a.x
			if dx * a.facing <= 0.0 or absf(dx) > a.reach_on(a.attack, b) + AIM_PAST \
					or absf(b.z - a.z) > FighterSim.depth_band() * 2.0:
				continue
			if best == null or absf(dx) < absf(best.x - a.x):
				best = b
		if best == null:
			continue
		a.z = clampf(move_toward(a.z, best.z, AIM_Z * delta), Z_MIN, Z_MAX)
		var short := absf(best.x - a.x) - (a.reach_on(a.attack, best) - 15.0)
		if short > 0.0:
			a.x = clampf(a.x + a.facing * minf(short, AIM_X * delta), bounds.position.x, bounds.end.x)


static func _floor_dist(a: FighterSim, b: FighterSim) -> float:
	return Vector2(b.x - a.x, (b.z - a.z) * 2.0).length()


func _update_facing(list: Array) -> void:
	for f: FighterSim in list:
		if not (f.state == FighterSim.State.IDLE or f.state == FighterSim.State.BLOCK \
				or f.state == FighterSim.State.WINDUP or f.state == FighterSim.State.CHARGE):
			continue
		var best: FighterSim = null
		var threat: FighterSim = null   # a knight with his guard up turns to whoever is swinging at him
		for o: FighterSim in list:
			if o == f or not o.is_alive() or f.ally(o):
				continue
			if best == null or _floor_dist(f, o) < _floor_dist(f, best):
				best = o
			var swinging := o.state == FighterSim.State.WINDUP or o.state == FighterSim.State.CHARGE \
				or o.state == FighterSim.State.ACTIVE
			if swinging and (threat == null or _floor_dist(f, o) < _floor_dist(f, threat)) \
					and _floor_dist(f, o) < GUARD_TURN_RANGE:
				threat = o
		if f.state == FighterSim.State.BLOCK and f.kind.is_empty() and threat != null:
			best = threat
		if best != null and absf(best.x - f.x) > 4.0:
			f.facing = 1 if best.x > f.x else -1


func _event(type: String, a: FighterSim, b: FighterSim) -> Dictionary:
	return {"type": type, "attacker": a.id, "target": b.id, "x": b.x, "z": b.z, "dir": a.facing,
		"attack": a.attack}


func _resolve_swing(a: FighterSim, list: Array, events: Array) -> void:
	var atk := a.attack_data()
	for b: FighterSim in list:
		if b == a or a.ally(b) or not b.can_be_hit() or a.hit_this_swing.has(b.id):
			continue
		var dx := b.x - a.x
		if atk.has("fire"):
			_resolve_fire(a, b, atk, events)
			continue
		if atk.has("gust"):
			_resolve_gust(a, b, atk, events)
			continue
		if atk.has("roots"):
			_resolve_roots(a, b, events)
			continue
		if absf(dx) > a.reach_on(a.attack, b) or dx * a.facing < -8.0:
			continue
		var dz := b.z - a.z
		# A monster too big for the stage (fixed) fills its whole depth: no lane is out of reach.
		if absf(dz) > FighterSim.depth_band() and not a.fixed and not b.fixed:
			continue
		a.hit_this_swing.append(b.id)

		if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
			events.append(_event("dodge", a, b))
			continue

		var b_faces_a := (a.x - b.x) * b.facing >= 0.0
		if b.state == FighterSim.State.BLOCK and b_faces_a:
			if bool(atk["parryable"]) and b.parry_ok and b.state_t <= FighterSim.PARRY_WINDOW + b.parry_bonus:
				events.append(_event("parry", a, b))  # before enter(): it clears the attack name
				a.enter(FighterSim.State.STAGGER)
				a.knock_v = -a.facing * 320.0
			else:
				# A blow on the guard costs a lot of stamina and pins the blocker for a moment; the
				# attacker loses nothing. Out of stamina, or under a guard-breaking blow, the guard
				# gives way and the blocker reels long enough to take a free blow.
				b.stamina -= float(atk["guard_dmg"]) * a.guard_break * b.guard_mult
				b.knock_v = a.facing * (float(atk["knock"]) * 0.7)
				if bool(atk["breaks_guard"]) or b.stamina <= 0.0:
					b.stamina = maxf(b.stamina, 0.0)
					b.enter(FighterSim.State.STAGGER)
					b.stagger_for = FighterSim.GUARD_BROKEN_TIME + (a.bash_stun if _shield_bash(a) else 0.0)
					events.append(_event("guard_break", a, b))
				else:
					b.guard_stun = FighterSim.BLOCK_STUN
					events.append(_event("block", a, b))
			continue

		var bashed := _shield_bash(a)
		b.hp = maxf(0.0, b.hp - float(atk["damage"]) * a.power * (a.bash if bashed else 1.0))
		b.knock_v = 0.0 if b.fixed else a.facing * float(atk["knock"])
		var killed := b.hp <= 0.0
		# A lethal blow does not kill a knight outright: he drops to his knees, open to an
		# execution. A monster just dies (it has its own death clip, and no head to take).
		var dies := killed and not b.kind.is_empty()
		var rooting := b.attack == "radici" and b.state == FighterSim.State.WINDUP
		if rooting and not killed:
			b.knock_v = 0.0   # raising its roots: it takes the blow and goes on (FighterSim.ROOT_WARN)
		else:
			b.enter(FighterSim.State.DEAD if dies else (FighterSim.State.DOWNED if killed else FighterSim.State.HIT))
		if bashed and not killed and not rooting and a.bash_stun > 0.0:   # a heavy shield's bash: he reels longer
			b.enter(FighterSim.State.STAGGER)
			b.stagger_for = FighterSim.HIT_TIME + a.bash_stun
		var e := _event("kill" if dies else ("downed" if killed else "hit"), a, b)
		e["hp"] = b.hp
		events.append(e)


## A knight's shove with his shield ("spallata"; with a mace that blow is a swing of the mace).
static func _shield_bash(a: FighterSim) -> bool:
	return a.attack == "spallata" and a.kind.is_empty() and a.weapon != "mazza"


## The dragon's fire (FighterSim "fire" blow): it falls on whoever stands where its flames reach
## (FighterSim.in_fire), at any depth, through a guard; a dodge saves him, his gear may halve it.
func _resolve_fire(a: FighterSim, b: FighterSim, atk: Dictionary, events: Array) -> void:
	var dx := b.x - a.x
	if dx * a.facing < -8.0 or not a.in_fire(absf(dx)):
		return
	a.hit_this_swing.append(b.id)
	if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
		events.append(_event("dodge", a, b))
		return
	b.hp = maxf(0.0, b.hp - float(atk["damage"]) * a.power * b.fire_mult)
	b.knock_v = a.facing * 200.0
	var killed := b.hp <= 0.0
	var dies := killed and not b.kind.is_empty()
	b.enter(FighterSim.State.DEAD if dies else (FighterSim.State.DOWNED if killed else FighterSim.State.HIT))
	var e := _event("kill" if dies else ("downed" if killed else "hit"), a, b)
	e["hp"] = b.hp
	e["fire"] = true
	events.append(e)


## The dragon's wings (FighterSim "gust" blow): whoever stands under it, at any depth, is blown back
## (FighterSim.thrown, THROWN_TIME), through a guard; a dodge saves him.
func _resolve_gust(a: FighterSim, b: FighterSim, atk: Dictionary, events: Array) -> void:
	var dx := b.x - a.x
	if dx * a.facing < -8.0 or absf(dx) > a.reach_of("spallata"):
		return
	a.hit_this_swing.append(b.id)
	if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
		events.append(_event("dodge", a, b))
		return
	b.hp = maxf(0.0, b.hp - float(atk["damage"]) * a.power)
	b.knock_v = a.facing * float(atk["knock"])
	var killed := b.hp <= 0.0
	var dies := killed and not b.kind.is_empty()
	if dies or killed:
		b.enter(FighterSim.State.DEAD if dies else FighterSim.State.DOWNED)
	else:
		b.enter(FighterSim.State.STAGGER)
		b.stagger_for = FighterSim.THROWN_TIME
		b.thrown = b.kind.is_empty()
	var e := _event("kill" if dies else ("downed" if killed else "hit"), a, b)
	e["hp"] = b.hp
	e["gust"] = true
	events.append(e)


## The horned one's roots (FighterSim "radici"): they come up under every knight in front of it, at
## any distance and depth, through a guard; a dodge at that moment saves him. Caught, he is ROOTED.
func _resolve_roots(a: FighterSim, b: FighterSim, events: Array) -> void:
	if not b.kind.is_empty() or (b.x - a.x) * a.facing < -8.0:
		return
	a.hit_this_swing.append(b.id)
	if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
		events.append(_event("dodge", a, b))
		return
	b.enter(FighterSim.State.ROOTED)
	b.rooted_by = a.id
	b.root_for = float(a.ranged.get("hold", 2.0))
	b.knock_v = 0.0
	events.append(_event("rooted", a, b))


## The ground stirs under the knights a moment before the roots come up (FighterSim.ROOT_WARN): the
## cue to dodge, shown where each of them stands.
func _rumble_roots(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.state != FighterSim.State.WINDUP or a.attack != "radici" or a.rumbled:
			continue
		if a.state_t < float(a.attack_data()["windup"]) - FighterSim.ROOT_WARN:
			continue
		a.rumbled = true
		for b: FighterSim in list:
			if b.kind.is_empty() and b.can_be_hit() and (b.x - a.x) * a.facing >= -8.0:
				events.append(_event("rumble", a, b))


## Roots hold him until the monster that raised them has struck at him: a blow it winds up or charges
## keeps him held past his time (if it gets to him, he has earned it: no guard, no dodge), and
## once it has passed (it missed: a blow that lands puts him in HIT) they let go. They let go too
## if the monster dies, is gone or finishes someone; FighterSim lets go after root_for anyway.
func _release_roots() -> void:
	for b: FighterSim in fighters.values():
		if b.state != FighterSim.State.ROOTED:
			continue
		var m: FighterSim = fighters.get(b.rooted_by)
		if m == null or not m.is_alive() or m.state == FighterSim.State.EXECUTING:
			b.enter(FighterSim.State.IDLE)
			continue
		if m.attack == "" or m.attack == "radici":
			continue
		if m.state == FighterSim.State.WINDUP or m.state == FighterSim.State.CHARGE or m.state == FighterSim.State.ACTIVE:
			b.root_for = maxf(b.root_for, b.state_t + ROOT_STRIKE_HOLD)
		elif m.state == FighterSim.State.RECOVER:
			b.enter(FighterSim.State.IDLE)


## A blow the monster is making keeps the roots on him this much longer each step, until it lands.
const ROOT_STRIKE_HOLD := 0.1


const SPACE_PUSH := 400.0   # floor units/s


## Bodies are ellipses on the floor (depth counts double), pushed apart symmetrically; two knights
## keep a guard's length more between them (FighterSim.KNIGHT_SPACE), restored at SPACE_PUSH: a
## knight getting up from his knees, or dodging in, is eased out of it, not thrown.
func _separate(list: Array, delta: float) -> void:
	for i in list.size():
		var a: FighterSim = list[i]
		if not a.is_alive() or a.entering:
			continue
		for j in range(i + 1, list.size()):
			var b: FighterSim = list[j]
			if not b.is_alive() or b.entering:
				continue
			var d := Vector2(b.x - a.x, (b.z - a.z) * 2.0)
			var len := d.length()
			var gap := len - a.body - b.body
			var overlap := -gap
			var space := FighterSim.space_between(a, b)
			if space > 0.0:   # the bodies at once, the guard's length at SPACE_PUSH
				overlap = maxf(-gap, 0.0) + clampf(space - maxf(gap, 0.0), 0.0, SPACE_PUSH * delta)
			var n := d / len if len > 0.001 else Vector2.RIGHT
			if a.fixed or b.fixed:
				# A fixed monster is a wall along the whole depth: the other is pushed straight back.
				n = Vector2(signf(b.x - a.x) if absf(b.x - a.x) > 0.001 else 1.0, 0.0)
				overlap = a.body + b.body - absf(b.x - a.x)
			if overlap > 0.0:
				# Who gives way: both alike, or all of it the one that is not planted.
				var share_a := 0.0 if a.fixed else (1.0 if b.fixed else 0.5)
				var share_b := 0.0 if b.fixed else (1.0 if a.fixed else 0.5)
				var push := n * overlap
				a.x = clampf(a.x - push.x * share_a, bounds.position.x, bounds.end.x)
				b.x = clampf(b.x + push.x * share_b, bounds.position.x, bounds.end.x)
				a.z = clampf(a.z - push.y * share_a * 0.5, Z_MIN, Z_MAX)
				b.z = clampf(b.z + push.y * share_b * 0.5, Z_MIN, Z_MAX)


func _reset_round() -> void:
	_round_over_at = -1.0
	var i := 0
	for f: FighterSim in fighters.values():
		var s: Vector2 = SPAWN[i % SPAWN.size()]   # by order, as add_fighter
		f.reset_for_round(s.x, s.y)
		i += 1


## The kill ends the round, but a finisher film (a knight's on a knight: 7 s) goes on to its
## victory pose: the round waits for it, and AFTER_FINISHER more (pushes _round_over_at on).
func _finisher_playing(list: Array) -> bool:
	for f: FighterSim in list:
		if f.state == FighterSim.State.EXECUTING:
			_round_over_at = maxf(_round_over_at, time - ROUND_RESET_DELAY + AFTER_FINISHER)
			return true
	return false


func _update_round(list: Array, events: Array) -> void:
	if single_round:
		_update_single(list, events)
		return
	if list.size() < 2:
		# Opponent left mid-round: put the remaining knight back on their feet.
		var someone_dead := false
		for f: FighterSim in list:
			if not f.is_alive():
				someone_dead = true
		if someone_dead or _round_over_at >= 0.0:
			_reset_round()
		return

	if _round_over_at < 0.0:
		var alive: Array = list.filter(func(f: FighterSim) -> bool: return f.is_alive())
		if alive.size() <= 1:
			_round_over_at = time
			var winner_id := 0
			if alive.size() == 1:
				var w: FighterSim = alive[0]
				w.wins += 1
				winner_id = w.id
			events.append({"type": "round_end", "winner": winner_id})
	elif time - _round_over_at >= ROUND_RESET_DELAY and not _finisher_playing(list):
		round_number += 1
		_reset_round()
		events.append({"type": "round_start", "round": round_number})


## Map fights: the round ends when one side is left standing; after a short pause (victory
## pose, last blood) the match is marked finished and the owner tears it down.
func _update_single(list: Array, events: Array) -> void:
	if finished:
		return
	if _round_over_at < 0.0:
		# Over when one side is left (monsters of a lair count as one side).
		var alive: Array = list.filter(func(f: FighterSim) -> bool: return f.is_alive())
		var sides := {}
		for f: FighterSim in alive:
			sides[f.side()] = true
		var knight_left := sides.size() == 1 and not sides.has("monsters")
		if sides.size() <= 1 and not (knight_left and reserve > 0):
			_round_over_at = time
			winner_id = (alive[0] as FighterSim).id if alive.size() >= 1 else 0
			events.append({"type": "round_end", "winner": winner_id})
	elif time - _round_over_at >= ROUND_RESET_DELAY and not _finisher_playing(list):
		finished = true

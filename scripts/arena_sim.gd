extends RefCounted
## Authoritative arena simulation: up to 4 knights, hit resolution and rounds.
## Runs only on the server. step() returns plain-data events to broadcast.
##
## The floor is x (left/right) by z (depth). floor_y() maps depth to screen height,
## so the same numbers drive the simulation and the 2.5D drawing.

const BACK_HIT := 1.5   # a knight struck in the back takes half again the damage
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
## A painting whose floor begins lower down than FLOOR_TOP_Y: the depth of its back edge, so nobody
## walks up onto what is painted behind the floor (game.gd narrows the bounds to it); the feet stop
## a little in front of it. monti/2: the bridge's parapet, its foot at about y 531 of the stage;
## rovine/1 (the steps), palude/2 (the fence) and tana_palude/3 (the hut's posts): about y 500;
## vicolo: the racks, y 500 to 515. osservatorio/1: the foot of the great stair at about y 520 of
## the screen. Every fight but the dragon's is now seen from further back (game.gd SWARM_ZOOM), which
## draws the same depth lower down (z 0 at y 497, z 170 at y 633): these edges hold with room to spare
## (tests/zoom_edges.gd shows every painting's back and front edge).
const BACK_EDGE := {"monti/2": 66.0, "rovine/1": 40.0, "palude/2": 40.0, "tana_palude/3": 40.0,
	"vicolo": 45.0, "osservatorio/1": 45.0}
const MAX_FIGHTERS := 5   # a knight and up to four monsters (a level 1 swarm on "difficile")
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
var _dt := 0.0   # this step's delta (the lightning hurts by the second)
## The slime's clods in flight (FighterSim "zolla"): {by, x0, z0, x, z, t}; and the puddles they left
## on the floor: {x, z, until} (an arena time).
var clods: Array = []
var puddles: Array = []


static func back_z(location: String) -> float:
	return float(BACK_EDGE.get(location, Z_MIN))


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
	_dt = delta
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
	_pool_scan(list)
	_start_executions(list, events)
	_release_roots()   # before the knights' clocks run: a blow on its way keeps him held
	_haunt_knights(delta, events)
	var was_downed := {}
	for f: FighterSim in list:
		was_downed[f.id] = f.state == FighterSim.State.DOWNED
		var stone := f.state == FighterSim.State.PETRIFIED
		f.tick(delta, bounds)
		if was_downed[f.id] and f.state == FighterSim.State.DEAD:
			events.append({"type": "bled_out", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
		if stone and f.state != FighterSim.State.PETRIFIED:   # the stone crumbles off him by itself
			events.append({"type": "unpetrified", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
		if f.drink_event != 0:
			events.append({"type": "drink" if f.drink_event == 1 else "healed", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
			f.drink_event = 0
		if f.tired_event:
			events.append({"type": "tired", "target": f.id, "x": f.x, "z": f.z, "dir": f.facing})
			f.tired_event = false
	_land_executions(events)
	_rumble_roots(list, events)
	_step_through(list, events)
	_pool_through(list, events)
	_zap_warn(list, events)
	_aim_knights(list, delta)
	for a: FighterSim in list:
		if a.state == FighterSim.State.ACTIVE:
			_resolve_swing(a, list, events)
	_zap_end(list, events)
	_fly_mud(list, delta, events)
	_slip_knights(list, events)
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
## On another knight only the line in depth is followed (being a little off it is no miss).
func _aim_knights(list: Array, delta: float) -> void:
	for a: FighterSim in list:
		if not a.kind.is_empty() or not (a.state == FighterSim.State.WINDUP or a.state == FighterSim.State.CHARGE):
			continue
		var best: FighterSim = null
		for b: FighterSim in list:
			if b == a or b.fixed or not b.can_be_hit() or a.ally(b):
				continue
			var dx := b.x - a.x
			if dx * a.facing <= 0.0 or absf(dx) > a.reach_on(a.attack, b) + AIM_PAST \
					or absf(b.z - a.z) > FighterSim.depth_band() * 2.0:
				continue
			if best == null or absf(dx) < absf(best.x - a.x):
				best = b
		if best == null:
			continue
		a.z = clampf(move_toward(a.z, best.z, AIM_Z * delta), bounds.position.y, bounds.end.y)
		if best.kind.is_empty():
			continue   # another knight: only his line in depth is followed, a step back still saves him
		var short := absf(best.x - a.x) - (a.reach_on(a.attack, best) - 15.0)
		if short > 0.0:
			a.x = clampf(a.x + a.facing * minf(short, AIM_X * delta), bounds.position.x, bounds.end.x)


static func _floor_dist(a: FighterSim, b: FighterSim) -> float:
	return Vector2(b.x - a.x, (b.z - a.z) * 2.0).length()


func _update_facing(list: Array) -> void:
	for f: FighterSim in list:
		# A player's knight, once the fight is on: he faces where he was last told (left or right
		# without "retreat"), only while free to turn (standing, walking or behind his guard).
		if f.steer and time >= hold_until:
			if (f.state == FighterSim.State.IDLE or f.state == FighterSim.State.BLOCK) \
					and not f.in_retreat and absf(f.in_move.x) > 0.5:
				f.facing = 1 if f.in_move.x > 0.0 else -1
			continue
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
	if atk.has("mud"):
		_throw_mud(a, events)
		return
	if atk.has("step"):
		_step_appear(a, events)
		return
	if atk.has("pool"):
		_pool_rise(a, list, events)
		return
	if atk.has("zap"):
		_zap(a, list, events)
		return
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
		if atk.has("roots") or atk.has("haunt") or atk.has("petrify"):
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
		a.lunge_landed = true   # it found him (hit, guard or parry): no stumble (FighterSim.LUNGE_MISS_TIME)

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
		var shatter := b.state == FighterSim.State.PETRIFIED   # a statue: the blow breaks the stone, harder
		# A knight struck from behind (his back to the blow) takes BACK_HIT times the damage.
		var behind := b.kind.is_empty() and not b_faces_a
		b.hp = maxf(0.0, b.hp - float(atk["damage"]) * a.power * (a.bash if bashed else 1.0) \
			* (FighterSim.PETRIFY_STRIKE if shatter else 1.0) * (BACK_HIT if behind else 1.0))
		b.knock_v = 0.0 if b.fixed else a.facing * float(atk["knock"])
		var killed := b.hp <= 0.0
		# A lethal blow does not kill a knight outright: he drops to his knees, open to an
		# execution. A monster just dies (it has its own death clip, and no head to take).
		var dies := killed and not b.kind.is_empty()
		var rooting := b.is_ranged() and b.state == FighterSim.State.WINDUP
		if rooting and not killed:
			b.knock_v = 0.0   # raising its roots: it takes the blow and goes on (FighterSim.ROOT_WARN)
		else:
			b.enter(FighterSim.State.DEAD if dies else (FighterSim.State.DOWNED if killed else FighterSim.State.HIT))
		if bashed and not killed and not rooting and a.bash_stun > 0.0:   # a heavy shield's bash: he reels longer
			b.enter(FighterSim.State.STAGGER)
			b.stagger_for = FighterSim.HIT_TIME + a.bash_stun
		var e := _event("kill" if dies else ("downed" if killed else "hit"), a, b)
		e["hp"] = b.hp
		if shatter:
			e["shatter"] = true
		if behind:
			e["behind"] = true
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
## The fallen knight's spectres (FighterSim "spettri") alike: caught, he is HAUNTED; the stone
## guardian's gaze (FighterSim "sguardo"): PETRIFIED.
func _resolve_roots(a: FighterSim, b: FighterSim, events: Array) -> void:
	if not b.kind.is_empty() or (b.x - a.x) * a.facing < -8.0:
		return
	a.hit_this_swing.append(b.id)
	if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
		events.append(_event("dodge", a, b))
		return
	var haunt := a.attack == "spettri"
	var stone := a.attack == "sguardo"
	b.enter(FighterSim.State.PETRIFIED if stone else (FighterSim.State.HAUNTED if haunt else FighterSim.State.ROOTED))
	b.rooted_by = a.id
	b.root_for = float(a.ranged.get("hold", 2.0))
	b.knock_v = 0.0
	events.append(_event("petrified" if stone else ("haunted" if haunt else "rooted"), a, b))


## The slime throws its clod (FighterSim "zolla") at the spot it aimed at (mud_at), once a throw.
func _throw_mud(a: FighterSim, events: Array) -> void:
	if a.hit_this_swing.has(0):
		return
	a.hit_this_swing.append(0)
	var to := a.mud_at
	if is_nan(to.x):
		to = Vector2(a.x + a.facing * 400.0, a.z)
	var c := {"by": a.id, "x0": a.x + a.facing * a.body * 0.7, "z0": a.z, "x": to.x, "z": to.y, "t": 0.0}
	clods.append(c)
	events.append({"type": "mud_throw", "attacker": a.id, "x": c["x0"], "z": c["z0"], "dir": a.facing,
		"to_x": to.x, "to_z": to.y, "flight": FighterSim.MUD_FLIGHT})


## Is this spot in a puddle (or where a clod lands) at x, z?
static func in_splash(px: float, pz: float, x: float, z: float) -> bool:
	var dx := (x - px) / FighterSim.MUD_RX
	var dz := (z - pz) / FighterSim.MUD_RZ
	return dx * dx + dz * dz <= 1.0


## Clods in flight land (MUD_FLIGHT after the throw): whoever stands there, not dodging, takes its
## damage through a guard and slips; a puddle stays there MUD_LIFE. Old puddles dry up.
func _fly_mud(list: Array, delta: float, events: Array) -> void:
	for c: Dictionary in clods.duplicate():
		c["t"] = float(c["t"]) + delta
		if float(c["t"]) < FighterSim.MUD_FLIGHT:
			continue
		clods.erase(c)
		var a: FighterSim = fighters.get(int(c["by"]))
		var x := float(c["x"])
		var z := float(c["z"])
		for b: FighterSim in list:
			if not b.kind.is_empty() or not b.can_be_hit() or not in_splash(x, z, b.x, b.z):
				continue
			b.in_mud = true   # where he stands now: he does not slip again before he steps out
			if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
				if a != null:
					events.append(_event("dodge", a, b))
				continue
			var power := a.power if a != null else 1.0
			b.hp = maxf(0.0, b.hp - float(FighterSim.ATTACKS["zolla"]["damage"]) * power)
			b.knock_v = 0.0
			var who := {"type": "", "attacker": int(c["by"]), "target": b.id, "x": b.x, "z": b.z,
				"dir": b.facing, "attack": "zolla", "hp": b.hp}
			if b.hp <= 0.0:
				b.enter(FighterSim.State.DOWNED)
				who["type"] = "downed"
			else:
				b.enter(FighterSim.State.SLIPPED)
				who["type"] = "mudded"
			events.append(who)
		puddles.append({"x": x, "z": z, "until": time + FighterSim.MUD_LIFE})
		events.append({"type": "mud_land", "attacker": int(c["by"]), "x": x, "z": z, "life": FighterSim.MUD_LIFE})
	for p: Dictionary in puddles.duplicate():
		if time >= float(p["until"]):
			puddles.erase(p)


## A knight stepping into a puddle slips (he slides on the way he was going); standing in one he
## does not again until he has stepped out. The monsters wade through.
func _slip_knights(list: Array, events: Array) -> void:
	for b: FighterSim in list:
		if not b.kind.is_empty():
			continue
		var inside := false
		for p: Dictionary in puddles:
			if in_splash(float(p["x"]), float(p["z"]), b.x, b.z):
				inside = true
				break
		if inside and not b.in_mud and b.can_be_hit() and b.state != FighterSim.State.SLIPPED \
				and b.state != FighterSim.State.ROOTED and b.state != FighterSim.State.HAUNTED and b.state != FighterSim.State.PETRIFIED and b.state != FighterSim.State.EXECUTING:
			var going := b.dodge_vec.x * 1.5 if b.state == FighterSim.State.DODGE else b.in_move.x
			b.enter(FighterSim.State.SLIPPED)
			b.knock_v = clampf(going, -1.5, 1.5) * FighterSim.SLIP_SLIDE
			events.append({"type": "slipped", "target": b.id, "x": b.x, "z": b.z, "dir": b.facing})
		b.in_mud = inside


## The ground stirs under the knights a moment before the roots come up (FighterSim.ROOT_WARN): the
## cue to dodge, shown where each of them stands. The clod takes its aim (MUD_LOCK before it is
## thrown): where the nearest knight in front of it stands, shown on the ground there ("mud_aim").
func _rumble_roots(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.state != FighterSim.State.WINDUP or not a.is_ranged() or a.rumbled or a.attack == "passo" or a.attack == "pozza" \
				or a.attack == "fulmine":
			continue
		if a.attack == "zolla":
			if a.state_t < float(a.attack_data()["windup"]) - FighterSim.MUD_LOCK:
				continue
			a.rumbled = true
			var aim: FighterSim = null
			for b: FighterSim in list:
				if b.kind.is_empty() and b.can_be_hit() and (b.x - a.x) * a.facing >= -8.0 \
						and (aim == null or absf(b.x - a.x) < absf(aim.x - a.x)):
					aim = b
			var to := Vector2(a.x + a.facing * 400.0, a.z)
			if aim != null:
				var reach := clampf(absf(aim.x - a.x), a.body, FighterSim.MUD_RANGE)
				to = Vector2(a.x + a.facing * reach, aim.z)
			a.mud_at = to
			var e := _event("mud_aim", a, aim if aim != null else a)
			e["x"] = to.x
			e["z"] = to.y
			e["flight"] = float(a.attack_data()["windup"]) - a.state_t + FighterSim.MUD_FLIGHT
			events.append(e)
			continue
		var haunt := a.attack == "spettri"
		var gaze := a.attack == "sguardo"
		var lands_in := float(a.attack_data()["windup"]) - a.state_t
		if lands_in > (FighterSim.HAUNT_WARN if haunt else (FighterSim.GAZE_WARN if gaze else FighterSim.ROOT_WARN)):
			continue
		a.rumbled = true
		for b: FighterSim in list:
			if b.kind.is_empty() and b.can_be_hit() and (b.x - a.x) * a.facing >= -8.0:
				var e := _event("haunt_warn" if haunt else ("gaze_warn" if gaze else "rumble"), a, b)
				if gaze:   # its eyes blaze: the beam leaves them as the gesture ends
					e["from_x"] = a.x + a.facing * a.body * FighterSim.EYES.x
					e["from_z"] = a.z
					e["flight"] = lands_in
				if haunt:   # they leave its planted sword and fly to him, there as they rise round him
					e["from_x"] = a.x + a.facing * a.body * FighterSim.SWORD_OUT
					e["from_z"] = a.z
					e["flight"] = lands_in
				events.append(e)


## The Witness's lightning (FighterSim "fulmine"): its hand crackles all its windup ("zap_warn").
func _zap_warn(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.state == FighterSim.State.WINDUP and a.attack == "fulmine" and not a.rumbled:
			a.rumbled = true
			var e := _event("zap_warn", a, a)
			e["flight"] = float(a.attack_data()["windup"]) - a.state_t
			events.append(e)


## Its stream of lightning, each tick of its "active" (FighterSim.ZAP_*): on its first it goes to the
## nearest knight in front of it ("zap_start"; a dodge then misses it: "dodge", and it strikes the
## air); then it hurts him, or wears his guard ("zap_guard" each time it turns from one to the other).
func _zap(a: FighterSim, list: Array, events: Array) -> void:
	if a.zap_target == -1:
		a.zap_target = -2
		var t: FighterSim = null
		for b: FighterSim in list:
			if b.kind.is_empty() and b.can_be_hit() and (b.x - a.x) * a.facing >= -8.0 \
					and absf(b.x - a.x) <= FighterSim.ZAP_RANGE and (t == null or absf(b.x - a.x) < absf(t.x - a.x)):
				t = b
		if t != null and t.state == FighterSim.State.DODGE and t.state_t < FighterSim.DODGE_IFRAMES:
			events.append(_event("dodge", a, t))
			t = null
		var e := _event("zap_start", a, t if t != null else a)
		e["miss"] = t == null
		events.append(e)
		if t == null:
			return
		a.zap_target = t.id
	var b: FighterSim = fighters.get(a.zap_target)
	if b == null:
		return
	if not b.can_be_hit() or (b.x - a.x) * a.facing < -8.0 or absf(b.x - a.x) > FighterSim.ZAP_RANGE:
		a.zap_target = -2
		events.append(_event("zap_end", a, b))
		return
	var guarded := b.state == FighterSim.State.BLOCK and (a.x - b.x) * b.facing >= 0.0 and b.stamina > 0.0
	if guarded:
		b.stamina = maxf(0.0, b.stamina - FighterSim.ZAP_GUARD * _dt)
		if b.stamina <= 0.0:
			b.enter(FighterSim.State.IDLE)   # no guard left: it gets through
	else:
		b.hp = maxf(0.0, b.hp - FighterSim.ZAP_DPS * a.power * _dt)
		if b.hp <= 0.0:
			var dies := not b.kind.is_empty()
			b.enter(FighterSim.State.DEAD if dies else FighterSim.State.DOWNED)
			var k := _event("kill" if dies else "downed", a, b)
			k["hp"] = 0.0
			k["zap"] = true
			events.append(k)
			a.zap_target = -2
			events.append(_event("zap_end", a, b))
			return
		if b.state != FighterSim.State.HIT:
			b.enter(FighterSim.State.HIT)
		b.state_t = minf(b.state_t, FighterSim.ZAP_HOLD)   # held reeling, shaking, while it lasts
	if guarded != a.zap_guarded:
		a.zap_guarded = guarded
		var g := _event("zap_guard", a, b)
		g["on"] = guarded
		events.append(g)


## Its stream ends with its "active" (or the Witness is struck down): "zap_end".
func _zap_end(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.zap_target >= 0 and not (a.state == FighterSim.State.ACTIVE and a.attack == "fulmine"):
			events.append(_event("zap_end", a, fighters.get(a.zap_target, a)))
			a.zap_target = -2


## The Witness's step (FighterSim "passo"): as it starts to fade it picks the nearest knight and
## a shadow spreads behind him ("step_warn"); the shadow follows him (step_spot) till STEP_LOCK before
## it comes back, then stays ("step_lock").
func _step_through(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.state != FighterSim.State.WINDUP or a.attack != "passo":
			continue
		var t: FighterSim = fighters.get(a.step_target)
		if not a.rumbled:
			a.rumbled = true
			for b: FighterSim in list:
				if b.kind.is_empty() and b.can_be_hit() and (t == null or absf(b.x - a.x) < absf(t.x - a.x)):
					t = b
			if t == null:
				continue
			a.step_target = t.id
			var e := _event("step_warn", a, t)
			e["from_x"] = a.x
			e["from_z"] = a.z
			e["flight"] = float(a.attack_data()["windup"]) - a.state_t
			e["dist"] = step_dist(a)
			e["body"] = a.body
			e["lo"] = bounds.position.x   # the floor's ends: wider in a fight seen from further back
			e["hi"] = bounds.end.x
			events.append(e)
		if t == null or a.step_locked:
			continue
		a.step_at = step_spot(t.x, t.z, t.facing, step_dist(a), a.body, bounds)
		if a.state_t >= float(a.attack_data()["windup"]) - FighterSim.STEP_LOCK:
			a.step_locked = true
			var e := _event("step_lock", a, t)
			e["x"] = a.step_at.x
			e["z"] = a.step_at.y
			events.append(e)


## Out of its step: on the shadow, facing him, drawing its blow at once ("step_appear").
func _step_appear(a: FighterSim, events: Array) -> void:
	if a.step_at.x != a.step_at.x:   # NAN: nobody to step behind
		a.begin_blow("fendente")
		return
	var e := {"type": "step_appear", "attacker": a.id, "target": a.step_target, "from_x": a.x, "from_z": a.z,
		"x": a.step_at.x, "z": a.step_at.y, "dir": a.facing, "attack": "passo"}
	a.x = a.step_at.x
	a.z = a.step_at.y
	var t: FighterSim = fighters.get(a.step_target)
	if t != null and absf(t.x - a.x) > 1.0:
		a.facing = 1 if t.x > a.x else -1
	e["dir"] = a.facing
	a.begin_blow("fendente")
	events.append(e)


## The slime's puddles near a knight (FighterSim "pozza"): the one it would rise from now, for every
## slime, so it knows whether it can go through the mud (pool_ready) instead of throwing a clod.
func _pool_scan(list: Array) -> void:
	for a: FighterSim in list:
		if str(a.ranged_alt.get("kind", "")) != "pozza":
			continue
		a.pool_ready = false
		if a.state == FighterSim.State.WINDUP and a.attack == "pozza":
			continue
		var t := _nearest_knight(a, list)
		a.pool_ready = t != null and not is_nan(pool_near(a, t).x)


func _nearest_knight(a: FighterSim, list: Array) -> FighterSim:
	var t: FighterSim = null
	for b: FighterSim in list:
		if b.kind.is_empty() and b.can_be_hit() and (t == null or absf(b.x - a.x) < absf(t.x - a.x)):
			t = b
	return t


## The puddle the slime would rise from to reach knight t: the nearest to him, within POOL_NEAR of
## him and at least POOL_GAIN nearer him than the slime is (else it just walks). NAN: none.
func pool_near(a: FighterSim, t: FighterSim) -> Vector2:
	var best := Vector2(NAN, NAN)
	var best_d := INF
	for p: Dictionary in puddles:
		var at := Vector2(float(p["x"]), float(p["z"]))
		var d := absf(at.x - t.x)
		if d <= FighterSim.POOL_NEAR and d < best_d and absf(a.x - t.x) - d >= FighterSim.POOL_GAIN:
			best = at
			best_d = d
	return best


## Where in puddle p the slime comes up: at its edge on the side of the knight at x.
static func pool_edge(p: Vector2, x: float) -> Vector2:
	return Vector2(p.x + clampf(x - p.x, -FighterSim.MUD_RX, FighterSim.MUD_RX), p.y)


## The slime sinks (FighterSim "pozza"): it leaves a puddle where it stands; once it is gone it picks
## the puddle near the knight and that one bubbles ("pool_warn") until it rises out of it.
func _pool_through(list: Array, events: Array) -> void:
	for a: FighterSim in list:
		if a.state != FighterSim.State.WINDUP or a.attack != "pozza":
			continue
		if not a.rumbled:
			a.rumbled = true
			puddles.append({"x": a.x, "z": a.z, "until": time + FighterSim.MUD_LIFE})
			events.append({"type": "mud_land", "attacker": a.id, "x": a.x, "z": a.z, "life": FighterSim.MUD_LIFE, "sink": true})
		if a.pool_picked or a.state_t < FighterSim.POOL_SINK:
			continue
		a.pool_picked = true
		var t := _nearest_knight(a, list)
		a.pool_at = pool_near(a, t) if t != null else Vector2(NAN, NAN)
		if is_nan(a.pool_at.x):
			a.pool_at = Vector2(a.x, a.z)   # nobody near a puddle now: up again where it went down
		a.pool_rise_at = pool_edge(a.pool_at, t.x) if t != null else a.pool_at
		events.append({"type": "pool_warn", "attacker": a.id, "target": t.id, "x": a.pool_at.x, "z": a.pool_at.y,
			"from_x": a.x, "from_z": a.z, "dir": a.facing, "attack": "pozza",
			"flight": float(a.attack_data()["windup"]) - a.state_t})


## Out of the mud: on the puddle, facing the nearest knight, drawing its blow at once ("pool_rise");
## whoever stands in that puddle, not dodging, slips; the puddle is gone.
func _pool_rise(a: FighterSim, list: Array, events: Array) -> void:
	if is_nan(a.pool_at.x):
		a.begin_blow("fendente")
		return
	var e := {"type": "pool_rise", "attacker": a.id, "from_x": a.x, "from_z": a.z, "x": a.pool_rise_at.x, "z": a.pool_rise_at.y,
		"pool_x": a.pool_at.x, "pool_z": a.pool_at.y, "attack": "pozza"}
	for p: Dictionary in puddles.duplicate():
		if is_equal_approx(float(p["x"]), a.pool_at.x) and is_equal_approx(float(p["z"]), a.pool_at.y):
			puddles.erase(p)
	a.x = clampf(a.pool_rise_at.x, bounds.position.x + a.body, bounds.end.x - a.body)
	a.z = a.pool_rise_at.y
	var t := _nearest_knight(a, list)
	if t != null and absf(t.x - a.x) > 1.0:
		a.facing = 1 if t.x > a.x else -1
	e["dir"] = a.facing
	e["target"] = t.id if t != null else -1
	for b: FighterSim in list:
		if not b.kind.is_empty() or not b.can_be_hit() or not in_splash(a.pool_at.x, a.pool_at.y, b.x, b.z):
			continue
		if b.state == FighterSim.State.DODGE and b.state_t < FighterSim.DODGE_IFRAMES:
			continue
		if b.state == FighterSim.State.SLIPPED or b.state == FighterSim.State.ROOTED or b.state == FighterSim.State.HAUNTED \
				or b.state == FighterSim.State.PETRIFIED or b.state == FighterSim.State.EXECUTING:
			continue
		b.enter(FighterSim.State.SLIPPED)
		b.knock_v = 0.0
		events.append({"type": "slipped", "target": b.id, "x": b.x, "z": b.z, "dir": b.facing})
	a.begin_blow("fendente")
	# Gathering itself up out of the mud first, coming up with its blow already half drawn.
	a.state_t = -FighterSim.POOL_RISE + float(a.attack_data()["windup"]) * FighterSim.POOL_STRIKE
	events.append(e)


## How far behind the knight the Witness comes back: a little inside its blow's reach.
static func step_dist(a: FighterSim) -> float:
	return a.reach_of("fendente") - FighterSim.STEP_SHORT


## Where the shadow lies: behind a knight at (x, z) facing `facing`, `dist` away; in front of him
## if behind is past the edge of the arena (`body`: the Witness's half-width, kept inside).
static func step_spot(x: float, z: float, facing: int, dist: float, body: float, bnds: Rect2) -> Vector2:
	var lo := bnds.position.x + body
	var hi := bnds.end.x - body
	var behind := x - facing * dist
	if behind < lo or behind > hi:
		behind = clampf(x + facing * dist, lo, hi)
	return Vector2(behind, z)


## Roots hold him until the monster that raised them has struck at him: a blow it winds up or charges
## keeps him held past his time (if it gets to him, he has earned it: no guard, no dodge), and
## once it has passed (it missed: a blow that lands puts him in HIT) they let go. They let go too
## if the monster dies, is gone or finishes someone; FighterSim lets go after root_for anyway.
func _release_roots() -> void:
	for b: FighterSim in fighters.values():
		if b.state != FighterSim.State.ROOTED and b.state != FighterSim.State.HAUNTED and b.state != FighterSim.State.PETRIFIED:
			continue
		var m: FighterSim = fighters.get(b.rooted_by)
		if m == null or not m.is_alive() or m.state == FighterSim.State.EXECUTING:
			b.enter(FighterSim.State.IDLE)
			continue
		if m.attack == "" or m.is_ranged():
			continue
		if m.state == FighterSim.State.WINDUP or m.state == FighterSim.State.CHARGE or m.state == FighterSim.State.ACTIVE:
			b.root_for = maxf(b.root_for, b.state_t + ROOT_STRIKE_HOLD)
		elif m.state == FighterSim.State.RECOVER:
			b.enter(FighterSim.State.IDLE)


## The spectres circling a HAUNTED knight hurt him (FighterSim.HAUNT_DPS); he may go down to his knees.
func _haunt_knights(delta: float, events: Array) -> void:
	for b: FighterSim in fighters.values():
		if b.state != FighterSim.State.HAUNTED:
			continue
		var m: FighterSim = fighters.get(b.rooted_by)
		b.hp = maxf(0.0, b.hp - FighterSim.HAUNT_DPS * (m.power if m != null else 1.0) * delta)
		if b.hp <= 0.0:
			b.enter(FighterSim.State.DOWNED)
			var e := {"type": "downed", "attacker": b.rooted_by, "target": b.id, "x": b.x, "z": b.z,
				"dir": b.facing, "attack": "spettri", "hp": 0.0}
			events.append(e)


## A blow the monster is making keeps the roots on him this much longer each step, until it lands.
const ROOT_STRIKE_HOLD := 0.1


const SPACE_PUSH := 400.0   # floor units/s


## Bodies are ellipses on the floor (depth counts double), pushed apart symmetrically; two knights
## keep a guard's length more between them (FighterSim.KNIGHT_SPACE), restored at SPACE_PUSH: a
## knight getting up from his knees, or dodging in, is eased out of it, not thrown.
func _separate(list: Array, delta: float) -> void:
	for i in list.size():
		var a: FighterSim = list[i]
		if not a.is_alive() or a.entering or a.vanished():
			continue
		for j in range(i + 1, list.size()):
			var b: FighterSim = list[j]
			if not b.is_alive() or b.entering or b.vanished():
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
				a.z = clampf(a.z - push.y * share_a * 0.5, bounds.position.y, bounds.end.y)
				b.z = clampf(b.z + push.y * share_b * 0.5, bounds.position.y, bounds.end.y)


func _reset_round() -> void:
	_round_over_at = -1.0
	clods.clear()
	puddles.clear()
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

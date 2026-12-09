extends "res://scripts/bot_brain.gd"
## The Castellano's lesson (WorldSim "lezione"): the white knight stands, blocks, strikes or turns his
## back as each step wants, and the step is done when the arena's events show the pupil did it.
## game.gd uses it in place of a BotBrain: think() for the white knight's commands, hear() with the
## events of every tick, and `said` for the lines to send to the player (castellano_testi.gd ids).
## When the last step has been said, the fight ends with the pupil as winner.

const CastellanoTesti = preload("res://scripts/castellano_testi.gd")

const STEPS := ["inizio", "combo", "affondo", "caricato", "spallata", "parata", "perfetta", "fiato",
	"schivata", "spalle", "fine"]
## How many times the pupil must do it; a step missing here is only said (READ_TIME).
const NEED := {"inizio": 2, "combo": 1, "affondo": 1, "caricato": 1, "spallata": 1, "parata": 2,
	"perfetta": 1, "schivata": 1, "spalle": 1}
const READ_TIME := {"fiato": 11.0, "fine": 5.5}
const PRAISE := ["bene_1", "bene_2", "bene_3"]
const LISTEN_AFTER := 1.0    # s into a step before what he does counts (the last step's blow still landing)
const NEXT_AFTER := 1.8      # s after the praise, the next step's line
const SWING_EVERY := 2.4     # s between the white knight's blows when he attacks
const CHARGE_HOLD := 0.7     # s he holds a charged blow (FighterSim.CHARGE_MIN..CHARGE_MAX)
## He steps in until the pupil is this much inside his blow's reach (FighterSim.reach_on: two
## knights never stand closer than ~144, so a fixed distance could be never reached).
const REACH_MARGIN := 25.0
const LUNGE_ROOM := 200.0    # for the lunge he backs off to this far (well inside its reach, ~240)
const GIVE_UP := 40.0        # s on a step the pupil cannot do: he moves on anyway (nobody is stuck here)

var arena: ArenaSim = null   # set by game.gd
var pupil: int = 0
var said: Array = []         # lines to send (game.gd empties it)
var step := -1
var done := 0
var _t := 0.0
var _next_at := -1.0         # > 0: the step is done, the next one starts at this arena time
var _swing_cd := 1.5
var _hold := 0.0
var _swinging := false       # his blow (schivata step) is in the air...
var _dodged := false         # ...and the pupil rolled during it


func current() -> String:
	return STEPS[step] if step >= 0 and step < STEPS.size() else ""


func _say(id: String) -> void:
	said.append(id)


func _go(n: int) -> void:
	step = n
	done = 0
	_t = 0.0
	_next_at = -1.0
	_swing_cd = 1.5
	_hold = 0.0
	_swinging = false
	_dodged = false
	if step < STEPS.size():
		_say(STEPS[step])


func think(my_id: int, frame: Dictionary, delta: float) -> Dictionary:
	var cmd := {"move": Vector2.ZERO, "block": false, "held": false, "attack": false, "dodge": false,
		"parry": false, "special": false}
	if arena == null or arena.finished:
		return cmd
	var me: FighterSim = arena.fighters.get(my_id)
	var him: FighterSim = arena.fighters.get(pupil)
	if me == null or him == null:
		return cmd
	# Nobody tires or falls here: his life and breath, and the pupil's life, stay full.
	me.hp = me.max_hp
	me.stamina = me.max_stamina
	him.hp = him.max_hp
	if arena.time < arena.hold_until:
		return cmd
	if step < 0:
		_go(0)
	_t += delta
	if _next_at > 0.0 and arena.time >= _next_at:
		_go(step + 1)
	var id := current()
	if id.is_empty():
		return cmd
	if NEED.has(id) and _next_at < 0.0 and _t >= GIVE_UP:
		_go(step + 1)
		id = current()
	if READ_TIME.has(id) and _t >= float(READ_TIME[id]):
		if step == STEPS.size() - 1:
			arena.finished = true   # game.gd ends the match: the pupil is the winner
			arena.winner_id = pupil
			return cmd
		_go(step + 1)
		id = current()
	me.steer = id == "spalle"
	var dx := him.x - me.x
	if id in ["inizio", "combo", "affondo", "caricato", "spallata", "spalle"]:
		# The pupil strikes him: blows do not push him away (or the combo's second and third would
		# fall short), and he keeps to the pupil's lane so nothing goes wide in depth.
		me.knock_v = 0.0
		var dz := him.z - me.z
		if absf(dz) > 8.0 and int(me.state) == FighterSim.State.IDLE:
			cmd["move"] = Vector2(0.0, clampf(dz / 20.0, -1.0, 1.0))
	match id:
		"affondo":
			if absf(dx) < LUNGE_ROOM and me.x - signf(dx) * 20.0 > arena.bounds.position.x + 40.0 \
					and me.x - signf(dx) * 20.0 < arena.bounds.end.x - 40.0:
				cmd["move"] = Vector2(-signf(dx), (cmd["move"] as Vector2).y)
		"spallata":
			cmd["block"] = true
		"parata", "perfetta", "schivata":
			_strike(cmd, me, him, delta, id == "schivata")
		"spalle":   # his back to the pupil, standing still
			me.facing = -1 if dx > 0.0 else 1
	if id == "schivata":
		# A roll away takes the pupil out of reach, and then the arena tells no "dodge" (it only
		# does when the blow finds him rolling): a roll while his blow is in the air counts, once.
		var swinging := int(me.state) in [FighterSim.State.CHARGE, FighterSim.State.WINDUP, FighterSim.State.ACTIVE]
		if swinging and int(him.state) == FighterSim.State.DODGE:
			_dodged = true
		if _swinging and not swinging and _dodged:
			_credit()
		if not swinging:
			_dodged = false
		_swinging = swinging
	return cmd


## Steps in and strikes every SWING_EVERY: plain blows to parry, charged ones to dodge.
func _strike(cmd: Dictionary, me: FighterSim, him: FighterSim, delta: float, charged: bool) -> void:
	if _hold > 0.0:
		_hold -= delta
		cmd["held"] = _hold > 0.0
		return
	_swing_cd -= delta
	var dx := him.x - me.x
	var dz := him.z - me.z
	var reach := me.reach_on("fendente", him) - REACH_MARGIN
	if absf(dx) > reach or absf(dz) > 10.0:
		cmd["move"] = Vector2(signf(dx) if absf(dx) > reach else 0.0, clampf(dz / 20.0, -1.0, 1.0))
		return
	if _swing_cd <= 0.0 and int(me.state) == FighterSim.State.IDLE:
		_swing_cd = SWING_EVERY
		cmd["attack"] = true   # standing still: a plain "fendente" (FighterSim._choose_opening)
		if charged:
			_hold = CHARGE_HOLD
			cmd["held"] = true


## The arena's events of one tick: did the pupil do what this step asks?
func hear(events: Array) -> void:
	var id := current()
	if not NEED.has(id) or _next_at > 0.0 or _t < LISTEN_AFTER:
		return
	for e: Dictionary in events:
		if id == "schivata":
			continue   # counted in think, once a blow (FighterSim CHARGE..ACTIVE) found him rolling
		if _counts(id, e):
			_credit()
			if _next_at > 0.0:
				return


## One more of what this step asks: the step is done when there are enough.
func _credit() -> void:
	var id := current()
	if not NEED.has(id) or _next_at > 0.0 or _t < LISTEN_AFTER:
		return
	done += 1
	if done >= int(NEED[id]):
		_say(PRAISE[(step + done) % PRAISE.size()])
		_next_at = arena.time + NEXT_AFTER


static func _counts(id: String, e: Dictionary) -> bool:
	var t := str(e.get("type", ""))
	var by_me := int(e.get("attacker", 0)) > 0   # the pupil is the only knight with a peer id here
	var on_me := int(e.get("target", 0)) > 0
	var atk := str(e.get("attack", ""))
	match id:
		"inizio":
			return t == "hit" and by_me
		"combo":
			return t in ["hit", "block"] and by_me and atk == "rovescio"
		"affondo":
			return t in ["hit", "block"] and by_me and atk == "affondo"
		"caricato":
			return t in ["hit", "block", "guard_break"] and by_me and atk == "pesante"
		"spallata":
			return t == "guard_break" and by_me
		"parata":
			return t in ["block", "parry"] and on_me
		"perfetta":
			return t == "parry" and on_me
		"schivata":
			return t == "dodge" and on_me
		"spalle":
			return t == "hit" and by_me and bool(e.get("behind", false))
	return false

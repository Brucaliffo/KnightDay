extends RefCounted
const Monsters = preload("res://scripts/monsters.gd")
## Server-side state and combat rules for one knight.
## Pure logic: no nodes, no rendering, so it runs the same on a headless server and in tests.
## The arena is a floor seen from the side: x is left/right, z is depth (0 = back, Z_MAX = front).

enum State { IDLE, WINDUP, ACTIVE, RECOVER, BLOCK, DODGE, STAGGER, HIT, DEAD, CHARGE,
	DOWNED, EXECUTING, EXECUTED, DRINK, ROOTED, SLIPPED, HAUNTED, PETRIFIED }

const MAX_HP := 100.0
const MAX_STAMINA := 100.0

const WALK_SPEED := 195.0          # what the walk clips can carry without running on the spot
const BLOCK_SPEED := 90.0
const WINDUP_SPEED := 50.0
const MONSTER_AIM := 90.0         # a monster winding up turns after the knight in depth this fast
const MONSTER_STEP := 0.6        # a monster walking into its blow, times its walking speed
const DODGE_SPEED := 560.0
const DEPTH_FACTOR := 0.65        # moving in depth is slower, like in belt-scroller brawlers
const KNOCK_FRICTION := 1500.0

const DODGE_TIME := 0.38
const DODGE_IFRAMES := 0.26
const HIT_TIME := 0.32
const STAGGER_TIME := 0.65
const GUARD_BROKEN_TIME := 1.6    # a broken guard leaves you reeling this long: time for a free blow
const BLOCK_STUN := 0.3           # a blow on your guard pins you behind it: no attack, dodge or drink
# A monster of a later wave starts behind the floor (negative z, among the trees in the
# background) and walks forward onto it; it cannot be hit nor act until it gets there.
const ENTRY_START_Z := -150.0
const ENTRY_END_Z := 25.0
const ENTRY_SPEED := 170.0
const PARRY_WINDOW := 0.18
# Healing potion (Q): half a second with the flask at the lips, open to any blow. It is used
# up when he starts drinking; a hit before the end wastes it.
const DRINK_TIME := 0.5
const DRINK_HEAL := 40.0
const DRINK_SPEED := 50.0

const DODGE_COST := 20.0          # less than a blocked blow costs, and no pinning
const STAMINA_REGEN := 32.0
const BLOCK_REGEN := 0.0           # behind a raised guard stamina does not come back
## A knight's lunge that finds nobody (missed, or rolled away from) throws him off balance forward:
## he reels this long, unable to guard or roll, open to a free blow. Monsters do not.
const LUNGE_MISS_TIME := 0.9
const GUARD_MIN := 15.0            # stamina needed to raise the guard: out of breath you cannot block
const BODY_RADIUS := 36.0
const INPUT_BUFFER := 0.2
## A dodge pressed while he cannot move yet (hit, reeling, pinned behind his guard) waits longer:
## its buffer runs down this much slower, so it starts the moment he is free (0.2 s lasts 0.5 s).
const LOCKED_DRAIN := 0.4
# Depth: one standard band for every blow, knight or monster, big or small. Two fighters further
# apart than this in depth do not hit each other, whatever the attack or the size of the bodies
# (it used to grow with the bodies, so a big monster reached a knight two lanes away while the
# knight's blow on it went through the air).
const HIT_DEPTH := 45.0
const TOUCH := 8.0                # this close (floor units) counts as pressed against
# Knight against knight: a guard's length between them (they cannot press closer, one on top of
# the other) and their blows carry that much further, plus a little: a step back is not a miss.
# Measured on the sprites: a shield held out in guard is ~86 in front of the feet, so at 144 two
# guards just touch; at the hit frame a cut reaches 166-195, a thrust 207-252.
const KNIGHT_SPACE := 72.0
const KNIGHT_LUNGE := 20.0
# A knight's blow on a monster: the blade drawn at the hit frame reaches 130-160 past his own body
# (a thrust more), so it lands as long as it bites well into the monster's: up to ~90 floor units
# between the bodies with a cut (tests/misura_colpi.gd). Without it a cut on a big monster backing
# off a step went through the air while the blade on screen was inside it.
const KNIGHT_ON_MONSTER := 60.0

# Charged attack: keep the attack button held through the overhead windup.
const CHARGE_MIN := 0.35          # held at least this long -> heavy blow on release
const CHARGE_MAX := 1.2           # released automatically after this

# Executions. At 0 HP a knight drops to his knees (DOWNED) for DOWN_TIME seconds: anyone close
# enough can press attack to execute him; otherwise he collapses on his own.
# EXEC_* timings match the execution animation (blade reaches the neck on frame 10 of 16 at 12 fps).
const DOWN_TIME := 3.0
const EXEC_TIME := 1.4
const EXEC_HIT := 0.83
const EXEC_RANGE := 170.0         # how close (floor units) you must be to start one
const EXEC_DEPTH := 45.0
const EXEC_DIST := 105.0          # attacker is snapped this far from the victim
## A knight finishing a knight plays one film with both of them in it (sprite_knight_view.gd
## FILM, tools/arte/armi/clip/finish_cavalieri.sh), one per executor's weapon: the victim kneels this far
## (floor units, as in the film) and dies at [1] if he holds a one-handed weapon, at [2] if the two-handed sword.
const KNIGHT_FILMS := {"spadone": [270.0, 2.67, 2.5], "spada": [200.0, 1.5, 1.75],
	"ascia": [240.0, 2.0, 2.25], "mazza": [290.0, 2.5, 2.5]}
const KNIGHT_FILM_TIME := 7.0     # the film's length: the executor ends on his victory pose
const FILM_STEP_SPEED := 320.0    # floor units/s: he steps back (or in) to the film's distance first
const CHARGE_COST := 20.0
const COMBO_MAX := 3              # hits in one chain
const COMBO_CANCEL := 0.06        # recovery time before the next chained hit can start

## Every attack is data. windup/active/recover in seconds, reach and depth in floor units,
## lunge = forward speed during the active frames, guard_dmg = stamina taken from a blocker.
## parryable: false means a perfect parry does nothing special (it is treated as a block).
## breaks_guard: a blocker is staggered no matter how much stamina they have.
const ATTACKS := {
	"fendente": {"windup": 0.38, "active": 0.12, "recover": 0.32, "reach": 105.0, "depth": 24.0,
		"damage": 25.0, "knock": 220.0, "cost": 22.0, "lunge": 0.0, "guard_dmg": 30.0,
		"parryable": true, "breaks_guard": false},
	"rovescio": {"windup": 0.22, "active": 0.10, "recover": 0.28, "reach": 100.0, "depth": 28.0,
		"damage": 16.0, "knock": 240.0, "cost": 14.0, "lunge": 60.0, "guard_dmg": 24.0,
		"parryable": true, "breaks_guard": false},
	"affondo": {"windup": 0.30, "active": 0.14, "recover": 0.45, "reach": 150.0, "depth": 16.0,
		"damage": 16.0, "knock": 420.0, "cost": 24.0, "lunge": 480.0, "guard_dmg": 34.0,
		"parryable": true, "breaks_guard": false},
	"pesante": {"windup": 0.30, "active": 0.14, "recover": 0.6, "reach": 118.0, "depth": 30.0,
		"damage": 45.0, "knock": 600.0, "cost": 0.0, "lunge": 140.0, "guard_dmg": 100.0,
		"parryable": false, "breaks_guard": true},
	"spallata": {"windup": 0.16, "active": 0.12, "recover": 0.38, "reach": 78.0, "depth": 26.0,
		"damage": 5.0, "knock": 520.0, "cost": 18.0, "lunge": 360.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": true},
	# A monster's blow from afar (monsters.gd "ranged"): its times come from there (attack_data).
	"radici": {"windup": 1.5, "active": 0.2, "recover": 1.0, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"spettri": {"windup": 1.7, "active": 0.2, "recover": 0.7, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"sguardo": {"windup": 1.8, "active": 0.2, "recover": 0.7, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"passo": {"windup": 1.0, "active": 0.05, "recover": 0.0, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"fulmine": {"windup": 0.6, "active": 1.2, "recover": 0.5, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"zolla": {"windup": 0.65, "active": 0.1, "recover": 0.7, "reach": 0.0, "depth": 0.0,
		"damage": 10.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
	"pozza": {"windup": 0.9, "active": 0.05, "recover": 0.0, "reach": 0.0, "depth": 0.0,
		"damage": 0.0, "knock": 0.0, "cost": 30.0, "lunge": 0.0, "guard_dmg": 0.0,
		"parryable": false, "breaks_guard": false},
}
# A weapon whose clip for a blow is a different move: the mace's "spallata" is a swing of the mace
# ("Sbilanciato!"), drawn as far out as a cut, not a shove with the shield.
## The one-handed sets (sword, axe or mace and shield): a monster's finisher film has its "_1mano"
## version for them (sprite_knight_view.gd WEAPON_DIRS has the same names).
const ONE_HANDED := ["spada", "ascia", "mazza"]
const WEAPON_REACH := {"mazza": {"spallata": 105.0}}
## A fire-breathing monster's strong blow (monsters.gd "fire"): the flames pour out this long (the
## mouth open in its "attacco_forte" clip), land on whoever stands where they fall, through a guard.
const FIRE_DAMAGE := 30.0
const FIRE_TIME := 0.5
## Its wings (monsters.gd "gust", the dragon's "spallata": its clip "ali"): whoever stands under it is
## blown back through the air, lands on his back and gets up (his clip "sbalzato"), out of the fight
## all that time. Through a guard; a dodge saves him.
const GUST_DAMAGE := 6.0
const GUST_KNOCK := 1300.0          # floor units/s: ~560 back, eased by KNOCK_FRICTION (into its fire)
const THROWN_TIME := 2.7            # his "sbalzato" clip: flying, on his back, up again
## The horned one's roots (monsters.gd "ranged" "radici", docs/design/attacchi-a-distanza.md): they
## come up under the feet of every knight in front of it, at any distance and depth, through a guard;
## only a dodge at the right moment saves him. Its gesture is not cut short by a blow (it takes the
## damage and goes on: ArenaSim._resolve_swing), so stabbing it from afar does not stop it either. Caught, he stands ROOTED (no walking, guard, blow or
## dodge) for the profile's "hold", or until the monster's next blow has struck him (or missed): a blow
## it starts while he is held keeps him held until it lands (ArenaSim._release_roots).
## The ground stirs this long before they come up (the "rumble" event).
const ROOT_WARN := 0.4
## The slime's clod (monsters.gd "ranged" "zolla", docs/design/attacchi-a-distanza.md): MUD_LOCK
## before it throws it takes its aim, the spot where the nearest knight in front of it stands then
## (the "mud_aim" event: the cue, shown on the ground), and throws there: the clod flies MUD_FLIGHT and
## lands (ArenaSim._fly_mud). Whoever stands where it lands (MUD_RX along the floor, MUD_RZ in depth)
## and is not dodging takes its damage, through a guard, and slips (SLIPPED: down for SLIP_TIME). Hit
## or miss, the mud stays there in a puddle MUD_LIFE seconds: a knight who steps into one slips too
## (ArenaSim._slip_knights; the monsters wade through it).
const MUD_LOCK := 0.3
const MUD_FLIGHT := 0.4
const MUD_RANGE := 1100.0
const MUD_RX := 75.0
const MUD_RZ := 30.0
const MUD_LIFE := 20.0
const SLIP_TIME := 1.6
## The slime going through its puddles (monsters.gd "ranged_alt" "pozza"): when a knight keeps away
## from it and one of its puddles lies near him (within POOL_NEAR of him and at least POOL_GAIN
## nearer him than the slime is), it sinks into the mud where it stands, leaving a puddle there; for POOL_SINK it melts
## down, then it is gone (no blow touches it) and the puddle nearest him then bubbles (the "pool_warn"
## event: the cue to get away from it); at the end it rises out of it (at its edge on his side, where
## he stood when it went under; where it sank, if no puddle was near him then) facing him, gathering
## itself up out of the mud for POOL_RISE and drawing
## its blow at once, and whoever stands in that puddle slips (ArenaSim._pool_rise). The puddle it
## rose from is gone: it took its mud back.
const POOL_SINK := 0.5
const POOL_RISE := 0.3    # up out of the puddle: it gathers itself up this long...
const POOL_STRIKE := 0.5  # ...and comes up with its blow this far wound up already
const POOL_NEAR := 330.0
const POOL_GAIN := 200.0
const SLIP_SLIDE := 300.0           # floor units/s he slides on in the way he was going
## The fallen knight's spectres (monsters.gd "ranged" "spettri", docs/design/attacchi-a-distanza.md):
## it plants its sword and calls; HAUNT_WARN before, the spectres come out of the sword and fly to every
## knight in front of it (the "haunt_warn" event: the cue to dodge), then they circle his body,
## at any distance, through a guard: only a dodge then saves him. Caught, he is HAUNTED: he struggles
## on the spot (no walking, guard, blow or dodge) and loses HAUNT_DPS a second, for the profile's
## "hold" or until the fallen knight's blow has struck him (or missed), as the roots
## (ArenaSim._release_roots); it walks up to him meanwhile.
const HAUNT_DPS := 4.0
const HAUNT_WARN := 0.8             # they come out of its planted sword this long before they are on him
const SWORD_OUT := 1.1              # ...from its blade on the ground: this many times its half-width in front
## The stone guardian's gaze (monsters.gd "ranged" "sguardo", docs/design/attacchi-a-distanza.md): its
## runes light up to its eyes; GAZE_WARN before, its eyes blaze (the "gaze_warn" event: the cue to
## dodge), then a beam goes to every knight in front of it, at any distance, through a guard. Caught,
## he is PETRIFIED: stone climbs him (PETRIFY_RISE, drawn) and he stands a statue (no walking, guard,
## blow or dodge) for the profile's "hold"; no damage, but the first blow that reaches him shatters
## the stone and does PETRIFY_STRIKE times its damage.
const GAZE_WARN := 0.5
const PETRIFY_RISE := 1.0
const PETRIFY_STRIKE := 1.5
const EYES := Vector2(0.55, 0.86)   # its eyes: this share of its half-width in front, of its height
                                    # (monsters.gd "height") up
## The Witness's step (monsters.gd "ranged" "passo", docs/design/attacchi-a-distanza.md): it fades
## into smoke for STEP_VANISH and is gone (no blow touches it, nothing pushes it); a shadow spreads on
## the floor behind the knight (the "step_warn" event), following him till STEP_LOCK before the end,
## then held there ("step_lock"); it comes back on the shadow facing him and draws its own blow at
## once (ArenaSim._step_appear): parried, dodged, or out of reach of the shadow, like any blow.
const STEP_VANISH := 0.4
const STEP_LOCK := 0.3
const STEP_SHORT := 40.0            # the shadow this much nearer him than its blow's reach
## The Witness's lightning (its rage's blow from afar, monsters.gd "rage" "ranged" "fulmine"): its
## free hand crackles all the windup (the "zap_warn" event: the cue), then a stream of lightning leaves
## it for the whole of "active" and goes to the nearest knight in front of it, within ZAP_RANGE
## (ArenaSim._zap). A knight dodging as it starts is missed altogether; one behind his guard, facing it,
## loses ZAP_GUARD stamina a second instead (no guard left: it gets through); otherwise he stands
## shaking (held in HIT) and loses ZAP_DPS a second.
const ZAP_DPS := 6.0
const ZAP_GUARD := 18.0
const ZAP_RANGE := 900.0
const ZAP_HOLD := 0.16              # ...held this far into his reeling (HIT), the clip's pose

## The basic overhead cut, used as "typical reach" by the bot and tests.
const REACH: float = 105.0
const DEPTH_REACH: float = 24.0

## Stable integer ids for the network snapshot.
const ATTACK_NAMES := ["", "fendente", "rovescio", "affondo", "pesante", "spallata", "radici", "zolla", "spettri", "sguardo", "passo", "fulmine", "pozza"]

var id: int = 0
var display_name: String = ""
var color_index: int = 0
var x: float = 0.0
var z: float = 0.0
var facing: int = 1
var state: State = State.IDLE
var state_t: float = 0.0
var max_hp: float = MAX_HP        # monsters can be tougher or weaker than a knight
var power: float = 1.0            # damage multiplier (monster difficulty)
var kind: String = ""             # monster type (scripts/monsters.gd), "" for a knight
var speed_mult: float = 1.0        # walking speed, times a knight's
var body: float = BODY_RADIUS      # half-width on the floor (monsters are bigger)
var slow: float = 1.0              # wind-up and recovery, times a knight's (monsters)
var entering: bool = false         # walking in from the back of the arena (lair waves)
var enter_x: float = NAN            # ...or from a side, to this x (a level 1 swarm: game.gd _next_swarm)
var fixed: bool = false            # never moves (monsters.gd "fixed": the dragon)
var gust: Array = []               # its shove is a beat of its wings: [reach, windup, active, recover] (monsters.gd "gust")
var thrown := false                 # a knight: blown back by the wings (STAGGER for THROWN_TIME), his own clip
var fire_zone: Array = []          # its strong blow is fire, landing this far from it [near, far] (monsters.gd "fire")
var fire_mult: float = 1.0         # a knight: the dragon's fire on him, times this (WorldSim.fire_resist)
var ranged: Dictionary = {}        # a monster's blow from afar (monsters.gd "ranged"): started by special_seq
var rumbled := false               # ...the ground under the knights has stirred (ArenaSim "rumble")
var rooted_by: int = 0             # a knight ROOTED: the monster whose roots hold him
var root_for: float = 0.0          # ...for at most this long
var mud_at := Vector2(NAN, NAN)    # a monster's clod: where it will land (x, z; set MUD_LOCK before it throws)
var step_at := Vector2(NAN, NAN)   # the Witness's step: where it comes back (behind step_target)
var step_target: int = -1
var step_locked := false
var pool_at := Vector2(NAN, NAN)   # the slime under the mud: the puddle it will rise from
var pool_rise_at := Vector2(NAN, NAN)   # ...and where in it it comes up
var pool_picked := false           # ...picked as it went under
var pool_press := false            # its brain asks for the puddles, not its clod, on its next special press
var pool_ready := false            # ...there is one near a knight now (ArenaSim._pool_scan)
var ranged_alt: Dictionary = {}    # a second blow from afar, taken in turn with "ranged" (the Witness's rage)
var alt_next := false              # ...the next one is it
var zap_target: int = -1           # its lightning: on him (-1 not yet chosen, -2 on nobody)
var zap_guarded := false           # ...and he has it on his guard
var in_mud := false                # a knight: standing in a puddle already (he slips stepping into one)
var weapon: String = ""           # a knight's weapon: picks his clips (sprite_knight_view.gd)
var potions: int = 0               # healing potions he brought (the map's inventory)
var regen: float = 1.0             # stamina regeneration, times normal (vigour potion)
## From the weapon and the shield (world_sim.gd WEAPONS / SHIELDS); 1 / 0 for monsters.
var cost_mult: float = 1.0         # stamina per blow, times normal
var reach_bonus: float = 0.0       # extra reach of every blow
var guard_break: float = 1.0       # stamina my blows take from a guard, times normal
var guard_mult: float = 1.0        # stamina I lose when a blow lands on my guard, times normal
var parry_bonus: float = 0.0       # extra time for a perfect parry
var bash: float = 1.0              # damage of my shield bash ("spallata"), times normal
var bash_stun: float = 0.0         # seconds more my shield bash leaves the foe reeling
var guard_stun: float = 0.0        # seconds still pinned behind the guard (BLOCK_STUN)
var stagger_for: float = STAGGER_TIME   # how long this STAGGER lasts (longer for a broken guard)
var drink_event: int = 0           # 1: started drinking, 2: healed (read and cleared by the arena)
var tired_event := false           # a knight's blow did not start for lack of stamina (read and cleared by the arena)
var _tired_told := false           # ...said once per press
var _dodge_tired_told := false     # the same for a dodge or a guard refused for lack of breath
## A guard raised just in time turns into a perfect parry. A bot's guard does only when the bot
## meant it (BotBrain sets it, as often as the difficulty's "parry" says); otherwise it is a block,
## even when its reflexes raised it late.
var parry_ok := true
var hp: float = MAX_HP
var max_stamina: float = MAX_STAMINA   # monsters: from their points (monsters.gd)
var stamina: float = MAX_STAMINA
var wins: int = 0
var dodge_vec: Vector2 = Vector2.RIGHT
var knock_v: float = 0.0
var hit_this_swing: Array[int] = []
var lunge_landed := false          # this swing found someone (a hit, a guard, a parry), not air or a roll
var attack: String = ""           # current attack while WINDUP / CHARGE / ACTIVE / RECOVER
var combo: int = 0                # hits so far in the current chain
var can_execute: bool = true       # false for first-level monsters (Monsters.finishes)
var exec_hit: float = EXEC_HIT      # a monster's finisher may be slower (monsters.gd)
var exec_time: float = EXEC_TIME
var finish: int = 0               # which finisher film: 0 "esecuzione", 1 "esecuzione_b", 2 "esecuzione_c"
var exec_far: float = 0.0         # its finisher starts this much farther from the knight (from afar)
var exec_near: Array = []         # [exec_hit, exec_time] of the near version of the second (monsters.gd "exec_c")
var exec_hits: Array = []         # exec_hit of each finisher film (FighterSim.finish), the knight with the two-handed sword
var exec_zones: Array = []        # [near, mid, far]: its finisher picked by the knight's distance (monsters.gd)
var zone_turn := false            # between mid and far: fire, then jaws, then fire again
var exec_times: Array = []        # exec_time of each finisher film, with exec_zones
var exec_hits_1mano: Array = []   # and with a one-handed set (monsters.gd "exec_1mano"): set at each execution
var exec_back_time: float = 0.0   # how long its finisher from afar backs away first (monsters.gd "exec_b")
var exec_back: float = 0.0        # seconds it first backs away to the film's distance (from afar), then the finisher
var exec_from: float = 0.0        # where it backs away from and to (x) in those seconds
var exec_to: float = 0.0
var exec_target: int = 0          # victim while EXECUTING
var exec_done: bool = false       # the execution blow has landed

var in_move: Vector2 = Vector2.ZERO   # x = horizontal, y = depth
## A player's knight turns where he is told: left or right turns him (ArenaSim._update_facing), held
## with "retreat" (Shift, L2 on the pad) he steps back without turning. Bots and monsters (steer
## false) keep turning by themselves to the nearest foe.
var steer: bool = false
var in_retreat: bool = false
var in_block: bool = false
var _block_fresh: bool = false     # the guard was raised (pressed) since the last tick
var in_attack_held: bool = false
var _last_attack_seq: int = 0
var _last_dodge_seq: int = 0
var _attack_buffer: float = 0.0
var _dodge_buffer: float = 0.0
var _last_drink_seq: int = 0
var _drink_buffer: float = 0.0
var _last_special_seq: int = 0
var _special_buffer: float = 0.0


func _init(p_id: int, p_name: String, p_color: int, p_x: float, p_z: float) -> void:
	id = p_id
	display_name = p_name
	color_index = p_color
	x = p_x
	z = p_z


## Inputs come from an untrusted client: clamp them, and treat presses as
## increasing counters so a dropped unreliable packet never loses an attack.
func apply_input(move_x: float, move_z: float, block: bool, attack_held: bool,
		attack_seq: int, dodge_seq: int, drink_seq: int = 0, special_seq: int = 0) -> void:
	in_move = Vector2(clampf(move_x, -1.0, 1.0), clampf(move_z, -1.0, 1.0)).limit_length(1.0)
	if block and not in_block:
		_block_fresh = true
		_dodge_tired_told = false
	in_block = block
	in_attack_held = attack_held
	if attack_seq > _last_attack_seq:
		_last_attack_seq = attack_seq
		_attack_buffer = INPUT_BUFFER
		_tired_told = false
	if dodge_seq > _last_dodge_seq:
		_last_dodge_seq = dodge_seq
		_dodge_buffer = INPUT_BUFFER
		_dodge_tired_told = false
	if drink_seq > _last_drink_seq:
		_last_drink_seq = drink_seq
		_drink_buffer = INPUT_BUFFER
	if special_seq > _last_special_seq:
		_last_special_seq = special_seq
		_special_buffer = INPUT_BUFFER


func enter(s: State) -> void:
	state = s
	state_t = 0.0
	stagger_for = STAGGER_TIME
	thrown = false
	if s != State.ROOTED and s != State.HAUNTED and s != State.PETRIFIED:
		rooted_by = 0
	if s != State.BLOCK:
		guard_stun = 0.0
	if s != State.WINDUP and s != State.CHARGE and s != State.ACTIVE and s != State.RECOVER:
		attack = ""
		combo = 0


## Can a normal attack touch this knight? Not when down or being executed.
func can_be_hit() -> bool:
	return state != State.DEAD and state != State.DOWNED and state != State.EXECUTED \
		and state != State.EXECUTING and not entering and not vanished()   # an execution cannot be interrupted


## The Witness gone into smoke, mid-step, or the slime under the mud: nothing touches it till it comes back.
func vanished() -> bool:
	if attack == "pozza":
		return state == State.ACTIVE or (state == State.WINDUP and state_t >= POOL_SINK)
	return attack == "passo" and (state == State.ACTIVE or (state == State.WINDUP and state_t >= STEP_VANISH))


## Starts a blow at no cost (the Witness's, as it comes back out of its step).
func begin_blow(p_attack: String) -> void:
	hit_this_swing.clear()
	state = State.WINDUP
	state_t = 0.0
	attack = p_attack
	combo = 1


## Has a pending attack press; used by the arena to turn it into an execution.
func attack_pressed() -> bool:
	return _attack_buffer > 0.0


## Forgets a buffered attack press (a monster still sizing the knight up, see ArenaSim.engage_at).
func drop_attack() -> void:
	_attack_buffer = 0.0
	_special_buffer = 0.0


## Stands still in guard, whatever is pressed (the countdown before a fight, ArenaSim.hold_until).
func hold() -> void:
	in_move = Vector2.ZERO
	in_block = false
	in_attack_held = false
	_attack_buffer = 0.0
	_dodge_buffer = 0.0
	_drink_buffer = 0.0
	_special_buffer = 0.0


func start_execution(victim_id: int) -> void:
	_attack_buffer = 0.0
	exec_target = victim_id
	exec_done = false
	exec_back = 0.0   # the arena sets it after, for a finisher from afar
	state = State.EXECUTING
	state_t = 0.0


## How far this fighter's blow lands, from its position to a knight-sized target's: a knight's
## attack reach plus his gear's, a monster's as measured on its art (monsters.gd "hit").
func reach_of(p_attack: String) -> float:
	if p_attack == "spallata" and not gust.is_empty():
		return float(gust[0])
	var base := float(WEAPON_REACH.get(weapon, {}).get(p_attack, ATTACKS.get(p_attack, ATTACKS["fendente"])["reach"]))
	var own := base + reach_bonus + extra()
	return own if kind.is_empty() else Monsters.hit_reach(kind, p_attack, own)


## Floor units between two bodies on top of their half-widths: a guard's length between knights.
static func space_between(a, b) -> float:
	return KNIGHT_SPACE if a.kind.is_empty() and b.kind.is_empty() and a.can_be_hit() and b.can_be_hit() else 0.0


## How far this fighter's blow lands on that one (centre to centre, along the floor).
func reach_on(p_attack: String, b) -> float:
	var r: float = reach_of(p_attack) + float(b.extra())
	if not kind.is_empty():
		return r
	return r + (KNIGHT_SPACE + KNIGHT_LUNGE if b.kind.is_empty() else KNIGHT_ON_MONSTER)


## How much further than a knight this fighter's body reaches out (0 for a knight).
func extra() -> float:
	return body - BODY_RADIUS


## How far off in depth a blow still lands: the same for everyone (HIT_DEPTH).
static func depth_band() -> float:
	return HIT_DEPTH


## Bodies are ellipses half as deep as wide: are these two against each other?
static func touching(dx: float, dz: float, body_a: float, body_b: float) -> bool:
	return Vector2(dx, dz * 2.0).length() <= body_a + body_b + TOUCH


## Monsters fight on the same side: they never hit, face or chase each other.
func ally(o) -> bool:   # o: another FighterSim
	return o != self and not kind.is_empty() and not o.kind.is_empty()


## Side in the arena: all monsters together, every knight on his own.
func side() -> String:
	return "monsters" if not kind.is_empty() else str(id)


func is_alive() -> bool:
	return state != State.DEAD


func attack_data() -> Dictionary:
	var d := timing(attack, slow)
	if attack == "pesante" and not fire_zone.is_empty():
		d = d.duplicate()
		d["fire"] = true
		d["damage"] = FIRE_DAMAGE
		d["active"] = FIRE_TIME
		d["lunge"] = 0.0
	elif attack == "spallata" and gust.size() >= 4:
		d = d.duplicate()
		d["gust"] = true
		d["damage"] = GUST_DAMAGE
		d["knock"] = GUST_KNOCK
		d["windup"] = float(gust[1])
		d["active"] = float(gust[2])
		d["recover"] = float(gust[3])
		d["lunge"] = 0.0
		d["cost"] = 0.0
	elif is_ranged():
		d = d.duplicate()   # its own times, not stretched by its slowness: the clip is cut for them
		d[{"radici": "roots", "zolla": "mud", "spettri": "haunt", "sguardo": "petrify", "passo": "step",
			"fulmine": "zap", "pozza": "pool"}.get(attack, "roots")] = true
		var r := ranged if attack == str(ranged.get("kind", "")) else ranged_alt
		for k in ["windup", "active", "recover"]:
			d[k] = float(r.get(k, d[k]))
	return d


## Is the blow under way its blow from afar (monsters.gd "ranged": roots, clod)?
func is_ranged() -> bool:
	return attack != "" and (attack == str(ranged.get("kind", "")) or attack == str(ranged_alt.get("kind", "")))


## Its blow from afar to raise now: "ranged", or in turn with it "ranged_alt" if it has one.
func next_ranged() -> String:
	if str(ranged_alt.get("kind", "")) == "pozza":   # through its puddles when asked and one lies near him
		var pool := pool_press and pool_ready
		pool_press = false
		return "pozza" if pool else str(ranged.get("kind", "radici"))
	if alt_next and not ranged_alt.is_empty():
		return str(ranged_alt.get("kind", ""))
	return str(ranged.get("kind", "radici"))


## Is a knight this far from it (along the floor) where its flames fall?
func in_fire(dist: float) -> bool:
	return fire_zone.size() >= 2 and dist >= float(fire_zone[0]) and dist <= float(fire_zone[1])


## An attack's data with wind-up and recovery stretched by `p_slow` (1 = a knight's).
static func timing(p_attack: String, p_slow: float) -> Dictionary:
	var d: Dictionary = ATTACKS.get(p_attack, ATTACKS["fendente"])
	if p_slow == 1.0:
		return d
	d = d.duplicate()
	d["windup"] = float(d["windup"]) * p_slow
	d["recover"] = float(d["recover"]) * (1.0 + (p_slow - 1.0) * 0.5)
	return d


func reset_for_round(p_x: float, p_z: float) -> void:
	x = p_x
	z = p_z
	hp = max_hp
	stamina = max_stamina
	knock_v = 0.0
	_attack_buffer = 0.0
	_dodge_buffer = 0.0
	_drink_buffer = 0.0
	_special_buffer = 0.0
	hit_this_swing.clear()
	in_mud = false
	enter(State.IDLE)


## Which attack a fresh press starts, from what else the player is holding.
func _choose_opening() -> String:
	if in_block:
		return "spallata"
	if in_move.x * facing > 0.5:
		return "affondo"
	return "fendente"


func _start_attack(kind: String) -> bool:
	var cost: float = float(ATTACKS[kind]["cost"]) * cost_mult
	if stamina < cost:
		if self.kind.is_empty() and not _tired_told:   # tell the player why nothing happened
			tired_event = true
			_tired_told = true
		return false
	stamina -= cost
	_attack_buffer = 0.0
	hit_this_swing.clear()
	lunge_landed = false
	rumbled = false
	mud_at = Vector2(NAN, NAN)
	step_at = Vector2(NAN, NAN)
	step_target = -1
	step_locked = false
	pool_at = Vector2(NAN, NAN)
	pool_picked = false
	zap_target = -1
	zap_guarded = false
	state = State.WINDUP
	state_t = 0.0
	attack = kind
	combo += 1
	return true


func _start_dodge() -> void:
	_dodge_buffer = 0.0
	_attack_buffer = 0.0
	stamina -= DODGE_COST
	dodge_vec = in_move.normalized() if in_move.length() > 0.2 else Vector2(-facing, 0)
	enter(State.DODGE)


## Tells the player once per press that he is out of breath (the arena shows "Senza fiato!").
func _tell_tired() -> void:
	if kind.is_empty() and not _dodge_tired_told:
		tired_event = true
		_dodge_tired_told = true


func tick(delta: float, bounds: Rect2) -> void:
	if entering:
		state_t += delta
		var arrived := false
		if is_nan(enter_x):
			z = move_toward(z, ENTRY_END_Z, ENTRY_SPEED * speed_mult * delta)
			arrived = z >= ENTRY_END_Z
		else:
			x = move_toward(x, enter_x, ENTRY_SPEED * speed_mult * delta)
			arrived = x == enter_x
		if arrived:
			entering = false
			enter_x = NAN
			_attack_buffer = 0.0   # presses made on the way in do not count
			_dodge_buffer = 0.0
		return
	if state == State.DOWNED or state == State.EXECUTED or state == State.EXECUTING:
		state_t += delta
		knock_v = move_toward(knock_v, 0.0, KNOCK_FRICTION * delta)
		x = clampf(x + knock_v * delta, bounds.position.x, bounds.end.x)
		if state == State.DOWNED and state_t >= DOWN_TIME:
			enter(State.DEAD)
		elif state == State.EXECUTING and exec_back > 0.0:
			var k := clampf(state_t / exec_back, 0.0, 1.0)
			x = lerpf(exec_from, exec_to, k * k * (3.0 - 2.0 * k))   # backing away, eased
		if state == State.EXECUTING and state_t >= exec_back + exec_time:
			enter(State.IDLE)
		return
	if state == State.DEAD:
		state_t += delta   # views time the body falling from this
		if fixed:
			return
		knock_v = move_toward(knock_v, 0.0, KNOCK_FRICTION * delta)
		x = clampf(x + knock_v * delta, bounds.position.x, bounds.end.x)
		return

	state_t += delta
	guard_stun = maxf(0.0, guard_stun - delta)
	var block_pressed := _block_fresh and in_block
	_block_fresh = false
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	var locked := state == State.HIT or state == State.STAGGER or state == State.ROOTED or state == State.SLIPPED or state == State.HAUNTED \
		or state == State.PETRIFIED \
		or guard_stun > 0.0
	_dodge_buffer = maxf(0.0, _dodge_buffer - delta * (LOCKED_DRAIN if locked else 1.0))
	_drink_buffer = maxf(0.0, _drink_buffer - delta)
	_special_buffer = maxf(0.0, _special_buffer - delta)
	var a := attack_data()

	# Raising the guard calls off a blow still being drawn back (or its follow-through): the
	# stamina it cost is gone, but the hit coming in is blocked. Not once it lands (ACTIVE).
	if block_pressed and stamina >= GUARD_MIN and attack != "spallata" and not is_ranged() \
			and (state == State.WINDUP or state == State.CHARGE or state == State.RECOVER):
		_attack_buffer = 0.0
		enter(State.BLOCK)
		return
	# A knight's dodge calls it off the same way (a shield's guard could, a two-handed sword's
	# dodge could not: the press was lost while his own blow played out).
	if _dodge_buffer > 0.0 and kind.is_empty() \
			and (state == State.WINDUP or state == State.CHARGE or state == State.RECOVER):
		if stamina >= DODGE_COST:
			_start_dodge()
			return
		_tell_tired()

	match state:
		State.IDLE, State.BLOCK:
			if state == State.BLOCK and guard_stun > 0.0:
				pass   # pinned by the blow that just landed on the guard
			elif _drink_buffer > 0.0 and potions > 0:
				_drink_buffer = 0.0
				potions -= 1
				drink_event = 1
				enter(State.DRINK)
			elif _special_buffer > 0.0 and not ranged.is_empty() and state == State.IDLE \
					and _start_attack(next_ranged()):
				_special_buffer = 0.0
				if not ranged_alt.is_empty():
					alt_next = not alt_next
			elif _attack_buffer > 0.0 and _start_attack(_choose_opening()):
				pass
			elif _dodge_buffer > 0.0 and stamina >= DODGE_COST:
				_start_dodge()
			elif state == State.IDLE and in_block and stamina >= GUARD_MIN:
				enter(State.BLOCK)
			elif state == State.BLOCK and not in_block:
				enter(State.IDLE)
			elif _dodge_buffer > 0.0 or (block_pressed and state == State.IDLE):
				_tell_tired()   # a dodge or a guard refused: out of breath
		State.WINDUP:
			if state_t >= float(a["windup"]):
				# Still holding the button at the top of an overhead swing: start charging.
				if attack == "fendente" and in_attack_held and combo == 1 and stamina >= CHARGE_COST:
					state = State.CHARGE
					state_t = 0.0
				else:
					state = State.ACTIVE
					state_t = 0.0
		State.CHARGE:
			if not in_attack_held or state_t >= CHARGE_MAX:
				var charged := state_t >= CHARGE_MIN
				attack = "pesante" if charged else "fendente"
				if charged:
					stamina -= CHARGE_COST
				state = State.WINDUP if charged else State.ACTIVE
				state_t = 0.0
		State.ACTIVE:
			if state_t >= float(a["active"]):
				if attack == "affondo" and kind.is_empty() and not lunge_landed:
					enter(State.STAGGER)
					stagger_for = LUNGE_MISS_TIME
				else:
					state = State.RECOVER
					state_t = 0.0
		State.RECOVER:
			# Chain: another press during recovery flows into the next hit.
			if _attack_buffer > 0.0 and state_t >= COMBO_CANCEL and combo < COMBO_MAX \
					and (attack == "fendente" or attack == "rovescio"):
				var next := "rovescio" if attack == "fendente" else "fendente"
				if _start_attack(next):
					return
			if state_t >= float(a["recover"]):
				enter(State.IDLE)
		State.DODGE:
			if state_t >= DODGE_TIME:
				enter(State.IDLE)
		State.HIT:
			if state_t >= HIT_TIME:
				enter(State.IDLE)
		State.STAGGER:
			if state_t >= stagger_for:
				enter(State.IDLE)
		State.ROOTED:
			knock_v = 0.0
			if state_t >= root_for:
				enter(State.IDLE)
		State.HAUNTED:   # the spectres round him (ArenaSim._haunt_knights hurts him)
			knock_v = 0.0
			if state_t >= root_for:
				enter(State.IDLE)
		State.PETRIFIED:   # a statue: the first blow on him shatters it (ArenaSim), or it crumbles
			knock_v = 0.0
			if state_t >= root_for:
				enter(State.IDLE)
		State.SLIPPED:   # down in the mud, sliding on (knock_v), then up again
			if state_t >= SLIP_TIME:
				enter(State.IDLE)
		State.DRINK:
			if state_t >= DRINK_TIME:
				hp = minf(max_hp, hp + DRINK_HEAL)
				drink_event = 2
				enter(State.IDLE)

	if state == State.IDLE or state == State.DODGE or state == State.HIT \
			or state == State.STAGGER or state == State.RECOVER or state == State.DRINK or state == State.ROOTED:
		stamina = minf(max_stamina, stamina + STAMINA_REGEN * regen * delta)
	elif state == State.BLOCK:
		stamina = minf(max_stamina, stamina + STAMINA_REGEN * BLOCK_REGEN * regen * delta)

	if fixed:   # planted where it stands: no walking, no lunge, no knock-back
		knock_v = 0.0
		return
	var v := Vector2.ZERO
	match state:
		State.IDLE:
			v = in_move * WALK_SPEED * speed_mult
		State.BLOCK:
			v = in_move * BLOCK_SPEED
		State.WINDUP, State.CHARGE:
			v = in_move * WINDUP_SPEED
			if not kind.is_empty():
				v.y = in_move.y * MONSTER_AIM
				# A monster lunges into its blow: stepping back is not enough to make it miss.
				v.x = in_move.x * maxf(WINDUP_SPEED, WALK_SPEED * speed_mult * MONSTER_STEP)
			if is_ranged():
				v = Vector2.ZERO   # planted: its arms raised over the ground, the clod drawn back
		State.DRINK:
			v = in_move * DRINK_SPEED
		State.ACTIVE:
			v = Vector2(facing * float(attack_data()["lunge"]), 0.0)
		State.DODGE:
			v = dodge_vec * DODGE_SPEED * (1.0 - 0.6 * state_t / DODGE_TIME)
	v.y *= DEPTH_FACTOR
	v.x += knock_v
	knock_v = move_toward(knock_v, 0.0, KNOCK_FRICTION * delta)
	x = clampf(x + v.x * delta, bounds.position.x, bounds.end.x)
	z = clampf(z + v.y * delta, bounds.position.y, bounds.end.y)


func to_array() -> Array:
	return [id, x, z, facing, int(state), state_t, hp, stamina, color_index, wins,
		maxi(ATTACK_NAMES.find(attack), 0), max_hp, kind, potions, max_stamina, weapon, finish, exec_back,
		1 if thrown else 0, slow, 1 if pool_ready else 0]

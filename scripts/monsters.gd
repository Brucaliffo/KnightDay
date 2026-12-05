extends RefCounted
const ResFile = preload("res://scripts/res_file.gd")
## Monster types: how they fight and how big they are drawn. Pure data, shared by the server
## (world_sim picks one per lair, game.gd/bot_brain.gd make it fight) and the client view.
##
## Art: assets/characters/monsters/<id>/<clip>/ made with tools/video_to_sprites.py --out.
## Clips: guardia, camminata, attacco, attacco_forte, colpito, morte, difesa (optional).
## A monster without art is drawn as a dark knight (the old placeholder).
##
## Fields:
##   height   on-screen height in the arena as drawn, hunched or not (a knight is 240 with the
##            plume, about 215 without: a hunched man of normal size comes out around 165)
##   body     half-width of the body on the floor, for pushing apart, reach and how deep it is to
##            hit and to be hit (a knight is 36)
##   shift    pixels the sprite is drawn back, so the body (not the feet) sits on the position
##            body and shift: godot --path . -s tests/measure_body.gd -- <id>, once the art is in
##            (run it again after changing height or shift).
##            Without art the monster is drawn as a knight and gets a knight's body.
##   slow     attack wind-up and recovery, times a knight's (big monsters telegraph more)
##   speed    walking speed, times a knight's
##   attacks  which knight attacks it may use; they all play its "attacco" clip
##   heavy    it can charge an unblockable blow ("attacco_forte")
##   defence  "block", "dodge" or "" (what its "difesa" clip shows)
##   combo    longest chain of normal attacks
##   reach    optional: how much further than its body its weapon lands a blow (sickle, bell);
##            not used when "hit" is there
##   hit      [normal, strong]: from its position, how far its blow lands (on a knight's position),
##            measured on the art at the clip's hit frame like a knight's (weapon tip + 10):
##            every attack played by "attacco" uses the first, "attacco_forte" the second
##   light    optional brightness for art painted darker or lighter than the others (1 = as painted)
##   finish   optional: what its finisher ("esecuzione" clip) does to the knight
##            "devour" = one film of monster and knight together (devour.gd), eaten or not
##   exec_hit, exec_time  optional: when the finisher kills, and how long it holds the monster
##   exec_b   optional [exec_hit, exec_time, far, back] of a second finisher ("esecuzione_b" clip):
##            the fights take turns with the two (game.gd, FighterSim.finish); far: it is played
##            that much farther from the knight (the Testimone lifts him from afar), the monster
##            first backing away for `back` seconds ("difesa" clip, FighterSim.exec_back)
##   exec_c   optional [exec_hit, exec_time] of the near version of the second ("esecuzione_c"):
##            played instead when the knight kneels right up against it (ArenaSim.NEAR_FINISH)
##   exec_zones  optional [near, mid, far]: its finisher picked by how far the knight kneels from it
##            (the dragon, which cannot walk up to him): nearer than `near` the third ("exec_c"),
##            nearer than `mid` the second ("exec_b"), nearer than `far` the second and the first by
##            turns, else the first; no taking turns by fight
##   finish_b, finish_c  optional: what the second and the third finisher do (as "finish");
##            "eat" = the jaws close on him and he is gone, "crush" = flattened under its foot
##   exec_1mano  optional exec_hit of each of those films in its "_1mano" version (the knight of a
##            one-handed set, FighterSim.ONE_HANDED), when it kills at another moment
##   ghost    optional [top, bottom] opacity of a see-through monster (spettro), fainter shadow
##   lift     optional gamma: >1 opens the darks, <1 deepens washed-out art (1 = as painted)
##   fixed    optional: it never walks (the dragon, too big for the stage), planted at "at" [x, z]
##   fire     optional [near, far]: its strong blow is a breath of fire (the dragon) that lands on
##            whoever is that far from it, at any depth: a guard does not stop it, only a dodge or
##            standing nearer or further; a knight's "fire" (WorldSim.fire_resist) scales it, and the
##            arena draws the flames (arena_fire.gd)
##   ranged   optional: its blow from afar against a knight who keeps away (docs/design/attacchi-a-distanza.md):
##            {"kind": the blow (FighterSim "radici", "zolla", "spettri", "sguardo", "passo"), "windup", "active", "recover": its times in
##            seconds (its "distanza" clip is cut for them), "hold": how long the roots hold him}.
##            When it comes: bot_brain.gd _ranged, how often: difficulty.gd "ranged_cd"
##   ranged_alt  optional: a second blow from afar, as "ranged"; "pozza" (the slime through its puddles)
##            is taken instead of "ranged" whenever one of its puddles lies near the knight (FighterSim.next_ranged)
##   zoom     optional: the fighters of this fight are drawn this much smaller, as from further away
##            (the screen stays still: the dragon looks huge)
##   exec_clip  optional: the clip it plays for its finisher instead of "esecuzione" (the dragon: its
##              breath, aimed at the knight wherever he kneels, scripts/arena_fire.gd)
##   finish "burn"  its finisher breathes on the knight's own kneeling sprite, which burns to ash
##            (arena_fire.gd); no knight in the film

## Per zone, by lair level 1..3 (names are in WorldSim.MONSTERS, same order).
const BY_ZONE := {
	"palude": ["mantide", "annegato", "melmoide"],
	"rovine": ["scheletro", "spettro", "cavaliere_caduto"],
	"foresta": ["spinoso", "lupo_mannaro", "cornuto"],
	"monti": ["orco", "troll", "guardiano"],
}

const TYPES := {
	"mantide": {"hit": [321.0, 220.0], "stats": [3, 1, 2, 2], "body": 163.0, "shift": 49.0, "height": 220.0, "speed": 1.0, "attacks": ["fendente"], "heavy": true, "defence": "dodge", "combo": 0},
	"annegato": {"hit": [311.0, 248.0], "stats": [3, 4, 2, 3], "body": 150.0, "shift": 20.0, "reach": 20.0, "height": 260.0, "speed": 0.95, "attacks": ["fendente", "affondo"], "heavy": true, "defence": "block", "combo": 1, "finish": "devour", "exec_hit": 4.92, "exec_time": 5.9},
	"melmoide": {"hit": [295.0, 248.0], "stats": [5, 7, 2, 4], "body": 120.0, "shift": 44.0, "height": 265.0, "speed": 0.41, "attacks": ["fendente"], "heavy": true, "defence": "block", "combo": 1, "finish": "devour", "exec_hit": 4.17, "exec_time": 5.9, "ranged": {"kind": "zolla", "windup": 0.65, "active": 0.1, "recover": 0.7}, "ranged_alt": {"kind": "pozza", "windup": 0.9, "active": 0.05, "recover": 0.0}},
	"scheletro": {"hit": [229.0, 147.0], "stats": [2, 1, 3, 2], "body": 91.0, "shift": 29.0, "height": 205.0, "speed": 1.0, "attacks": ["fendente", "rovescio"], "heavy": true, "defence": "block", "combo": 2},
	"spettro": {"hit": [250.0, 200.0], "stats": [3, 2, 3, 4], "body": 128.0, "shift": 44.0, "ghost": [0.75, 0.45], "height": 250.0, "speed": 1.1, "attacks": ["fendente", "rovescio"], "heavy": true, "defence": "dodge", "combo": 2, "finish": "devour", "exec_hit": 4.83, "exec_time": 5.9},
	"cavaliere_caduto": {"hit": [235.0, 214.0], "stats": [5, 5, 3, 5], "body": 135.0, "shift": 11.0, "height": 255.0, "speed": 0.9, "attacks": ["fendente", "rovescio", "affondo"], "heavy": true, "defence": "block", "combo": 2, "finish": "devour", "exec_hit": 4.67, "exec_time": 5.9, "ranged": {"kind": "spettri", "windup": 1.7, "active": 0.2, "recover": 0.7, "hold": 3.5}},
	"spinoso": {"hit": [186.0, 326.0], "stats": [2, 3, 1, 2], "body": 131.0, "shift": 21.0, "dodge_clip": false, "height": 220.0, "speed": 1.05, "attacks": ["fendente", "rovescio"], "heavy": true, "defence": "dodge", "combo": 2},
	"lupo_mannaro": {"hit": [201.0, 122.0], "stats": [4, 2, 4, 2], "body": 122.0, "shift": 21.0, "height": 260.0, "speed": 1.25, "attacks": ["fendente", "rovescio", "affondo"], "heavy": true, "defence": "dodge", "combo": 2, "finish": "devour", "exec_hit": 2.5, "exec_time": 5.9},
	"cornuto": {"hit": [146.0, 217.0], "stats": [6, 7, 2, 3], "body": 158.0, "shift": 5.0, "height": 360.0, "speed": 0.7, "attacks": ["fendente"], "heavy": true, "defence": "block", "combo": 1, "finish": "devour", "exec_hit": 4.33, "exec_time": 5.9, "exec_1mano": [5.29], "ranged": {"kind": "radici", "windup": 1.5, "active": 0.2, "recover": 0.6, "hold": 3.0}},
	"orco": {"hit": [330.0, 346.0], "stats": [3, 3, 1, 1], "body": 100.0, "height": 270.0, "speed": 0.85, "attacks": ["fendente"], "heavy": true, "defence": "block", "combo": 1},
	"troll": {"hit": [431.0, 264.0], "stats": [4, 6, 1, 1], "body": 180.0, "shift": 22.0, "height": 340.0, "speed": 0.6, "attacks": ["fendente"], "heavy": true, "defence": "block", "combo": 0, "finish": "devour", "exec_hit": 2.33, "exec_time": 5.9},
	"guardiano": {"hit": [246.0, 200.0], "stats": [6, 8, 1, 3], "body": 158.0, "shift": 7.0, "height": 330.0, "speed": 0.6, "attacks": ["fendente"], "heavy": true, "defence": "block", "combo": 1, "finish": "devour", "exec_hit": 3.92, "exec_time": 5.9, "ranged": {"kind": "sguardo", "windup": 1.8, "active": 0.2, "recover": 0.7, "hold": 3.0}},
	# The guardian of the Observatory (level 4, WorldSim.start_guardian): 24 points. "rage": under
	# half its life it winds up faster and chains more blows (bot_brain.gd, game.gd).
	"testimone": {"hit": [288.0, 241.0], "stats": [5, 8, 5, 6], "body": 84.0, "shift": 19.0, "height": 370.0, "speed": 1.0, "attacks": ["fendente", "rovescio"], "heavy": true, "defence": "dodge", "combo": 2, "rage": {"slow": 0.75, "combo": 3, "ranged": {"kind": "fulmine", "windup": 0.6, "active": 1.2, "recover": 0.5}}, "finish": "devour", "exec_hit": 4.17, "exec_time": 5.9, "exec_b": [3.21, 5.9, 200.0, 0.9], "exec_c": [3.21, 5.9], "exec_1mano": [3.42, 3.08, 3.42], "rage_look": "spettrale", "ranged": {"kind": "passo", "windup": 1.0, "active": 0.05, "recover": 0.0}},
	# The Red Dragon of the map (WorldSim._step_dragon), fought like the guardian (DRAGON_*): so big
	# that only its head, neck, chest and front legs are on the stage. "fixed": it never moves, planted
	# at "at" [x, z] with the rest of it beyond the right edge of the screen; "body": a knight stops at
	# the tips of its far talons (the user's line); "zoom": the fighters are
	# drawn this small (the camera further back, game.gd). Its strong blow is its fire ("fire": from
	# this far to this far from it, any depth; through a guard; a dodge or the right distance saves you:
	# where the jet drawn (arena_fire.gd, at attacco_forte's "mouth", "fire_angle", "fire_size") comes
	# down to a knight's height, his half width added; nearer, it goes over his head). "gust": who stays under
	# it (nearer than [0]: under it, and the gap between its jaws and its fire) it blows back with its wings (clip "ali", its "spallata": windup, active, recover
	# [1..3] from the clip, the first beat at frame 10 of 36 at 12 fps).
	"drago": {"hit": [840.0, 1500.0], "stats": [5, 8, 5, 6], "body": 400.0, "height": 760.0, "speed": 0.0, "fixed": true, "at": [1652.0, 110.0], "zoom": 0.7, "fire": [860.0, 1480.0], "attacks": ["fendente"], "heavy": true, "defence": "dodge", "dodge_clip": true, "combo": 1, "rage": {"slow": 0.75, "combo": 2}, "finish": "burn", "exec_clip": "attacco_forte", "exec_hit": 0.9, "exec_time": 2.6, "exec_b": [0.92, 3.0], "finish_b": "eat", "exec_c": [0.85, 2.7], "finish_c": "crush", "exec_zones": [640.0, 860.0, 1000.0], "gust": [900.0, 0.83, 0.3, 1.82]},
}

## The guardian of the Observatory: not a lair's, it waits at the door (WorldSim.start_guardian).
const GUARDIAN := "testimone"
## The dragon that flies over the map (WorldSim._step_dragon): not a lair's either.
const DRAGON := "drago"
## What spills from a monster when it is struck (scripts/effects.gd blood): red if not here.
## [colour, drop size ×]: dust for the dead and the ghosts, green slime for the swamp's drowned and
## mud, green sap for the reed mantis, amber resin for the forest's wood, chips of stone for the Guardian.
const GORE := {
	"scheletro": [Color("8f8a80"), 0.8], "spettro": [Color("a9a7a2"), 0.8], "testimone": [Color("9b958a"), 0.8],
	"mantide": [Color("6b7a2a"), 0.9], "annegato": [Color("4f5f22"), 1.0], "melmoide": [Color("55612a"), 1.1],
	"spinoso": [Color("b8731c"), 0.9], "cornuto": [Color("a86416"), 1.0],
	"guardiano": [Color("6f6a62"), 1.7],
}

## Knight animation names -> the monster clip that stands in for them.
const CLIP_FOR := {
	"fendente": "attacco", "rovescio": "attacco", "affondo": "attacco",
	"pesante": "attacco_forte", "spallata": "attacco_forte",
	"parata": "difesa", "schivata": "difesa", "crollo": "morte",
	"radici": "distanza",
	"zolla": "distanza",
	"spettri": "distanza",
	"sguardo": "distanza",
	"passo": "guardia",   # the Witness fades out of its guard: no clip of its own
	"pozza": "morte",     # the slime melts down into its mud as it does when it dies
	"fulmine": "guardia",   # ...and throws its lightning from the hand its guard holds out
}

const ART_DIR := "res://assets/characters/monsters/"


static func for_lair(zone: String, level: int) -> String:
	return BY_ZONE[zone][clampi(level, 1, 3) - 1]


## Only lair levels 2 and 3 finish a knight on his knees: next to a first-level monster he just
## falls by himself.
static func finishes(id: String) -> bool:
	for zone: String in BY_ZONE:
		if BY_ZONE[zone][0] == id:
			return false
	return true


static func info(id: String) -> Dictionary:
	var t: Dictionary = TYPES.get(id, {})
	if not t.has("stats"):
		return t
	var out := t.duplicate()
	out["slow"] = slow_of(stat(id, VEL))
	return out


## A monster's points: [danno, punti ferita, velocità, stamina]. 8 at level 1, 12 at level 2,
## 18 at level 3; 2 in each is an unequipped knight (100 HP, power 1, 100 stamina).
const DMG := 0
const HP := 1
const VEL := 2
const STA := 3
const KNIGHT_STAMINA := 100.0   # FighterSim.MAX_STAMINA

static func stat(id: String, which: int) -> int:
	var st: Array = TYPES.get(id, {}).get("stats", [2, 2, 2, 2])
	return int(st[which])


## Damage multiplier: 0.875 / 1.25 / 1.625 / 2.0 / 2.375 / 2.75 for 1-6 points (a quarter more
## than a knight's blow at the same points: monsters hit hard).
static func power_of(p: int) -> float:
	return (0.4 + 0.3 * p) * 1.25


## Hit points: 65 / 100 / 135 / ... 310 for 1-8 points.
static func hp_of(p: int) -> float:
	return 30.0 + 35.0 * p


## Wind-up and recovery, times a knight's: 1.9 / 1.7 / 1.5 / 1.3 for 1-4 points.
static func slow_of(p: int) -> float:
	return 2.1 - 0.2 * p


## Stamina (for dodging and blocking): 75 / 100 / 125 / 150 / 175 for 1-5 points; it refills in
## the same time as a knight's.
static func stamina_of(p: int) -> float:
	return 50.0 + 25.0 * p


## Body half-width used in the arena: a knight's until the monster has its own art.
## [colour, drop size ×] of what a struck monster spills (GORE); a knight, or anything else, bleeds.
static func gore(id: String) -> Array:
	return GORE.get(id, [])


static func body(id: String) -> float:
	return float(info(id).get("body", 36.0)) if has_art(id) else 36.0


## How far a monster's blow lands, from its position to a knight's (a bigger target adds its
## own extra body). strong: the "attacco_forte" clip. Without "hit": a knight's blow + its body.
static func hit_reach(id: String, attack: String, fallback: float) -> float:
	var h: Array = info(id).get("hit", [])
	if h.size() < 2 or not has_art(id):
		return fallback
	# Never shorter than its own body against a knight's (36) and a little more: a monster
	# always reaches a knight standing against it.
	return maxf(float(h[1] if CLIP_FOR.get(attack, "attacco") == "attacco_forte" else h[0]), body(id) + 36.0 + 20.0)


static func has_art(id: String) -> bool:
	return not id.is_empty() and ResFile.exists(ART_DIR + id + "/guardia/anim.json")

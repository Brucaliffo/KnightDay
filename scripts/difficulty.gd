extends RefCounted
## How hard the bots fight: the monsters of the lairs and the rival knights. Chosen in the options
## (Settings "difficolta"); in a game with others the host's choice counts, since the fights run there.
## Human players are never touched: only what a bot decides, and a monster's health and blows.
##
##   power   a monster's damage, times its points' (monsters.gd power_of)
##   hp      a monster's health, times its points'
##   none    chance a bot does nothing against a blow coming at it (no block, no dodge)
##   learn   how many times in a row a knight may open with the same blow before a monster has read
##           him: from then on it meets that blow for sure, with a perfect parry (which staggers him)
##           if it blocks, a dodge if it dodges. It never parries by chance (bot_brain.gd _read).
##   skill   added to a monster's eye for openings (bot_brain.gd _skill): punishing a missed blow
##   pace    pause between a bot's attacks, times normal (lower = it presses harder)
##   combo   chance a bot runs its longest chain instead of a random one
##   ranged_cd  [min, max] seconds between a level 3 monster's blows from afar (monsters.gd "ranged")
##   gold    share of a player's gold a monster keeps when it beats him (bots lose WorldSim's)
##   horse   a beaten player keeps his horse (otherwise it stays where he fell)
##   lives   hardcore: how many times a knight may fall (WorldSim.lives_max, fixed when the game is
##           made); after the last he is out and a cross keeps his things. 0 or missing: no limit
##   boss_hp, boss_power   the lone monster of a level 3 lair: health and damage, times these on
##           top of the above (on easy a boss took 4 blows to fell a knight in full plate, and 12 to fall)
##   swarm   a lair's swarm, by lair level: [fewest, most, usual, most, slow_min, slow_max]: how many
##           come in all (within WorldSim.SWARM's draw), how many stand at once as a rule, how many at
##           most; past the usual one more comes in only if the knight is slow, after slow_min..max
##           seconds with no kill (game.gd _next_swarm). A clear floor fills at once.

const DEFAULT := "medio"
## With friends the rival bot knights are weak whatever the difficulty (the monsters keep it): they
## fight as on this level, in the arena and in the choices they make on the map.
const FRIENDS_BOT_KNIGHT := "facile"
const NAMES := {"facile": "Facile", "medio": "Medio", "difficile": "Difficile", "hardcore": "Hardcore"}   # options order
const LEVELS := {
	"facile": {"power": 0.7, "hp": 0.8, "none": 0.5, "learn": 5, "skill": -0.25, "pace": 1.5, "combo": 0.0, "ranged_cd": [9.0, 12.0], "gold": 0.1, "horse": true, "boss_hp": 0.5, "boss_power": 0.6, "swarm": {1: [3, 5, 2, 3, 10.0, 12.0], 2: [2, 3, 1, 2, 14.0, 16.0], 3: [1, 1, 1, 1, 0.0, 0.0]}},
	"medio": {"power": 1.0, "hp": 1.0, "none": 0.25, "learn": 3, "skill": 0.0, "pace": 1.0, "combo": 0.0, "ranged_cd": [5.0, 8.0], "gold": 0.25, "horse": false, "boss_hp": 1.0, "boss_power": 1.0, "swarm": {1: [4, 7, 2, 3, 5.0, 7.0], 2: [2, 5, 1, 2, 10.0, 12.0], 3: [1, 2, 1, 1, 0.0, 0.0]}},
	"difficile": {"power": 1.4, "hp": 1.4, "none": 0.05, "learn": 2, "skill": 0.45, "pace": 0.6, "combo": 0.6, "ranged_cd": [4.0, 6.0], "gold": 0.25, "horse": false, "boss_hp": 1.0, "boss_power": 1.0, "swarm": {1: [6, 10, 3, 4, 8.0, 10.0], 2: [3, 7, 1, 2, 8.0, 10.0], 3: [1, 3, 1, 1, 0.0, 0.0]}},
	# All of "difficile", and lives.
	"hardcore": {"power": 1.4, "hp": 1.4, "none": 0.05, "learn": 2, "skill": 0.45, "pace": 0.6, "combo": 0.6, "ranged_cd": [4.0, 6.0], "gold": 0.25, "horse": false, "boss_hp": 1.0, "boss_power": 1.0, "lives": 5, "swarm": {1: [6, 10, 3, 4, 8.0, 10.0], 2: [3, 7, 1, 2, 8.0, 10.0], 3: [1, 3, 1, 1, 0.0, 0.0]}},
}


## "difficile" and what is built on it (hardcore): rivals that hunt.
static func is_hard(level: String) -> bool:
	return level in ["difficile", "hardcore"]


static func of(level: String) -> Dictionary:
	return LEVELS.get(level, LEVELS[DEFAULT])

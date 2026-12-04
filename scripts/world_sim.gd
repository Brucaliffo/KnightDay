extends RefCounted
## Authoritative rules of the shared map. Runs only on the server; pure logic, so it is tested
## headless (tests/test_world.gd).
##
## Everyone moves at the same time. Towns and castles are safe. Two knights near each other
## outside a safe place may fight: whichever of them presses "interact" starts the duel (both see
## the prompt); pressing it at a lair starts a fight with its monster. Fights run in the arena (game.gd); while a knight fights, loots or waits to respawn
## nobody can touch him, and after it he is protected for a few seconds.
##
## Loot is limited by points: a winner may take up to LOOT_BUDGET points of the loser's (or
## the monster's) things. One Seal is hidden in one lair of each zone; nobody is told where,
## and nobody sees what the others carry. Whoever brings all four to the Observatory wins.

const MAP_SIZE := Vector2(9000, 6000)
const OBSERVATORY := Vector2(4500, 3000)
const OBSERVATORY_RADIUS := 220.0
const Monsters = preload("res://scripts/monsters.gd")
const Pack = preload("res://scripts/pack.gd")
const OsteLore = preload("res://scripts/oste_lore.gd")
const LORE_PERIOD := 300.0        # every tavern tells a new piece of the lore this often

const ZONES := ["palude", "rovine", "foresta", "monti"]   # NW, NE, SW, SE
const ZONE_NAMES := {"palude": "Palude", "rovine": "Rovine", "foresta": "Foresta", "monti": "Monti"}
const CASTLES := [Vector2(700, 650), Vector2(8300, 650), Vector2(700, 5350), Vector2(8300, 5350)]
## The four houses, one per castle (same order as ZONES and CASTLES): name, crest, motto.
const HOUSES := ["Malaspina", "De' Ferrai", "Valdieri", "Roccabruna"]
const HOUSE_CRESTS := ["serpente d'argento", "torre spezzata", "cervo d'oro", "corvo nero"]
const HOUSE_MOTTOS := ["Ciò che affonda, attende", "La pietra ricorda", "Il sangue non dimentica", "Sopra ogni tempesta"]
## Blood bond: in his house's own region a knight goes faster on the map and, in a fight that
## starts there, has more life and hits harder (no bonus to defence or fighting speed).
const BOND_SPEED := 1.1
const BOND_HP := 1.1
const BOND_POWER := 1.1
## Weather (docs/design/clima.md): now and then one land turns foul. Its own house does not mind;
## every other knight standing there (or fighting there) pays: "speed" on the map, and in a fight
## "regen" (stamina coming back), "slow" (wind-up of his blows), "power" (damage), "stamina" (max).
const WEATHERS := {
	"palude": {"name": "Pioggia", "speed": 0.8, "regen": 0.7},
	"rovine": {"name": "Tempesta di sabbia", "speed": 0.85, "slow": 1.2},
	"foresta": {"name": "Nebbia", "speed": 0.85, "power": 0.8},
	"monti": {"name": "Neve", "speed": 0.7, "stamina": 0.75},
}
const WEATHER_FIRST := Vector2(180.0, 360.0)   # the first one comes this long after the start (s, random between)
const WEATHER_GAP := Vector2(240.0, 480.0)     # then this long after the last one ended
const WEATHER_TIME := Vector2(150.0, 210.0)    # how long it lasts
const WEATHER_WARN := 20.0                     # the omen comes this long before it breaks
## The Red Dragon (Il Drago Vermiglio): now and then it is heard (DRAGON_WARN s before), comes in over
## one edge of the map at a random point and flies straight across it, faster than a horse, to the
## other side, where it is gone. The first free, unprotected knight it passes over (within
## DRAGON_REACH; castles and outposts shelter) is snatched into a fight (kind "drago", fought like
## the Observatory's guardian: DRAGON_* times its points). Beaten, it takes half his gold and one
## thing of his pack into its hoard; beaten by him, it leaves its hoard to loot with a bigger budget
## (LOOT_BUDGET + DRAGON_BUDGET) and tells him where one of his missing Seals lies, then stays away
## longer (DRAGON_GAP_BEATEN). Its own dice, so every other draw stays as it was.
const DRAGON_FIRST := Vector2(300.0, 480.0)    # the first one comes this long after the start (s, random between)
const DRAGON_GAP := Vector2(420.0, 660.0)      # then this long after the last one was gone (7-11 min)
const DRAGON_GAP_BEATEN := 1200.0              # after it was beaten
const DRAGON_WARN := 10.0                      # it is heard this long before it comes over the edge
const DRAGON_SPEED := 360.0                    # map units per second (a horse makes 324)
const DRAGON_REACH := 150.0                    # how close under it a knight is taken
const DRAGON_OUT := 400.0                      # it comes from, and goes to, this far beyond the edge
const DRAGON_HP := 3.2                         # like the guardian (Monsters.DRAGON's points times these)
const DRAGON_POWER := 1.4
const DRAGON_STAMINA := 1.8
const DRAGON_ID := -998                        # its id in the arena
const DRAGON_TAKE := 0.5                       # share of a beaten knight's gold it carries off
const DRAGON_BUDGET := 100                     # loot points more than usual from its hoard
const CASTLE_RADIUS := 260.0
const TOWN_RADIUS := 240.0
const LAIRS_PER_ZONE := 16      # more lairs: the map felt empty with 10
const LAIR_RADIUS := 110.0        # how close you must be to enter
const LAIR_RESTOCK := 300.0       # a raided lair stays shut this long, then has a new treasure
const LAIR_SOLID := Vector2(140, 40)        # a lair's trunk, half width and half depth
const LAIR_SOLID_OFFSET := Vector2(0, -45)  # its centre, behind the entrance (pos stays free)
const ATTACK_RADIUS := 220.0      # two knights this close may duel: either one pressing "interact" starts it

const SPEED := 180.0              # map units per second
const STONE_SLOW := 0.93          # each Seal you carry slows you a little (pursuers can catch you)
const ROOM_TOWN := 10             # a tavern room in a village...
const ROOM_CASTLE := 30           # ...and in someone else's castle (your own is free)
## A lair's swarm (game.gd _next_swarm), by level: [fewest, most, most standing at once]. The most
## there can be: the difficulty (difficulty.gd "swarm") sends fewer, and sets how many stand at once.
const SWARM := {1: [6, 10, 3], 2: [3, 7, 2], 3: [1, 3, 1]}
## ...each with this share of its life, by level: level 1's go down quickly (there are many),
## level 2's a little sooner, level 3's (LAIR3_HP over it) only just.
const SWARM_HP := {1: 0.5, 2: 0.8, 3: 0.9}
const LAIR3_HP := 2.5              # the lone monster of a level 3 lair: life, damage, stamina times these
const LAIR3_POWER := 1.25
const LAIR3_STAMINA := 1.5
## The guardian at the Observatory's door (Monsters.GUARDIAN), fought like a level 4 lair by
## whoever brings the four Seals: life, damage, stamina times these. Beaten, the knight wakes as
## after any defeat and keeps his Seals; one knight at a time (the door is shut meanwhile).
const GUARDIAN_HP := 3.2
const GUARDIAN_POWER := 1.4
const GUARDIAN_STAMINA := 1.8
const GUARDIAN_ID := -999         # its id in the arena (lair monsters are -1000 and below)
## The Castellano's white knight, in the alley behind the courtyard of each knight's own castle (start_training).
const TRAINER_ID := -997
const TRAINER_NAME := "Il Cavaliere Bianco"
const TRAINER_COLOR := 5           # sprite_knight_view.gd WHITE_KNIGHT
const TRAINER_HP := 100000.0       # the lesson: he cannot fall (lezione.gd heals both anyway)
## What he wears in a weapon trial: the kit every knight starts with.
const TRAINER_KIT := {"armour": "", "weapon": "spada", "shield": "scudo", "ring": "", "ring2": ""}
const TRAINING := ["lezione", "prova"]
const CURE_HP := 40.0             # a healing potion drunk on the map: this much more life, next fight
const PROTECT_TIME := 5.0         # untouchable after a fight / respawn
const RESPAWN_TIME := 4.0
const LOOT_TIMEOUT := 45.0

const LOOT_BUDGET := 100
const CHEST_BONUS := 50
const VALUE := {"stone": 100, "gold": 1, "potion": 25, "chest": 50, "armour": 50, "weapon": 40, "shield": 40,
	"ring": 30, "epic": 150}   # an epic piece: only with a chest, and nothing else
const MONSTER_GOLD_TAKE := 0.25   # share of your gold a monster keeps when it beats you

## Merchants (docs/design/avamposti-e-mercanti.md). Every castle has all four, at base price
## and with goods that never run out; each of the 8 outposts has two of them, drawn at the
## start with their own stock and prices (base -20%..+20%).
const MERCHANTS := ["armaiolo", "maniscalco", "pozionista", "taverna"]
const MERCHANT_NAMES := {"armaiolo": "Armaiolo", "maniscalco": "Maniscalco", "pozionista": "Pozionista", "taverna": "Taverna"}
const GOODS := {
	"cuoio": {"merchant": "armaiolo", "price": 60, "name": "Armatura di cuoio", "hp": 15},
	"maglia": {"merchant": "armaiolo", "price": 130, "name": "Cotta di maglia", "hp": 30},
	"piastre": {"merchant": "armaiolo", "price": 220, "name": "Armatura a piastre", "hp": 45},
	"spada": {"merchant": "armaiolo", "price": 50, "name": "Spada"},
	"ascia": {"merchant": "armaiolo", "price": 110, "name": "Ascia"},
	"mazza": {"merchant": "armaiolo", "price": 90, "name": "Mazza"},
	"spadone": {"merchant": "armaiolo", "price": 170, "name": "Spadone"},
	"scudo": {"merchant": "armaiolo", "price": 40, "name": "Scudo di legno"},
	"scudo_ferro": {"merchant": "armaiolo", "price": 120, "name": "Scudo di ferro"},
	# The 30 epic pieces (nobody sells them; EPICS): one set of six per land, and six rings.
	"spada_palude": {"merchant": "", "price": 160, "name": "Lingua d'Argento"},
	"spadone_palude": {"merchant": "", "price": 400, "name": "Ultimo Respiro"},
	"ascia_palude": {"merchant": "", "price": 280, "name": "Morso Sommerso"},
	"mazza_palude": {"merchant": "", "price": 240, "name": "Rintocco Muto"},
	"scudo_palude": {"merchant": "", "price": 300, "name": "Serpente Dormiente"},
	"piastre_palude": {"merchant": "", "price": 500, "name": "Pelle della Biscia", "hp": 55, "fire": 0.75},
	"spada_rovine": {"merchant": "", "price": 160, "name": "Sorriso del Vespro"},
	"spadone_rovine": {"merchant": "", "price": 400, "name": "Legge della Pietra"},
	"ascia_rovine": {"merchant": "", "price": 280, "name": "Vedova Rossa"},
	"mazza_rovine": {"merchant": "", "price": 240, "name": "Ultima Colonna"},
	"scudo_rovine": {"merchant": "", "price": 300, "name": "Torre Infranta"},
	"piastre_rovine": {"merchant": "", "price": 500, "name": "Eredità di Cenere", "hp": 60, "fire": 0.5},
	"spada_foresta": {"merchant": "", "price": 160, "name": "Primo Autunno"},
	"spadone_foresta": {"merchant": "", "price": 400, "name": "Danza del Cervo"},
	"ascia_foresta": {"merchant": "", "price": 280, "name": "Ramo Reciso"},
	"mazza_foresta": {"merchant": "", "price": 240, "name": "Battito del Bosco"},
	"scudo_foresta": {"merchant": "", "price": 300, "name": "Cervo Imperituro"},
	"piastre_foresta": {"merchant": "", "price": 500, "name": "Veste del Vespro", "hp": 55, "regen": 1.15},
	"spada_monti": {"merchant": "", "price": 160, "name": "Dente d'Inverno"},
	"spadone_monti": {"merchant": "", "price": 400, "name": "Peso del Cielo"},
	"ascia_monti": {"merchant": "", "price": 280, "name": "Cresta Spezzata"},
	"mazza_monti": {"merchant": "", "price": 240, "name": "Tuono Sepolto"},
	"scudo_monti": {"merchant": "", "price": 300, "name": "Ira del Corvo"},
	"piastre_monti": {"merchant": "", "price": 500, "name": "Manto dell'Orso", "hp": 75},
	"anello_cuore": {"merchant": "", "price": 240, "name": "Cuore Ostinato"},
	"anello_fiato": {"merchant": "", "price": 240, "name": "Soffio Perpetuo"},
	"anello_furia": {"merchant": "", "price": 240, "name": "Giuramento di Sangue"},
	"anello_drago": {"merchant": "", "price": 240, "name": "Cenere Intatta"},
	"anello_quercia": {"merchant": "", "price": 240, "name": "Radice Antica"},
	"anello_lupo": {"merchant": "", "price": 240, "name": "Fame del Lupo"},
	"anello_vita": {"merchant": "", "price": 120, "name": "Anello di vita"},
	"anello_vigore": {"merchant": "", "price": 120, "name": "Anello di vigore"},
	"anello_forza": {"merchant": "", "price": 140, "name": "Anello di forza"},
	"anello_brace": {"merchant": "", "price": 120, "name": "Anello di brace"},
	"cavallo": {"merchant": "maniscalco", "price": 120, "name": "Cavallo"},
	"ferri": {"merchant": "maniscalco", "price": 30, "name": "Ferri da ghiaccio"},
	"cura": {"merchant": "pozionista", "price": 25, "name": "Pozione di cura"},
	"forza": {"merchant": "pozionista", "price": 45, "name": "Pozione di forza"},
	"vigore": {"merchant": "pozionista", "price": 40, "name": "Pozione di vigore"},
	"voce": {"merchant": "taverna", "price": 5, "name": "Una voce su un Sigillo"},
}
## A rumour at a tavern costs a few coins, never more.
const RUMOUR_MIN := 3
const RUMOUR_MAX := 7
const ARMOURS := ["cuoio", "maglia", "piastre"]
## A level 3 lair's treasure holds a ring this often (else rings come only from the dragon's hoard).
const LAIR3_RING := 0.2
## Epic gear: 30 pieces, each one only once in the whole world. "<plain piece>_<land>" (the same
## clips and pack shape as the plain piece, its own icon) and six rings. EPIC_START of them are put in
## lairs when the map is made (one per land); a raided lair that opens again may hold a free one
## (EPIC_RESTOCK by level), while fewer than EPIC_MAX are about; the dragon, beaten, leaves 1 or 2.
const EPIC_BASES := ["spada", "spadone", "ascia", "mazza", "scudo", "piastre"]
const EPIC_RINGS := ["anello_cuore", "anello_fiato", "anello_furia", "anello_drago", "anello_quercia", "anello_lupo"]
const EPICS := [
	"spada_palude", "spadone_palude", "ascia_palude", "mazza_palude", "scudo_palude", "piastre_palude",
	"spada_rovine", "spadone_rovine", "ascia_rovine", "mazza_rovine", "scudo_rovine", "piastre_rovine",
	"spada_foresta", "spadone_foresta", "ascia_foresta", "mazza_foresta", "scudo_foresta", "piastre_foresta",
	"spada_monti", "spadone_monti", "ascia_monti", "mazza_monti", "scudo_monti", "piastre_monti",
	"anello_cuore", "anello_fiato", "anello_furia", "anello_drago", "anello_quercia", "anello_lupo",
]
const EPIC_START := 4
const EPIC_RESTOCK := {1: 0.0, 2: 0.04, 3: 0.10}
const EPIC_MAX := 12
## Old saves: the dragon's pieces of before became the Ruins' (their armour halves the fire too).
const EPIC_RENAMED := {"piastre_drago": "piastre_rovine", "spada_drago": "spada_rovine", "ascia_drago": "ascia_rovine",
	"mazza_drago": "mazza_rovine", "spadone_drago": "spadone_rovine", "scudo_drago": "scudo_rovine"}
## Rings: two worn at a time (inv["ring"], inv["ring2"]); their effects add up. vita: life +hp; vigore: stamina back faster (regen ×);
## forza: damage ×; brace: the dragon's fire × (halved).
const RINGS := {
	"anello_vita": {"hp": 20.0}, "anello_vigore": {"regen": 1.3}, "anello_forza": {"power": 1.1},
	"anello_brace": {"fire": 0.5},
	# Epic rings (EPICS).
	"anello_cuore": {"hp": 40.0}, "anello_fiato": {"regen": 1.6}, "anello_furia": {"power": 1.2},
	"anello_drago": {"fire": 0.25}, "anello_quercia": {"hp": 20.0, "regen": 1.3},
	"anello_lupo": {"power": 1.1, "regen": 1.3},
}
## The two fingers a ring goes on.
const RING_SLOTS := ["ring", "ring2"]
## Every slot a piece of gear is worn in.
const WORN_SLOTS := ["armour", "weapon", "shield", "ring", "ring2"]
## Weapons in the arena: power = damage ×, cost = stamina per blow ×, slow = wind-up and
## recovery ×, reach = extra reach (floor units), guard_break = stamina taken from a blocker ×.
## The greatsword takes both hands: no shield with it.
const WEAPONS := {
	"spada": {"power": 1.0, "cost": 1.0, "slow": 1.0, "reach": 0.0, "guard_break": 1.0},
	"ascia": {"power": 1.25, "cost": 1.2, "slow": 1.06, "reach": 0.0, "guard_break": 1.1},
	"mazza": {"power": 1.1, "cost": 1.1, "slow": 1.05, "reach": 0.0, "guard_break": 1.7},
	"spadone": {"power": 1.35, "cost": 1.25, "slow": 1.2, "reach": 25.0, "guard_break": 1.3, "two_hands": true},
	# Epic, by land. Palude: damage +10%, stamina per blow -25%. Rovine: damage +15%, guard breaking
	# +50%. Foresta: damage +15%, blows 12% quicker. Monti: damage +35%, stamina per blow +10%.
	"spada_palude": {"power": 1.1, "cost": 0.75, "slow": 1.0, "reach": 0.0, "guard_break": 1.0},
	"spadone_palude": {"power": 1.485, "cost": 0.938, "slow": 1.2, "reach": 25.0, "guard_break": 1.3, "two_hands": true},
	"ascia_palude": {"power": 1.375, "cost": 0.9, "slow": 1.06, "reach": 0.0, "guard_break": 1.1},
	"mazza_palude": {"power": 1.21, "cost": 0.825, "slow": 1.05, "reach": 0.0, "guard_break": 1.7},
	"spada_rovine": {"power": 1.15, "cost": 1.0, "slow": 1.0, "reach": 0.0, "guard_break": 1.5},
	"spadone_rovine": {"power": 1.552, "cost": 1.25, "slow": 1.2, "reach": 25.0, "guard_break": 1.95, "two_hands": true},
	"ascia_rovine": {"power": 1.438, "cost": 1.2, "slow": 1.06, "reach": 0.0, "guard_break": 1.65},
	"mazza_rovine": {"power": 1.265, "cost": 1.1, "slow": 1.05, "reach": 0.0, "guard_break": 2.55},
	"spada_foresta": {"power": 1.15, "cost": 1.0, "slow": 0.88, "reach": 0.0, "guard_break": 1.0},
	"spadone_foresta": {"power": 1.552, "cost": 1.25, "slow": 1.056, "reach": 25.0, "guard_break": 1.3, "two_hands": true},
	"ascia_foresta": {"power": 1.438, "cost": 1.2, "slow": 0.933, "reach": 0.0, "guard_break": 1.1},
	"mazza_foresta": {"power": 1.265, "cost": 1.1, "slow": 0.924, "reach": 0.0, "guard_break": 1.7},
	"spada_monti": {"power": 1.35, "cost": 1.1, "slow": 1.0, "reach": 0.0, "guard_break": 1.0},
	"spadone_monti": {"power": 1.823, "cost": 1.375, "slow": 1.2, "reach": 25.0, "guard_break": 1.3, "two_hands": true},
	"ascia_monti": {"power": 1.688, "cost": 1.32, "slow": 1.06, "reach": 0.0, "guard_break": 1.1},
	"mazza_monti": {"power": 1.485, "cost": 1.21, "slow": 1.05, "reach": 0.0, "guard_break": 1.7},
}
## Shields: guard = stamina lost when a blow lands on the guard ×, parry = extra time for a
## perfect parry, bash = damage of the shield bash ×, bash_stun = seconds more it leaves the foe
## reeling. Without a shield the guard costs more.
const SHIELDS := {
	"scudo": {"guard": 1.0, "parry": 0.0},
	"scudo_ferro": {"guard": 0.6, "parry": 0.04},
	# Epic: Palude little stamina lost on the guard, Rovine a longer perfect parry, Foresta between,
	# Monti very little stamina lost and a narrow parry, and its bash hits harder and stuns longer.
	"scudo_palude": {"guard": 0.4, "parry": 0.04},
	"scudo_rovine": {"guard": 0.55, "parry": 0.1},
	"scudo_foresta": {"guard": 0.5, "parry": 0.07},
	"scudo_monti": {"guard": 0.35, "parry": 0.02, "bash": 2.0, "bash_stun": 0.5},
}
const NO_SHIELD := {"guard": 1.5, "parry": 0.0}
const BARE_HANDS := {"power": 0.5, "cost": 0.8, "slow": 0.9, "reach": -20.0, "guard_break": 0.5}
## Where each potion is kept in the inventory ("potions" is the healing one, as before).
const POTION_KEY := {"cura": "potions", "forza": "forza", "vigore": "vigore"}
const HEAL_AMOUNT := 40.0
const STRENGTH_POWER := 1.25      # damage of the next fight after a strength potion
const VIGOUR_REGEN := 2.0         # stamina regeneration of the next fight after a vigour potion
const HORSE_SPEED := 1.8
const HORSE_RADIUS := 90.0        # how close you must be to an abandoned horse to take it
const GRAVE_RADIUS := 90.0        # how close you must be to a fallen knight's cross to loot it
const DICE_BETS := [10, 25, 50]
const CASTLE_SHOP := 100          # shop id of castle i is CASTLE_SHOP + i; outposts are 0..7
const OUTPOST_NAMES := {
	"palude": ["Borgo Nebbia", "Guado Torbo"],
	"rovine": ["Pietrarsa", "Colonne Mozze"],
	"foresta": ["Valfronda", "Radura del Vischio"],
	"monti": ["Roccalta", "Passo del Corvo"],
}

const MONSTERS := {
	"palude": ["Mantide dei giunchi", "Annegato", "Melmoide"],
	"rovine": ["Scheletro", "Spettro", "Cavaliere caduto"],
	"foresta": ["Spinoso", "Lupo mannaro", "Cornuto del bosco"],
	"monti": ["Orco", "Troll", "Guardiano di pietra"],
}

enum PState { FREE, FIGHT, LOOT, DEAD, WON, OUT }   # OUT: no lives left (hardcore), out of the game
## Names for the knights the computer plays.
const BOT_NAMES := ["Ser Aldobrando", "Ser Guidoriccio", "Dama Ermengarda", "Ser Lapo", "Ser Bonifazio",
	"Dama Matilde", "Ser Ugolino", "Ser Tancredi", "Dama Gualdrada", "Ser Rinaldo", "Ser Arnolfo",
	"Dama Costanza", "Ser Berengario", "Ser Manfredi", "Dama Adelasia", "Ser Ottone", "Ser Corrado",
	"Dama Beatrice", "Ser Galeazzo", "Ser Folco", "Dama Ildegarda", "Ser Ruggero", "Ser Baldovino",
	"Dama Sibilla"]

var rng := RandomNumberGenerator.new()
var time: float = 0.0
var players: Dictionary = {}     # peer id -> player dict
var lairs: Array = []            # lair dicts, index = lair id
var towns: Array = []            # outposts: [{id, name, pos, zone, merchants, stock, price}]
var horses: Array = []           # abandoned horses: [{id, pos, ferri, human}]
var _next_horse: int = 1
## Hardcore (difficulty.gd "lives"): every knight has this many lives, 0 = no limit. Fixed when
## the game is made. A knight who loses his last falls for good (PState.OUT): where he fell a cross
## stands with everything he had, for anyone to loot.
var lives_max: int = 0
var graves: Array = []           # [{id, pos, name, home, inv}] (inv: the fallen knight's, emptied by looting)
var _next_grave: int = 1
var winner: int = 0
var guardian_busy := false        # a knight is fighting the guardian: the door is shut
var debug_seal := false           # --sigillo (trailer shots): a debug fight's lair or rival holds a Seal
var lore_salt: int = 0           # which lines the taverns tell, period after period (lore_line)
var _next_fight: int = 1
var _fights: Dictionary = {}     # fight id -> {"kind": "lair"/"duel", "lair": id, "players": [ids]}
## The itch.io demo (scripts/demo.gd): only DEMO_ZONE is open, players start from its castle,
## and a knight waits in its corner once the zone's Seal is found. Set by world.gd, never saved.
var demo := false
var difficulty := ""              # a game with friends: its difficulty, fixed when it is made ("" : the host's options)
var demo_won := false             # the demo's waiting knight has been beaten (saved)
## The weather: {} while the sky is clear, else {"zone", "start", "end"} (it is foretold until
## "start", on until "end"). Its own dice, so every other draw stays as it was.
var weather: Dictionary = {}
var weather_next: float = 0.0     # when the next one is foretold
var weather_last: String = ""     # never the same land twice running
var weather_rng := RandomNumberGenerator.new()
## The dragon: {} while it is away, else {"from", "to", "start", "end", "on"} (heard until "start",
## flying from "from" to "to" until "end").
var dragon: Dictionary = {}
var dragon_next: float = 0.0      # when it is next heard
var dragon_busy := false          # it is fighting someone
var dragon_hoard: Dictionary = {} # its treasure, a pile like a lair's loot
var dragon_rng := RandomNumberGenerator.new()
var epic_rng := RandomNumberGenerator.new()   # where epic pieces turn up: its own dice, every other draw stays as it was


func _init(p_seed: int = 0, generate := true) -> void:
	if p_seed == 0:
		rng.randomize()
	else:
		rng.seed = p_seed
	if generate:
		_generate()
	lore_salt = hash(rng.seed)   # from the seed, so the map and every other draw stay as they were
	weather_rng.seed = hash(rng.seed + 7)
	weather_next = weather_rng.randf_range(WEATHER_FIRST.x, WEATHER_FIRST.y)
	dragon_rng.seed = hash(rng.seed + 13)
	dragon_next = dragon_rng.randf_range(DRAGON_FIRST.x, DRAGON_FIRST.y)
	epic_rng.seed = hash(rng.seed + 17)
	dragon_hoard = _dragon_hoard({})
	if generate:
		_place_epics()


# --- Saved games ------------------------------------------------------------------

const SAVE_VERSION := 1
## The demo (scripts/demo.gd holds the rest: when it is on, the name and place of its knight).
const DEMO_ZONE := "rovine"
const DEMO_HOME := 1

## Everything needed to carry on later, as plain data. A fight in progress is not saved: its
## knights come back on the map in front of the lair (or where they met), the lair free again.
## Knights are saved by castle, with their "owner" (who plays them; "" for a bot of its own).
func save_data() -> Dictionary:
	var ps: Array = []
	for p: Dictionary in players.values():
		var q: Dictionary = p.duplicate(true)
		q.erase("id")
		if int(q["state"]) == PState.FIGHT:
			q["state"] = PState.FREE
			q["fight"] = 0
			q["protect_until"] = time + PROTECT_TIME
		q["move"] = Vector2.ZERO
		ps.append(q)
	var ls: Array = lairs.duplicate(true)
	for l: Dictionary in ls:
		l["busy"] = false
	return {"version": SAVE_VERSION, "time": time, "rng": rng.state, "lairs": ls,
		"towns": towns.duplicate(true), "horses": horses.duplicate(true), "next_horse": _next_horse,
		"lives_max": lives_max, "graves": graves.duplicate(true), "next_grave": _next_grave,
		"next_fight": _next_fight, "lore_salt": lore_salt, "difficulty": difficulty, "demo_won": demo_won, "winner_home": int(players[winner]["home"]) if players.has(winner) else -1,
		"weather": weather.duplicate(), "weather_next": weather_next, "weather_last": weather_last,
		"weather_rng": weather_rng.state, "dragon": dragon.duplicate(), "dragon_next": dragon_next,
		"dragon_hoard": dragon_hoard.duplicate(true), "dragon_rng": dragon_rng.state, "epic_rng": epic_rng.state, "players": ps}


## A saved world. Every knight comes back as a bot (id from its castle) until its owner joins.
static func from_save(d: Dictionary) -> RefCounted:
	var w = (load("res://scripts/world_sim.gd") as GDScript).new(1, false)
	w.time = float(d["time"])
	w.rng.state = int(d["rng"])
	w.lairs = d["lairs"]
	# The monster's name from zone and level, not the one saved: a renamed monster (the Strega delle
	# torbe became the Mantide dei giunchi) shows its new name, translated, in an old game too.
	for l: Dictionary in w.lairs:
		if MONSTERS.has(l.get("zone", "")) and int(l.get("level", 0)) in [1, 2, 3]:
			l["monster"] = MONSTERS[l["zone"]][int(l["level"]) - 1]
	w.towns = d["towns"]
	w.horses = d["horses"]
	w._next_horse = int(d["next_horse"])
	w.lives_max = int(d.get("lives_max", 0))   # older saves: no limit
	w.graves = d.get("graves", [])
	w._next_grave = int(d.get("next_grave", 1))
	w._next_fight = int(d["next_fight"])
	w.lore_salt = int(d.get("lore_salt", 0))
	w.difficulty = str(d.get("difficulty", ""))
	w.demo_won = bool(d.get("demo_won", false))
	if d.has("weather_next"):   # older saves: the clear sky and the dice of a new game
		w.weather = d["weather"]
		w.weather_next = float(d["weather_next"])
		w.weather_last = str(d.get("weather_last", ""))
		w.weather_rng.state = int(d["weather_rng"])
	else:
		w.weather_next = w.time + w.weather_rng.randf_range(WEATHER_FIRST.x, WEATHER_FIRST.y)
	if d.has("dragon_next"):   # older saves: no dragon yet, it comes as in a new game
		w.dragon = d["dragon"]
		w.dragon_next = float(d["dragon_next"])
		w.dragon_hoard = d["dragon_hoard"]
		w.dragon_rng.state = int(d["dragon_rng"])
	else:
		w.dragon_next = w.time + w.dragon_rng.randf_range(DRAGON_FIRST.x, DRAGON_FIRST.y)
	if d.has("epic_rng"):
		w.epic_rng.state = int(d["epic_rng"])
	_rename_epics(w.dragon_hoard)
	for l: Dictionary in w.lairs:
		_rename_epics(l["loot"])
	for q: Dictionary in d["players"]:
		_rename_epics(q["inv"])
	if w.dragon.is_empty() and w.dragon_next < w.time:   # it was fighting when the game was saved
		w.dragon_next = w.time + DRAGON_WARN
	for q: Dictionary in d["players"]:
		var id := bot_id(int(q["home"]))
		q["id"] = id
		q["bot"] = true
		q["_last_interact"] = q["interact_seq"]
		w.players[id] = q
		if int(q["home"]) == int(d.get("winner_home", -1)):
			w.winner = id
	return w


## The knight someone plays (by their profile / Steam id), or {}.
func knight_of(owner: String) -> Dictionary:
	if owner.is_empty():
		return {}
	for p: Dictionary in players.values():
		if same_owner(str(p.get("owner", "")), owner):
			return p
	return {}


## Two player ids are the same player when any of their parts match: an id is "a|b|..."
## (scripts/profile.gd: the Steam account, then the code of the computer).
static func same_owner(a: String, b: String) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	if a == b:
		return true
	var mine := a.split("|", false)
	for part in b.split("|", false):
		if part in mine:
			return true
	return false


# --- Map generation ----------------------------------------------------------

## "Sigillo della Palude", "Sigillo dei Monti"...
static func seal_name(zone: String) -> String:
	return {"palude": "Sigillo della Palude", "rovine": "Sigillo delle Rovine", "foresta": "Sigillo della Foresta",
		"monti": "Sigillo dei Monti"}.get(zone, zone)   # an Italian key: shown through tr() (scripts/lingua.gd)


## "Castello Roccabruna"...
static func castle_name(home: int) -> String:
	return "Castello " + HOUSES[home] if home >= 0 and home < HOUSES.size() else "Castello"


## The knight stands in his own house's region (ZONES[home]): the blood bond holds.
static func on_home_land(p: Dictionary) -> bool:
	var home := int(p.get("home", -1))
	return home >= 0 and home < ZONES.size() and zone_at(p["pos"]) == ZONES[home]


static func zone_at(p: Vector2) -> String:
	var east := p.x >= MAP_SIZE.x * 0.5
	var south := p.y >= MAP_SIZE.y * 0.5
	if south:
		return "monti" if east else "foresta"
	return "rovine" if east else "palude"


static func zone_rect(zone: String) -> Rect2:
	var half := MAP_SIZE * 0.5
	match zone:
		"palude": return Rect2(Vector2.ZERO, half)
		"rovine": return Rect2(Vector2(half.x, 0), half)
		"foresta": return Rect2(Vector2(0, half.y), half)
	return Rect2(half, half)


func _generate() -> void:
	for zone: String in ZONES:
		var r := zone_rect(zone)
		# Two outposts per zone: one roughly between the zone's castle and the Observatory,
		# the other somewhere else in the zone, far from both.
		var castle: Vector2 = CASTLES[ZONES.find(zone)]
		var first := castle.lerp(OBSERVATORY, 0.45) + Vector2(rng.randf_range(-200, 200), rng.randf_range(-200, 200))
		var second := Vector2.ZERO
		var best := -1.0
		for i in 60:
			var q := Vector2(rng.randf_range(r.position.x + 450, r.end.x - 450), rng.randf_range(r.position.y + 450, r.end.y - 450))
			var d := minf(minf(q.distance_to(castle), q.distance_to(first)), q.distance_to(OBSERVATORY) + 400.0)
			if d > best:
				best = d
				second = q
		for pos: Vector2 in [first, second]:
			towns.append(_make_outpost(towns.size(), OUTPOST_NAMES[zone][towns.size() % 2], zone, pos))
		var placed := 0
		var tries := 0
		while placed < LAIRS_PER_ZONE and tries < 2000:
			tries += 1
			var p := Vector2(rng.randf_range(r.position.x + 250, r.end.x - 250), rng.randf_range(r.position.y + 250, r.end.y - 250))
			if p.distance_to(castle) < 1100.0 or p.distance_to(OBSERVATORY) < 700.0:
				continue
			if not _far_from_all(p, 520.0):
				continue
			# Harder monsters live further from the castles, towards the Observatory.
			var depth := clampf((p.distance_to(castle) - 1100.0) / 3000.0, 0.0, 1.0)
			var level := clampi(1 + int(round(depth * 2.0 + rng.randf_range(-0.6, 0.6))), 1, 3)
			lairs.append(_make_lair(lairs.size(), zone, p, level))
			placed += 1
	# One Seal per zone, in a random lair of that zone (preferring the tougher ones).
	for zone: String in ZONES:
		var pool: Array = lairs.filter(func(l: Dictionary) -> bool: return l["zone"] == zone and int(l["level"]) >= 2)
		if pool.is_empty():
			pool = lairs.filter(func(l: Dictionary) -> bool: return l["zone"] == zone)
		var l: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		l["loot"]["stones"].append(zone)


func _far_from_all(p: Vector2, d: float) -> bool:
	for t: Dictionary in towns:
		if p.distance_to(t["pos"]) < d + TOWN_RADIUS:
			return false
	for l: Dictionary in lairs:
		if p.distance_to(l["pos"]) < d:
			return false
	return true


## An outpost: two merchants out of four, limited goods, prices within ±20% of the base.
func _make_outpost(id: int, p_name: String, zone: String, pos: Vector2) -> Dictionary:
	var pool: Array = MERCHANTS.duplicate()
	var merchants: Array = []
	for i in 2:
		merchants.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	merchants.sort_custom(func(a: String, b: String) -> bool: return MERCHANTS.find(a) < MERCHANTS.find(b))
	var stock := {}
	var price := {}
	for item: String in GOODS:
		if not merchants.has(GOODS[item]["merchant"]):
			continue
		price[item] = int(round(int(GOODS[item]["price"]) * rng.randf_range(0.8, 1.2)))
		if item == "voce":
			price[item] = rng.randi_range(RUMOUR_MIN, RUMOUR_MAX)
		match item:
			"cuoio", "maglia", "piastre": stock[item] = rng.randi_range(0, 2)
			"spada", "ascia", "mazza", "spadone", "scudo", "scudo_ferro": stock[item] = rng.randi_range(0, 1)
			"cavallo": stock[item] = rng.randi_range(1, 2)
			"ferri": stock[item] = rng.randi_range(1, 3)
			"voce": stock[item] = -1      # limited per knight instead (one each per tavern)
			_: stock[item] = rng.randi_range(1, 4)
	if merchants.has("armaiolo") and ARMOURS.all(func(a: String) -> bool: return int(stock[a]) == 0):
		stock[ARMOURS[rng.randi_range(0, 2)]] = 1   # an armourer always has something
	return {"id": id, "name": p_name, "pos": pos, "zone": zone, "merchants": merchants, "stock": stock, "price": price}


func _make_lair(id: int, zone: String, p: Vector2, level: int) -> Dictionary:
	var kinds: Array = MONSTERS[zone]
	# "bg": a roll drawn once at the start like monster and loot. The fights no longer use it to
	# pick their painting (world.gd _fight_location takes each land's paintings in turn); it is
	# kept for world.gd arena_location and the saves that already carry it.
	return {"id": id, "zone": zone, "pos": p, "level": level, "monster": kinds[level - 1],
		"loot": _lair_loot(level), "raided": false, "busy": false, "bg": rng.randi_range(0, 999)}


## A random treasure for a lair of this level (never a Seal: those are placed once, at the start).
func _lair_loot(level: int) -> Dictionary:
	var loot := {"gold": level * rng.randi_range(25, 60), "potions": rng.randi_range(0, level),
		"forza": 1 if rng.randf() < 0.1 * level else 0, "vigore": 1 if rng.randf() < 0.1 * level else 0,
		"chest": 1 if rng.randf() < 0.08 * level else 0, "stones": [], "gear": []}
	if rng.randf() < 0.15 * level:   # now and then a piece of gear left by someone less lucky
		var pool := ["cuoio", "maglia", "ascia", "mazza", "scudo", "scudo_ferro", "spadone", "piastre"]
		loot["gear"].append(pool[rng.randi_range(0, mini(pool.size() - 1, 2 + level * 2))])
	if level >= 3 and rng.randf() < LAIR3_RING:   # the deepest lairs, now and then: a ring
		var rings := RINGS.keys().filter(func(g: String) -> bool: return not is_epic(g))
		loot["gear"].append(rings[rng.randi_range(0, rings.size() - 1)])
	return loot


# --- Epic gear ------------------------------------------------------------------------

## At the start: EPIC_START different epic pieces, one in a lair of each land (a tougher one if it can).
func _place_epics() -> void:
	for i in mini(EPIC_START, ZONES.size()):
		var zone: String = ZONES[i]
		var pool: Array = lairs.filter(func(l: Dictionary) -> bool: return l["zone"] == zone and int(l["level"]) >= 2)
		if pool.is_empty():
			pool = lairs.filter(func(l: Dictionary) -> bool: return l["zone"] == zone)
		var e := _draw_epic()
		if pool.is_empty() or e == "":
			continue
		(pool[epic_rng.randi_range(0, pool.size() - 1)]["loot"]["gear"] as Array).append(e)


## The beaten dragon leaves 1 or 2 free epic pieces in its hoard.
func _dragon_epics() -> void:
	if not dragon_hoard.has("gear"):
		dragon_hoard["gear"] = []
	for i in epic_rng.randi_range(1, 2):
		var e := _draw_epic()
		if e != "":
			(dragon_hoard["gear"] as Array).append(e)


## A random epic piece nobody has and no treasure holds ("" when all 30 are about).
func _draw_epic() -> String:
	var free := free_epics()
	return free[epic_rng.randi_range(0, free.size() - 1)] if not free.is_empty() else ""


## The epic pieces that are nowhere: not in a lair, not in the dragon's hoard, not on a knight.
func free_epics() -> Array:
	var taken := {}
	var piles: Array = [dragon_hoard]
	for l: Dictionary in lairs:
		piles.append(l["loot"])
	for q: Dictionary in players.values():
		piles.append(q["inv"])
	for pile: Dictionary in piles:
		for g in pile.get("gear", []):
			taken[str(g)] = true
		for e in pile.get("pack", []):
			taken[str(e["item"])] = true
		for s: String in WORN_SLOTS:
			taken[str(pile.get(s, ""))] = true
	return EPICS.filter(func(e: String) -> bool: return not taken.has(e))


static func _rename_epics(pile: Dictionary) -> void:
	var gear: Array = pile.get("gear", [])
	for i in gear.size():
		gear[i] = EPIC_RENAMED.get(gear[i], gear[i])
	for e in pile.get("pack", []):
		e["item"] = EPIC_RENAMED.get(e["item"], e["item"])
	for s: String in WORN_SLOTS:
		if pile.has(s):
			pile[s] = EPIC_RENAMED.get(pile[s], pile[s])


## A raided lair, once its time is up: a new random treasure, plus the Seal still there if the
## winner left it behind, and it can be fought again.
func _restock(l: Dictionary) -> void:
	var stones: Array = l["loot"]["stones"]
	l["loot"] = _lair_loot(int(l["level"]))
	l["loot"]["stones"] = stones
	if epic_rng.randf() < float(EPIC_RESTOCK.get(int(l["level"]), 0.0)) and EPICS.size() - free_epics().size() < EPIC_MAX:
		var e := _draw_epic()
		if e != "":
			(l["loot"]["gear"] as Array).append(e)
	l["raided"] = false
	l.erase("raided_at")
	l.erase("gone")


## Seconds before a raided lair opens again (0 when it is open).
func shut_for(l: Dictionary) -> float:
	if not bool(l["raided"]):
		return 0.0
	return maxf(0.0, float(l.get("raided_at", -LAIR_RESTOCK)) + LAIR_RESTOCK - time)


# --- Players --------------------------------------------------------------------

## The first castle nobody lives in (-1 when all four are taken).
func free_home() -> int:
	var used := {}
	for p: Dictionary in players.values():
		used[int(p["home"])] = true
	for home in CASTLES.size():
		if not used.has(home):
			return home
	return -1


## A bot knight's id: negative, one per castle (monsters in an arena use -1000 and below).
static func bot_id(home: int) -> int:
	return -1 - home


static func is_bot_id(id: int) -> bool:
	return id < 0 and id > -1000


## Is this house's castle still free?
func home_free(home: int) -> bool:
	return home >= 0 and home < CASTLES.size() \
		and players.values().all(func(q: Dictionary) -> bool: return int(q["home"]) != home)


## `want`: the house the player chose on the house-selection screen (-1: none). He gets it if it is
## still free, else a castle drawn by lot among the free ones (bots take the first free one).
func add_player(id: int, p_name: String, bot := false, want := -1) -> Dictionary:
	var home := maxi(free_home(), 0)
	if not bot or want >= 0:
		var free: Array = range(CASTLES.size()).filter(home_free)
		if home_free(want):
			home = want
		elif not bot and not free.is_empty():
			home = free[rng.randi_range(0, free.size() - 1)]
	if demo and not bot and home_free(DEMO_HOME):
		home = DEMO_HOME
	if bot:
		id = bot_id(home)
	var p := {"id": id, "name": p_name, "home": home, "bot": bot, "owner": "", "color": home, "pos": CASTLES[home],
		"state": PState.FREE, "protect_until": 0.0, "respawn_at": 0.0, "fight": 0,
		"move": Vector2.ZERO, "interact_seq": 0, "_last_interact": 0,
		"inv": {"gold": 50, "potions": 1, "forza": 0, "vigore": 0, "chest": 0, "stones": [],
			"armour": "", "weapon": "spada", "shield": "scudo", "ring": "", "ring2": "", "horse": false, "ferri": false,
			"pack": [{"item": "cura", "x": 0, "y": 0}]},
		# Strength / vigour drunk on the map, for the next fight only.
		"buffs": {"forza": false, "vigore": false, "cura": false},
		# What taverns told him: zone -> {"level": 1..3, "half", "lair_level", "lair"}.
		"rumours": {}, "rumour_shops": [],
		"at_shop": -1,
		"room": -1,   # the shop whose tavern room he took: he wakes up there (-1: at his castle)
		"loot_from": {}, "loot_until": 0.0,
		"lives": lives_max}   # hardcore: lives left (lives_max 0: no limit, never counted)
	players[id] = p
	return p


## For filming the trailer (main.gd --riprese): the knight in full gear, on horseback, with gold
## and potions, and `stones` Seals already in his pack (taken out of their lairs, so there are
## still four in the world). `weapon`: spada (default), ascia, mazza or spadone (no shield with it).
## Nothing else in the game changes.
func shooting_kit(pid: int, stones: int = 0, weapon: String = "spada") -> void:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty():
		return
	var inv: Dictionary = p["inv"]
	inv["gold"] = 1500
	inv["armour"] = "piastre"
	inv["weapon"] = weapon if WEAPONS.has(weapon) else "spada"
	inv["shield"] = "" if _two_hands(inv) else "scudo_ferro"
	inv["horse"] = true
	inv["ferri"] = true
	for item: String in ["cura", "cura", "forza", "vigore"]:
		Pack.add(inv, item)
	for zone: String in ZONES.slice(0, clampi(stones, 0, ZONES.size())):
		for l: Dictionary in lairs:
			(l["loot"]["stones"] as Array).erase(zone)
		if not (inv["stones"] as Array).has(zone):
			(inv["stones"] as Array).append(zone)
	# a diary already written: every rumour level once (half of the zone, lair level, the marked lair)
	var level := 0
	for zone: String in ZONES:
		for l: Dictionary in lairs:
			if not (l["loot"]["stones"] as Array).has(zone):
				continue
			level = level % 3 + 1
			var half := "ovest" if (l["pos"] as Vector2).x < zone_rect(zone).get_center().x else "est"
			p["rumours"][zone] = {"level": level, "half": half, "lair_level": int(l["level"]), "lair": int(l["id"])}
		if (inv["stones"] as Array).has(zone):   # "is in your pack"
			p["rumours"][zone] = {"level": 3, "half": "", "lair_level": 0, "lair": -1}


func remove_player(id: int) -> void:
	players.erase(id)


## A bot name nobody uses yet.
func bot_name() -> String:
	var used := {}
	for p: Dictionary in players.values():
		used[str(p["name"])] = true
	var free: Array = BOT_NAMES.filter(func(n: String) -> bool: return not used.has(n))
	return free[rng.randi_range(0, free.size() - 1)] if not free.is_empty() else "Cavaliere errante"


## Gives a knight a new id (a player taking a bot's seat, or a bot taking over a player who
## left), everywhere the old one is written down. Returns the knight, or {} if there is none.
func rekey(old_id: int, new_id: int) -> Dictionary:
	var p: Dictionary = players.get(old_id, {})
	if p.is_empty() or players.has(new_id):
		return {}
	players.erase(old_id)
	p["id"] = new_id
	p["bot"] = is_bot_id(new_id)
	players[new_id] = p
	for f: Dictionary in _fights.values():
		var ps: Array = f["players"]
		var i := ps.find(old_id)
		if i >= 0:
			ps[i] = new_id
	for o: Dictionary in players.values():
		if int((o["loot_from"] as Dictionary).get("player", 0)) == old_id:
			o["loot_from"]["player"] = new_id
	if winner == old_id:
		winner = new_id
	return p


func set_input(id: int, move: Vector2, interact_seq: int) -> void:
	var p: Dictionary = players.get(id, {})
	if p.is_empty():
		return
	p["move"] = move.limit_length(1.0)
	p["interact_seq"] = interact_seq


## The shop a knight stands in: an outpost (0..7), a castle (CASTLE_SHOP + i) or -1.
func shop_at(pos: Vector2) -> int:
	for i in CASTLES.size():
		if pos.distance_to(CASTLES[i]) <= CASTLE_RADIUS:
			return CASTLE_SHOP + i
	for t: Dictionary in towns:
		if pos.distance_to(t["pos"]) <= TOWN_RADIUS:
			return int(t["id"])
	return -1


## What a shop offers: name, merchants and [{item, price, stock}] (stock -1: never runs out).
func shop_info(sid: int) -> Dictionary:
	if sid >= CASTLE_SHOP:
		var goods: Array = []
		for item: String in GOODS:
			if not str(GOODS[item]["merchant"]).is_empty():   # the dragon's hoard is not for sale
				goods.append({"item": item, "price": int(GOODS[item]["price"]), "stock": -1})
		return {"id": sid, "name": castle_name(sid - CASTLE_SHOP), "merchants": MERCHANTS.duplicate(), "goods": goods, "dice": true,
			"lore": lore_line(sid)}
	if sid < 0 or sid >= towns.size():
		return {}
	var t: Dictionary = towns[sid]
	var goods: Array = []
	for item: String in GOODS:
		if (t["price"] as Dictionary).has(item):
			var pr := int(t["price"][item])
			if item == "voce" and pr > RUMOUR_MAX:   # a world saved when a rumour cost ~40
				pr = RUMOUR_MIN + pr % (RUMOUR_MAX - RUMOUR_MIN + 1)
			goods.append({"item": item, "price": pr, "stock": int(t["stock"][item])})
	# The tavern is always open (for a room); where the innkeeper was drawn as one of the two
	# merchants he also plays dice and tells rumours.
	var merchants: Array = (t["merchants"] as Array).duplicate()
	var dice := merchants.has("taverna")
	if not dice:
		merchants.append("taverna")
	return {"id": sid, "name": t["name"], "merchants": merchants, "goods": goods, "dice": dice, "lore": lore_line(sid)}


## What this tavern's innkeeper tells now: a piece of the lore (OsteLore.LINES), drawn anew for
## every tavern every LORE_PERIOD seconds, the same for everyone who comes in.
func lore_line(sid: int) -> String:
	var n: int = OsteLore.LINES.size()
	return OsteLore.LINES[posmod(hash([lore_salt, sid, int(time / LORE_PERIOD)]), n)] if n > 0 else ""


## Buys one thing at the shop the knight stands in. Returns {"ok", "msg"}.
func buy(pid: int, item: String) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not GOODS.has(item):
		return {"ok": false, "msg": ""}
	var sid := shop_at(p["pos"])
	var offer: Dictionary = {}
	for g: Dictionary in shop_info(sid).get("goods", []):
		if g["item"] == item:
			offer = g
	if offer.is_empty():
		return {"ok": false, "msg": ["Qui nessuno vende %s.", "~" + str(GOODS[item]["name"])]}
	if int(offer["stock"]) == 0:
		return {"ok": false, "msg": ["%s: finito.", str(GOODS[item]["name"])]}
	var inv: Dictionary = p["inv"]
	var price := int(offer["price"])
	if int(inv["gold"]) < price:
		return {"ok": false, "msg": ["Non hai abbastanza monete (servono %d).", price]}
	var msg: Variant = ""   # a text, or [text, args...] (Lingua.say)
	match item:
		"cuoio", "maglia", "piastre", "spada", "ascia", "mazza", "spadone", "scudo", "scudo_ferro":
			var slot := gear_slot(item)
			if str(inv.get(slot, "")) == item:
				return {"ok": false, "msg": "Ce l'hai già addosso."}
			if str(inv.get(slot, "")) == "" and not (slot == "shield" and _two_hands(inv)):
				inv[slot] = item
				if two_handed(item) and str(inv.get("shield", "")) != "":   # both hands: the shield goes in the pack
					if not Pack.add(inv, inv["shield"]):
						inv[slot] = ""
						return {"ok": false, "msg": "Lo spadone vuole due mani e lo scudo non entra nello zaino."}
					inv["shield"] = ""
				msg = ["Indossi: %s.", "~" + str(GOODS[item]["name"])]
			elif Pack.add(inv, item):
				msg = ["%s: nello zaino. Aprilo (I) per indossarlo.", str(GOODS[item]["name"])]
			else:
				return {"ok": false, "msg": ["Lo zaino è pieno: non c'è posto per %s.", "~" + str(GOODS[item]["name"])]}
		"cavallo":
			if bool(inv.get("horse", false)):
				return {"ok": false, "msg": "Hai già un cavallo."}
			inv["horse"] = true
			msg = "Hai un cavallo: sulla mappa vai più veloce."
		"ferri":
			if not bool(inv.get("horse", false)):
				return {"ok": false, "msg": "I ferri da ghiaccio servono a un cavallo: prima compra il cavallo."}
			if bool(inv.get("ferri", false)):
				return {"ok": false, "msg": "Il tuo cavallo ha già i ferri da ghiaccio."}
			inv["ferri"] = true
			msg = "Ferri da ghiaccio: i Sigilli non ti rallentano più."
		"cura", "forza", "vigore":
			if not Pack.add(inv, item):
				return {"ok": false, "msg": "Lo zaino è pieno: niente posto per la pozione."}
			msg = ["Compri una %s.", "~" + str(GOODS[item]["name"])]
		"voce":
			if (p["rumour_shops"] as Array).has(sid):
				return {"ok": false, "msg": "L'oste ti ha già detto quello che sa."}
			var r: Variant = _rumour(p)
			if r is String:
				return {"ok": false, "msg": "L'oste non sa niente che tu non sappia già."}
			(p["rumour_shops"] as Array).append(sid)
			msg = r
	inv["gold"] = int(inv["gold"]) - price
	if int(offer["stock"]) > 0:
		towns[sid]["stock"][item] = int(offer["stock"]) - 1
	return {"ok": true, "msg": msg}


## A tip about a Seal the knight does not carry, sharper every time for the same Seal:
## first which half of the zone, then the lair's level, then the lair itself (on his minimap).
func _rumour(p: Dictionary) -> Variant:   # "" or [text, args] (Lingua.say)
	var zones: Array = ZONES.filter(func(z: String) -> bool:
		return (not demo or z == DEMO_ZONE) and not (p["inv"]["stones"] as Array).has(z) and int(p["rumours"].get(z, {}).get("level", 0)) < 3)
	if zones.is_empty():
		return ""
	var zone: String = zones[rng.randi_range(0, zones.size() - 1)]
	var seal := seal_name(zone)
	var lair: Dictionary = {}
	for l: Dictionary in lairs:
		if (l["loot"]["stones"] as Array).has(zone):
			lair = l
	if lair.is_empty():
		return ["Si dice che il %s sia già nelle mani di un cavaliere.", seal]
	var r: Dictionary = p["rumours"].get(zone, {})
	var r_level := int(r.get("level", 0)) + 1
	var rect := zone_rect(zone)
	var half := "ovest" if (lair["pos"] as Vector2).x < rect.get_center().x else "est"
	r = {"level": r_level, "half": half, "lair_level": int(lair["level"]), "lair": int(lair["id"])}
	p["rumours"][zone] = r
	match r_level:
		1: return ["Si dice che il %s sia nella metà %s della zona %s.", seal, half, ZONE_NAMES[zone]]
		2: return ["Si dice che il %s sia in una tana di livello %d, nella metà %s della zona.", seal, int(r["lair_level"]), half]
	return ["L'oste abbassa la voce: il %s è in quella tana. L'hai segnata sulla mappa.", seal]


## The diary (the pack's "Diario"): per Seal heard of, [zone, text] with the sharpest rumour
## bought so far (Lingua.say); a Seal already carried says so.
static func diary(rumours: Dictionary, stones: Array) -> Array:
	var out: Array = []
	for zone: String in ZONES:
		var r: Dictionary = rumours.get(zone, {})
		if r.is_empty():
			continue
		var seal := seal_name(zone)
		var text: Array
		if stones.has(zone):
			text = ["Il %s è nel tuo zaino.", seal]
		else:
			match int(r.get("level", 0)):
				1: text = ["Si dice che il %s sia nella metà %s della zona %s.", seal, str(r["half"]), ZONE_NAMES[zone]]
				2: text = ["Si dice che il %s sia in una tana di livello %d, nella metà %s della zona.", seal, int(r["lair_level"]), str(r["half"])]
				_: text = ["Il %s è nella tana segnata sulla mappa.", seal]
		out.append([zone, text])
	return out


## The Keeper's Judgement (Il Giudizio del Custode), dice against the innkeeper: three dice
## each, faces DICE_FACES. Both throw (dice_throw), each keeps any dice and throws the rest once
## (dice_keep): the innkeeper chooses at the same time, seeing only his own dice, by the same
## rules. The stake is laid down at the throw: a win pays it back twice, a tie gives it back.
## As many hands as you like.
const DICE_FACES := ["Eternità", "Vita", "Memoria", "Dominio", "Custode", "Morte"]
const KEEPER := 4
const DEATH := 5
const SEAL_RANK := [1, 2, 3, 4]   # tie-break among Seals: Dominio > Memoria > Vita > Eternità


func dice_throw(pid: int, bet: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not DICE_BETS.has(bet):
		return {"ok": false, "msg": ""}
	if p.has("dice_hand"):
		return {"ok": false, "msg": "Finisci prima la mano che hai davanti."}
	var sid := shop_at(p["pos"])
	if not bool(shop_info(sid).get("dice", false)):
		return {"ok": false, "msg": "Qui l'oste non gioca a dadi."}
	if int(p["inv"]["gold"]) < bet:
		return {"ok": false, "msg": ["Non hai %d monete da puntare.", bet]}
	var mine := _throw([], [false, false, false])
	var his := _throw([], [false, false, false])
	p["inv"]["gold"] = int(p["inv"]["gold"]) - bet
	p["dice_hand"] = {"bet": bet, "mine": mine, "his": his}
	return {"ok": true, "bet": bet, "mine": mine, "his": his,
		"msg": "Tieni i dadi che vuoi e rilancia gli altri, una volta sola."}


## Keep the dice marked true, throw the others once; the innkeeper does the same. Settles the hand.
func dice_keep(pid: int, keep: Array) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or not p.has("dice_hand"):
		return {"ok": false, "msg": ""}
	var h: Dictionary = p["dice_hand"]
	p.erase("dice_hand")
	var k: Array = [true, true, true]
	for i in mini(keep.size(), 3):
		k[i] = bool(keep[i])
	var his_keep := keeper_choice(h["his"])
	var mine := _throw(h["mine"], k)
	var his := _throw(h["his"], his_keep)
	var a := dice_score(mine)
	var b := dice_score(his)
	var bet := int(h["bet"])
	var outcome := 1 if a > b else (-1 if a < b else 0)
	p["inv"]["gold"] = int(p["inv"]["gold"]) + bet * (outcome + 1)
	var what: Variant = ["Vinci %d monete.", bet] if outcome > 0 else (["Perdi %d monete.", bet] if outcome < 0 else "Pari: riprendi la posta.")
	return {"ok": true, "bet": bet, "first": h["mine"], "mine": mine, "keep": k, "his_first": h["his"], "his": his,
		"his_keep": his_keep, "outcome": outcome, "my_hand": hand_name(a), "his_hand": hand_name(b),
		"msg": ["Tu: %s. L'oste: %s. %s", hand_name(a), hand_name(b), what]}


func _throw(dice: Array, keep: Array) -> Array:
	var out: Array = []
	for i in 3:
		out.append(int(dice[i]) if keep[i] and i < dice.size() else rng.randi_range(0, 5))
	return out


## A hand's strength as one number (higher wins, equal ties): curse 0, common 1000s, pair 2000s,
## three of a kind 3000s, three Keepers 4000. A Keeper stands for any Seal, never for Death.
static func dice_score(dice: Array) -> int:
	var deaths := dice.count(DEATH)
	var keepers := dice.count(KEEPER)
	if deaths >= 2:
		return 0
	if keepers == 3:
		return 4000
	var seals: Array = dice.filter(func(f: int) -> bool: return f < KEEPER)
	var ranks: Array = seals.map(func(f: int) -> int: return SEAL_RANK[f])
	ranks.sort()
	ranks.reverse()
	if deaths == 0 and not seals.is_empty() and seals.all(func(f: int) -> bool: return f == seals[0]):
		return 3000 + ranks[0] * 100
	for r: int in ranks:
		if ranks.count(r) == 2:   # two equal Seals; the third die is another Seal or Death
			var rest: Array = ranks.filter(func(x: int) -> bool: return x != r)
			return 2000 + r * 100 + (rest[0] if not rest.is_empty() else 0) * 10
	if keepers >= 1 and not ranks.is_empty():   # a Keeper pairs the strongest Seal
		return 2000 + ranks[0] * 100 + (ranks[1] if ranks.size() > 1 else 0) * 10
	if keepers == 2:   # two Keepers and Death: a pair of Dominio
		return 2000 + 4 * 100
	while ranks.size() < 3:
		ranks.append(0)   # a single Death is the lowest die
	return 1000 + ranks[0] * 100 + ranks[1] * 10 + ranks[2]


## A text or [text, args] (Lingua.say): the hand is named on each player's screen, in their language.
static func hand_name(score: int) -> Variant:
	var seal_of := func(r: int) -> String: return DICE_FACES[SEAL_RANK.find(r)]
	if score >= 4000:
		return "Giudizio Supremo"
	if score >= 3000:
		return ["Tris di %s", seal_of.call((score - 3000) / 100)]
	if score >= 2000:
		return ["Coppia di %s", seal_of.call((score - 2000) / 100)]
	if score >= 1000:
		return "Mano comune"
	return "Maledizione"


static var _beats: Dictionary = {}   # score -> share of all 216 throws it beats (ties count half)


## The innkeeper keeps the dice that give him, on average, the hand that beats most throws.
static func keeper_choice(dice: Array) -> Array:
	if _beats.is_empty():
		var all: Array = []
		for i in 216:
			all.append(dice_score([i / 36, (i / 6) % 6, i % 6]))
		for sc: int in all:
			if not _beats.has(sc):
				_beats[sc] = (all.filter(func(x: int) -> bool: return x < sc).size()
					+ all.filter(func(x: int) -> bool: return x == sc).size() * 0.5) / 216.0
	var best: Array = [true, true, true]
	var best_v := -1.0
	for m in 8:
		var keep: Array = [(m & 1) != 0, (m & 2) != 0, (m & 4) != 0]
		var free: Array = [0, 1, 2].filter(func(i: int) -> bool: return not keep[i])
		var n := int(pow(6, free.size()))
		var total := 0.0
		for c in n:
			var d := dice.duplicate()
			var x := c
			for i: int in free:
				d[i] = x % 6
				x /= 6
			total += float(_beats[dice_score(d)])
		var v := total / n
		if v > best_v + 0.0001:   # ties: the first found, which keeps more dice
			best_v = v
			best = keep
	return best


## What a room costs at this shop: ROOM_TOWN in a village, ROOM_CASTLE in someone else's castle,
## nothing in your own (taking it there means waking up at home again).
func room_price(p: Dictionary, sid: int) -> int:
	if sid >= CASTLE_SHOP:
		return 0 if sid - CASTLE_SHOP == int(p["home"]) else ROOM_CASTLE
	return ROOM_TOWN


## Takes a room at the tavern of the shop the knight stands in: from now on, after a lost fight,
## he wakes up here instead of at his castle.
func take_room(pid: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE:
		return {"ok": false, "msg": ""}
	var sid := shop_at(p["pos"])
	if sid < 0:
		return {"ok": false, "msg": "Qui non c'è una taverna."}
	var home_room := sid == CASTLE_SHOP + int(p["home"])
	if int(p.get("room", -1)) == sid or (home_room and int(p.get("room", -1)) < 0):
		return {"ok": false, "msg": "La tua stanza è già qui."}
	var price := room_price(p, sid)
	if int(p["inv"]["gold"]) < price:
		return {"ok": false, "msg": ["Una stanza costa %d monete.", price]}
	p["inv"]["gold"] = int(p["inv"]["gold"]) - price
	p["room"] = -1 if home_room else sid
	if home_room:
		return {"ok": true, "msg": "Torni a dormire al tuo castello."}
	return {"ok": true, "msg": ["La stanza è tua: se cadi in una tana, ti risvegli qui (%s).", shop_info(sid)["name"]]}


## Where a fallen knight wakes up: his room, if he took one, or his castle.
func wake_pos(p: Dictionary) -> Vector2:
	var sid := int(p.get("room", -1))
	if sid >= CASTLE_SHOP and sid - CASTLE_SHOP < CASTLES.size():
		return CASTLES[sid - CASTLE_SHOP]
	if sid >= 0 and sid < towns.size():
		return towns[sid]["pos"]
	return CASTLES[int(p["home"])]


## Drinks a strength or vigour potion on the map: it lasts for the next fight.
func drink(pid: int, item: String) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not POTION_KEY.has(item):
		return {"ok": false, "msg": ""}
	if bool(p["buffs"].get(item, false)):
		return {"ok": false, "msg": ["L'effetto della pozione di %s dura già.", item]}
	if int(p["inv"].get(POTION_KEY[item], 0)) <= 0:
		return {"ok": false, "msg": ["Non hai pozioni di %s.", item]}
	Pack.remove(p["inv"], item)
	p["buffs"][item] = true
	if item == "cura":
		return {"ok": true, "msg": ["Bevi la pozione di cura: +%d vita nel prossimo combattimento.", int(CURE_HP)]}
	return {"ok": true, "msg": ["Bevi la pozione di %s: vale per il prossimo combattimento.", item]}


## Max HP in the arena: a knight's plus his armour.
static func knight_hp(inv: Dictionary) -> float:
	var a: String = inv.get("armour", "")
	return 100.0 + (float(GOODS[a]["hp"]) if GOODS.has(a) else 0.0) \
		+ ring_sum(inv, "hp")


## The abandoned horse a knight could take from where he stands (index in horses, or -1).
func horse_near(p: Dictionary) -> int:
	for i in horses.size():
		if can_take_horse(p, horses[i]) and (p["pos"] as Vector2).distance_to(horses[i]["pos"]) <= HORSE_RADIUS:
			return i
	return -1


## A horse a player left behind waits for a knight, not for a bot: the bots go to the same lairs
## where it fell, and one would take it from under his nose as he came back for it.
static func can_take_horse(p: Dictionary, h: Dictionary) -> bool:
	return not (bool(p.get("bot", false)) and bool(h.get("human", false)))


func is_safe(pos: Vector2) -> bool:
	for c: Vector2 in CASTLES:
		if pos.distance_to(c) <= CASTLE_RADIUS:
			return true
	for t: Dictionary in towns:
		if pos.distance_to(t["pos"]) <= TOWN_RADIUS:
			return true
	return false


func is_protected(p: Dictionary) -> bool:
	return int(p["state"]) != PState.FREE or time < float(p["protect_until"]) or is_safe(p["pos"])


static func budget(inv: Dictionary) -> int:
	return LOOT_BUDGET + (CHEST_BONUS if int(inv["chest"]) > 0 else 0)


## The budget of what he is looting now: more from the dragon's hoard.
func loot_budget(p: Dictionary) -> int:
	return budget(p["inv"]) + (DRAGON_BUDGET if (p.get("loot_from", {}) as Dictionary).has("drago") else 0)


static func cost(take: Dictionary) -> int:
	var c := int(take.get("gold", 0)) * VALUE["gold"] \
		+ int(take.get("chest", 0)) * VALUE["chest"] + (take.get("stones", []) as Array).size() * VALUE["stone"]
	for e: Dictionary in take.get("items", []):
		c += item_value(e["item"])
	return c


## Loot points of one thing that goes in the pack.
static func item_value(item: String) -> int:
	if Pack.POTIONS.has(item):
		return VALUE["potion"]
	if is_epic(item):
		return VALUE["epic"]
	return VALUE[gear_slot(item)]


## Where a piece of gear is worn: "armour", "weapon", "shield" or "ring" ("" for anything else).
static func gear_slot(item: String) -> String:
	if RINGS.has(item):
		return "ring"
	item = base_item(item)
	if ARMOURS.has(item):
		return "armour"
	if WEAPONS.has(item):
		return "weapon"
	if SHIELDS.has(item):
		return "shield"
	return ""


static func _two_hands(inv: Dictionary) -> bool:
	return two_handed(str(inv.get("weapon", "")))


## What kind of gear a worn slot takes ("ring2" takes a ring, like "ring").
static func slot_kind(slot: String) -> String:
	return "ring" if slot == "ring2" else slot


## The two rings' effect `key` added up (life).
static func ring_sum(inv: Dictionary, key: String) -> float:
	var t := 0.0
	for s: String in RING_SLOTS:
		t += float(RINGS.get(str(inv.get(s, "")), {}).get(key, 0.0))
	return t


## The two rings' effect `key` multiplied (damage, stamina, fire).
static func ring_mult(inv: Dictionary, key: String) -> float:
	var t := 1.0
	for s: String in RING_SLOTS:
		t *= float(RINGS.get(str(inv.get(s, "")), {}).get(key, 1.0))
	return t


## A weapon held in both hands (the greatsword, plain or epic): no shield with it.
static func two_handed(item: String) -> bool:
	return bool(WEAPONS.get(item, {}).get("two_hands", false))


## The plain piece an epic one fights as ("spada_palude" -> "spada"; an epic ring stays itself).
static func base_item(item: String) -> String:
	if EPICS.has(item) and not RINGS.has(item):
		return item.get_slice("_", 0)
	return item


static func is_epic(item: String) -> bool:
	return EPICS.has(item)


## What the dragon's fire does to a knight with this gear: its damage times this (the epic armour
## and each ring of embers halve it).
static func fire_resist(inv: Dictionary) -> float:
	return float(GOODS.get(str(inv.get("armour", "")), {}).get("fire", 1.0)) \
		* ring_mult(inv, "fire")


## A knight's arena stats: what he wears (gear_stats), the potions he drank (buffs), the blood bond
## (bond: he stands on his house's land) and the weather that hits him (WEATHERS[zone], or {}).
## Also what the backpack's board shows (loot_screen.gd).
static func knight_stats(inv: Dictionary, buffs: Dictionary, bond: bool, w: Dictionary) -> Dictionary:
	var e := {"max_hp": knight_hp(inv) + (CURE_HP if bool(buffs.get("cura", false)) else 0.0),
		"power": STRENGTH_POWER if bool(buffs.get("forza", false)) else 1.0,
		"regen": VIGOUR_REGEN if bool(buffs.get("vigore", false)) else 1.0}
	e.merge(gear_stats(inv))
	e["power"] = float(e["power"]) * float(e["weapon_power"]) * ring_mult(inv, "power")
	e["regen"] = float(e["regen"]) * ring_mult(inv, "regen") \
		* float(GOODS.get(str(inv.get("armour", "")), {}).get("regen", 1.0))
	e["fire"] = fire_resist(inv)
	if bond:
		e["max_hp"] = float(e["max_hp"]) * BOND_HP
		e["power"] = float(e["power"]) * BOND_POWER
		e["bond"] = true
	if not w.is_empty():
		e["power"] = float(e["power"]) * float(w.get("power", 1.0))
		e["regen"] = float(e["regen"]) * float(w.get("regen", 1.0))
		e["slow"] = float(e["slow"]) * float(w.get("slow", 1.0))
		e["max_stamina"] = Monsters.KNIGHT_STAMINA * float(w.get("stamina", 1.0))
	return e


## Arena stats from what a knight wears.
static func gear_stats(inv: Dictionary) -> Dictionary:
	var w: Dictionary = WEAPONS.get(str(inv.get("weapon", "spada")), BARE_HANDS)
	var sh: Dictionary = SHIELDS.get(str(inv.get("shield", "")), NO_SHIELD)
	return {"weapon_power": float(w["power"]), "cost_mult": float(w["cost"]), "slow": float(w["slow"]),
		"reach_bonus": float(w["reach"]), "guard_break": float(w["guard_break"]),
		"guard_mult": float(sh["guard"]), "parry_bonus": float(sh["parry"]),
		"bash": float(sh.get("bash", 1.0)), "bash_stun": float(sh.get("bash_stun", 0.0)),
		"weapon": base_item(str(inv.get("weapon", "spada")))}   # which clips the arena draws (sprite_knight_view.gd)


## Keeps a knight's feet off a lair's trunk: an ellipse just behind its entrance, so he walks
## round it (and behind it, where the painting covers him) instead of through it.
func _round_lairs(np: Vector2) -> Vector2:
	for l: Dictionary in lairs:
		var c: Vector2 = (l["pos"] as Vector2) + LAIR_SOLID_OFFSET
		var rel := (np - c) / LAIR_SOLID
		if rel.length() < 1.0:
			np = c + (rel.normalized() if rel.length() > 0.001 else Vector2.DOWN) * LAIR_SOLID
	return np


## The lair a knight could enter from where he stands (or -1).
func lair_near(p: Dictionary) -> int:
	var best := -1
	var best_d := LAIR_RADIUS
	for l: Dictionary in lairs:
		if bool(l["busy"]) or shut_for(l) > 0.0:
			continue
		var d: float = (p["pos"] as Vector2).distance_to(l["pos"])
		if d <= best_d:
			best_d = d
			best = int(l["id"])
	return best


# --- Step -----------------------------------------------------------------------

## Advances the map. Returns a list of plain-data events; "fight_start" events tell the
## owner to open an arena (see fight_entries()).
func step(delta: float) -> Array:
	var events: Array = []
	time += delta
	if winner != 0:
		return events
	_step_weather(events)
	_step_dragon(events)
	for l: Dictionary in lairs:
		if bool(l["raided"]) and not bool(l["busy"]) and shut_for(l) <= 0.0:
			_restock(l)
			events.append({"type": "lair_restocked", "lair": l["id"]})
	for p: Dictionary in players.values():
		match int(p["state"]):
			PState.FREE:
				var inv: Dictionary = p["inv"]
				var speed := SPEED * (HORSE_SPEED if bool(inv.get("horse", false)) else 1.0)
				if not (bool(inv.get("horse", false)) and bool(inv.get("ferri", false))):
					speed *= pow(STONE_SLOW, (inv["stones"] as Array).size())
				if on_home_land(p):
					speed *= BOND_SPEED
				speed *= weather_speed(p)
				var np: Vector2 = (p["pos"] as Vector2) + (p["move"] as Vector2) * speed * delta
				p["pos"] = _round_lairs(np).clamp(Vector2.ZERO, MAP_SIZE)
				if demo and not bool(p.get("bot", false)):   # the other zones are shut in the demo
					var open := demo_rect()
					var held: Vector2 = (p["pos"] as Vector2).clamp(open.position, open.end)
					if held != p["pos"] and (p["move"] as Vector2).length() > 0.1:
						events.append({"type": "demo_border", "player": p["id"]})
					p["pos"] = held
				if int(p["interact_seq"]) != int(p["_last_interact"]):
					p["_last_interact"] = p["interact_seq"]
					var hid := horse_near(p)
					var gi := grave_near(p)
					if hid >= 0 and not bool(p["inv"].get("horse", false)):
						var h: Dictionary = horses.pop_at(hid)
						p["inv"]["horse"] = true
						p["inv"]["ferri"] = bool(h["ferri"])
						events.append({"type": "horse_taken", "player": p["id"]})
					elif gi >= 0:   # a fallen knight's cross: what he had is there for the taking
						_begin_loot(p, {"grave": graves[gi]["id"]}, graves[gi]["inv"])
						events.append({"type": "grave_loot", "player": p["id"], "grave": graves[gi]["id"]})
					else:
						var foe := foe_near(p)
						if not foe.is_empty():
							events.append(_start_duel(p, foe))
						else:
							var lid := lair_near(p)
							if lid >= 0:
								events.append(_start_lair_fight(p, lairs[lid]))
				# Walking out of a tavern in the middle of a hand.
				var sid := shop_at(p["pos"])
				if sid != int(p["at_shop"]):
					if p.has("dice_hand"):   # walked away from the table: keeps what he had
						dice_keep(int(p["id"]), [true, true, true])
					p["at_shop"] = sid
				if int(p["state"]) == PState.FREE and (p["inv"]["stones"] as Array).size() >= ZONES.size() \
						and (p["pos"] as Vector2).distance_to(OBSERVATORY) <= OBSERVATORY_RADIUS and not guardian_busy:
					events.append(start_guardian(p))
			PState.DEAD:
				if time >= float(p["respawn_at"]):
					p["state"] = PState.FREE
					p["pos"] = wake_pos(p)
					p["protect_until"] = time + PROTECT_TIME
					events.append({"type": "respawn", "player": p["id"], "room": int(p.get("room", -1))})
			PState.LOOT:
				if time >= float(p["loot_until"]):
					finish_loot(int(p["id"]), {})   # took too long: walks away with nothing
			_:
				p["_last_interact"] = p["interact_seq"]
	return events


## Foretells, breaks and ends the weather. Events: "weather_coming", "weather_start",
## "weather_end", each with its "zone". In the demo it comes only to the open land.
func _step_weather(events: Array) -> void:
	if demo and not weather.is_empty() and weather["zone"] != DEMO_ZONE:   # a full game's save: not over a shut land
		weather = {}
	if weather.is_empty():
		if time >= weather_next:
			var lands: Array = ZONES.filter(func(z: String) -> bool: return z != weather_last)
			if demo:   # the demo: only the open land, time after time
				lands = [DEMO_ZONE]
			var zone: String = lands[weather_rng.randi() % lands.size()]
			var start := time + WEATHER_WARN
			weather = {"zone": zone, "start": start, "end": start + weather_rng.randf_range(WEATHER_TIME.x, WEATHER_TIME.y),
				"on": false}
			weather_last = zone
			events.append({"type": "weather_coming", "zone": zone})
	elif not bool(weather["on"]) and time >= float(weather["start"]):
		weather["on"] = true
		events.append({"type": "weather_start", "zone": weather["zone"]})
	elif bool(weather["on"]) and time >= float(weather["end"]):
		events.append({"type": "weather_end", "zone": weather["zone"]})
		weather = {}
		weather_next = time + weather_rng.randf_range(WEATHER_GAP.x, WEATHER_GAP.y)


## Test switch (env CLIMA): foretells the weather of `zone` now; it breaks in `warn` seconds and
## lasts the longest it can.
func force_weather(zone: String, warn: float = 3.0, last: float = WEATHER_TIME.y) -> void:
	weather = {"zone": zone, "start": time + warn, "end": time + warn + last, "on": false}
	weather_last = zone
	weather_next = time


## The land under foul weather right now ("" if none, or while it is only foretold).
func weather_zone() -> String:
	return str(weather["zone"]) if not weather.is_empty() and bool(weather["on"]) else ""


## What the weather does to knight `p` where he stands: WEATHERS[zone], or {} if nothing (clear
## sky, another land, or his own house's land, except in the demo, where it is everybody's land).
func weather_hits(p: Dictionary) -> Dictionary:
	var zone := weather_zone()
	if zone.is_empty() or zone_at(p["pos"]) != zone:
		return {}
	var home := int(p.get("home", -1))
	if not demo and home >= 0 and home < ZONES.size() and ZONES[home] == zone:   # the demo's one land spares nobody
		return {}
	return WEATHERS[zone]


## Pace on the map under the weather (1 if it does not touch him). Ice shoes on a horse beat the snow.
func weather_speed(p: Dictionary) -> float:
	var w := weather_hits(p)
	if w.is_empty():
		return 1.0
	var inv: Dictionary = p["inv"]
	if weather_zone() == "monti" and bool(inv.get("horse", false)) and bool(inv.get("ferri", false)):
		return 1.0
	return float(w.get("speed", 1.0))


## Public: the weather as the players see it: {} or {"zone", "on", "left"} ("left": seconds
## until it breaks while foretold, until it ends while on).
func public_weather() -> Dictionary:
	if weather.is_empty():
		return {}
	var on := bool(weather["on"])
	return {"zone": weather["zone"], "on": on, "left": maxf(0.0, float(weather["end" if on else "start"]) - time)}


# --- The dragon -------------------------------------------------------------------

## Hears, flies and ends the dragon's flight, and takes the first knight it passes over. Events:
## "dragon_coming" (with "from", "to"), "dragon_start", "dragon_gone", "dragon_strikes" (with
## "player", followed by its fight_start).
func _step_dragon(events: Array) -> void:
	if demo or dragon_busy:
		return
	if dragon.is_empty():
		if time >= dragon_next:
			_dragon_take_off(DRAGON_WARN)
			events.append({"type": "dragon_coming", "from": dragon["from"], "to": dragon["to"]})
		return
	if not bool(dragon["on"]):
		if time < float(dragon["start"]):
			return
		dragon["on"] = true
		events.append({"type": "dragon_start"})
	if time >= float(dragon["end"]):
		dragon = {}
		dragon_next = time + dragon_rng.randf_range(DRAGON_GAP.x, DRAGON_GAP.y)
		events.append({"type": "dragon_gone"})
		return
	var at := dragon_pos()
	var prey: Dictionary = {}
	var best := DRAGON_REACH
	for p: Dictionary in players.values():
		if is_protected(p) or bool(p.get("still", false)):
			continue
		var d := at.distance_to(p["pos"])
		if d <= best:
			best = d
			prey = p
	if not prey.is_empty():
		events.append({"type": "dragon_strikes", "player": prey["id"], "pos": at})
		events.append(_start_dragon_fight(prey))


## A new flight, heard now and over the edge in `warn` seconds: from a random point beyond one
## edge to a random point beyond the opposite one (the long way across, or the short one).
func _dragon_take_off(warn: float) -> void:
	var r := dragon_rng
	var side := r.randi_range(0, 3)   # 0 west, 1 east, 2 north, 3 south: where it comes from
	var o := DRAGON_OUT
	var a: Vector2
	var b: Vector2
	if side < 2:
		a = Vector2(-o, r.randf_range(0.1, 0.9) * MAP_SIZE.y)
		b = Vector2(MAP_SIZE.x + o, r.randf_range(0.1, 0.9) * MAP_SIZE.y)
	else:
		a = Vector2(r.randf_range(0.1, 0.9) * MAP_SIZE.x, -o)
		b = Vector2(r.randf_range(0.1, 0.9) * MAP_SIZE.x, MAP_SIZE.y + o)
	if side % 2 == 1:
		var t := a
		a = b
		b = t
	var start := time + warn
	dragon = {"from": a, "to": b, "start": start, "end": start + a.distance_to(b) / DRAGON_SPEED, "on": false}
	_dragon_hoard(dragon_hoard)


## Where the dragon is now (where it will come from, while only heard).
func dragon_pos() -> Vector2:
	if dragon.is_empty():
		return Vector2(-1.0e6, -1.0e6)
	var a: Vector2 = dragon["from"]
	var b: Vector2 = dragon["to"]
	var t := clampf((time - float(dragon["start"])) / maxf(0.001, float(dragon["end"]) - float(dragon["start"])), 0.0, 1.0)
	return a.lerp(b, t)


## Test switch (env DRAGO): the dragon is heard now and comes over the edge in `warn` seconds,
## aimed straight at `over` when given (a knight's position).
func force_dragon(warn: float = 3.0, over := Vector2(-1, -1)) -> void:
	dragon_busy = false
	_dragon_take_off(warn)
	if over.x >= 0.0:
		var dir := Vector2(1.0, 0.25).normalized()   # west to east, a little downhill: across the screen
		var a := over - dir * 1500.0   # in sight soon after it is heard
		dragon["from"] = a
		dragon["to"] = over + dir * 3000.0
		dragon["end"] = float(dragon["start"]) + (a.distance_to(dragon["to"])) / DRAGON_SPEED


## Fills the hoard up to what it always has when it flies: some gold and potions, a chest, one
## plain ring (what it took from beaten knights stays in it too). Its epic pieces are added when
## it is beaten (_dragon_epics).
func _dragon_hoard(h: Dictionary) -> Dictionary:
	if h.is_empty():
		h.merge({"gold": 0, "potions": 0, "forza": 0, "vigore": 0, "chest": 0, "stones": [], "gear": []})
	var gear: Array = h["gear"]
	h["gold"] = maxi(int(h["gold"]), dragon_rng.randi_range(120, 200))
	h["potions"] = maxi(int(h["potions"]), 2)
	h["forza"] = maxi(int(h["forza"]), 1)
	h["vigore"] = maxi(int(h["vigore"]), 1)
	h["chest"] = maxi(int(h["chest"]), 1)
	if not gear.any(func(g: String) -> bool: return RINGS.has(g) and not is_epic(g)):
		var rings := RINGS.keys().filter(func(g: String) -> bool: return not is_epic(g))
		gear.append(rings[dragon_rng.randi_range(0, rings.size() - 1)])
	return h


func _start_dragon_fight(p: Dictionary) -> Dictionary:
	var fid := _next_fight
	_next_fight += 1
	dragon = {}
	dragon_busy = true
	p["state"] = PState.FIGHT
	p["fight"] = fid
	p["move"] = Vector2.ZERO
	_fights[fid] = {"kind": "drago", "players": [p["id"]]}
	return {"type": "fight_start", "fight": fid, "kind": "drago", "players": [p["id"]], "zone": zone_at(p["pos"])}


## The dragon won: half his gold and one thing of his pack (never what he wears, never a Seal)
## go into its hoard. Returns [gold, item ("" if the pack was empty)].
func _dragon_takes(p: Dictionary) -> Array:
	var inv: Dictionary = p["inv"]
	var gold := int(ceil(int(inv["gold"]) * DRAGON_TAKE))
	inv["gold"] = int(inv["gold"]) - gold
	dragon_hoard["gold"] = int(dragon_hoard["gold"]) + gold
	var pack := Pack.items(inv)
	var item := ""
	if not pack.is_empty():
		item = str(pack[dragon_rng.randi_range(0, pack.size() - 1)]["item"])
		Pack.remove(inv, item)
		if Pack.POTIONS.has(item):
			var key: String = Pack.COUNTER[item]
			dragon_hoard[key] = int(dragon_hoard.get(key, 0)) + 1
		else:
			(dragon_hoard["gear"] as Array).append(item)
	return [gold, item]


## Beating the dragon tells where one of the Seals he lacks lies (that lair marked on his map, as
## the sharpest tavern rumour). Returns the zone, or "" if there is none left to tell.
func _dragon_reveals(p: Dictionary) -> String:
	var zones: Array = []
	for z: String in ZONES:
		if (p["inv"]["stones"] as Array).has(z) or int(p["rumours"].get(z, {}).get("level", 0)) >= 3:
			continue
		for l: Dictionary in lairs:
			if (l["loot"]["stones"] as Array).has(z):
				zones.append([z, l])
	if zones.is_empty():
		return ""
	var pick: Array = zones[dragon_rng.randi_range(0, zones.size() - 1)]
	var l: Dictionary = pick[1]
	var rect := zone_rect(pick[0])
	p["rumours"][pick[0]] = {"level": 3, "half": "ovest" if (l["pos"] as Vector2).x < rect.get_center().x else "est",
		"lair_level": int(l["level"]), "lair": int(l["id"])}
	return pick[0]


## Public: the dragon as the players see it: {} or {"pos", "to", "on", "left"} ("left": seconds
## until it comes over the edge while heard, until it is gone while flying).
func public_dragon() -> Dictionary:
	if dragon.is_empty():
		return {}
	var on := bool(dragon["on"])
	return {"pos": dragon_pos(), "to": dragon["to"], "on": on,
		"left": maxf(0.0, float(dragon["end" if on else "start"]) - time)}


## The nearest knight `p` could attack now ({} if none): both free, neither protected nor in a
## safe place, within ATTACK_RADIUS.
func foe_near(p: Dictionary) -> Dictionary:
	if is_protected(p):
		return {}
	var best: Dictionary = {}
	var best_d := ATTACK_RADIUS
	for q: Dictionary in players.values():
		if q == p or is_protected(q):
			continue
		var d := (p["pos"] as Vector2).distance_to(q["pos"])
		if d <= best_d:
			best_d = d
			best = q
	return best


func _start_lair_fight(p: Dictionary, l: Dictionary) -> Dictionary:
	var fid := _next_fight
	_next_fight += 1
	l["busy"] = true
	p["state"] = PState.FIGHT
	p["fight"] = fid
	p["move"] = Vector2.ZERO
	_fights[fid] = {"kind": "lair", "lair": l["id"], "players": [p["id"]]}
	return {"type": "fight_start", "fight": fid, "kind": "lair", "lair": l["id"], "players": [p["id"]],
		"zone": l["zone"]}


## The four Seals at the Observatory: first the guardian at the door (Monsters.GUARDIAN).
## The game is won only when it falls (end_fight).
func start_guardian(p: Dictionary) -> Dictionary:
	var fid := _next_fight
	_next_fight += 1
	guardian_busy = true
	p["state"] = PState.FIGHT
	p["fight"] = fid
	p["move"] = Vector2.ZERO
	_fights[fid] = {"kind": "guardian", "players": [p["id"]]}
	return {"type": "fight_start", "fight": fid, "kind": "guardian", "players": [p["id"]], "zone": "osservatorio"}


func _start_duel(a: Dictionary, b: Dictionary) -> Dictionary:
	var fid := _next_fight
	_next_fight += 1
	for p: Dictionary in [a, b]:
		p["state"] = PState.FIGHT
		p["fight"] = fid
		p["move"] = Vector2.ZERO
	_fights[fid] = {"kind": "duel", "players": [a["id"], b["id"]]}
	return {"type": "fight_start", "fight": fid, "kind": "duel", "players": [a["id"], b["id"]],
		"zone": zone_at(a["pos"])}


## The Castellano's alley (village.gd): "lezione", his lesson against a white knight who does not
## hurt (lezione.gd), or "prova", a real fight with him at the game's difficulty. Only a free knight
## standing in his own castle; nothing is won or lost, and the potions drunk stay for the next real fight.
func start_training(pid: int, what: String) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not what in TRAINING \
			or shop_at(p["pos"]) != CASTLE_SHOP + int(p.get("home", -1)):
		return {}
	var fid := _next_fight
	_next_fight += 1
	p["state"] = PState.FIGHT
	p["fight"] = fid
	p["move"] = Vector2.ZERO
	_fights[fid] = {"kind": what, "players": [pid]}
	return {"type": "fight_start", "fight": fid, "kind": what, "players": [pid], "zone": "vicolo"}


## Test switch (--fight): sends a free player straight into a lair fight against `count`
## monsters `kind` (scripts/monsters.gd id; 0: as many as the lair would send). A lair of the right zone is turned into one of the right
## level, restocked if raided. Returns the fight_start event, or {} if the player is busy.
func debug_fight(pid: int, kind: String, count: int = 0) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE:
		return {}
	if kind == Monsters.DRAGON:   # the dragon comes down on him right here
		p["protect_until"] = 0.0
		var ev := _start_dragon_fight(p)
		_fights[int(ev["fight"])]["debug"] = true
		return ev
	if kind == Monsters.GUARDIAN:   # the Observatory's door (a win there does not end the game)
		p["protect_until"] = 0.0
		var ev := start_guardian(p)
		_fights[int(ev["fight"])]["debug"] = true
		return ev
	if kind.begins_with("duello"):   # duello[:his weapon[:yours]]: a bot knight right here
		var parts := kind.split(":")
		var foe: Dictionary = {}
		for q: Dictionary in players.values():
			if bool(q["bot"]) and q["name"] == "Rivale":
				foe = q
		if foe.is_empty():
			foe = add_player(0, "Rivale", true)
		elif int(foe["state"]) != PState.FREE:
			return {}   # still being revived after the last duel
		for q: Array in [[foe, parts[1] if parts.size() > 1 else "spada"], [p, parts[2] if parts.size() > 2 else ""]]:
			var inv: Dictionary = q[0]["inv"]
			if not str(q[1]).is_empty() and WEAPONS.has(str(q[1])):
				inv["weapon"] = str(q[1])
				inv["shield"] = "" if _two_hands(inv) else "scudo"
		foe["pos"] = p["pos"]
		if debug_seal:   # something worth taking from his pack
			_move_seal(_seal_for(p), foe["inv"]["stones"])
		p["protect_until"] = 0.0
		var duel := _start_duel(p, foe)
		_fights[int(duel["fight"])]["debug"] = true
		return duel
	for zone: String in Monsters.BY_ZONE:
		var lv: int = (Monsters.BY_ZONE[zone] as Array).find(kind) + 1
		if lv == 0:
			continue
		for l: Dictionary in lairs:
			if l["zone"] != zone or bool(l["busy"]):
				continue
			l["level"] = lv
			l["monster"] = MONSTERS[zone][lv - 1]
			l["raided"] = false
			# count >= 1: that many at once; 0: the lair's own rule (lair_lineup).
			if count >= 1:
				l["together"] = clampi(count, 1, 3)
				l["waves"] = 1
			else:
				l.erase("together")
				l.erase("waves")
			l.erase("gone")
			if debug_seal:   # the loot shows a Seal: this zone's, moved here from its own lair
				var z := zone if not (p["inv"]["stones"] as Array).has(zone) else _seal_for(p)
				_move_seal(z, l["loot"]["stones"])
			p["pos"] = l["pos"]
			p["protect_until"] = 0.0
			return _start_lair_fight(p, l)
	return {}


## Where a knight may walk in the demo: the open zone, short of its borders.
static func demo_rect() -> Rect2:
	return zone_rect(DEMO_ZONE).grow(-60.0)


## The demo's waiting knight ({} if he is not on the map).
func demo_boss() -> Dictionary:
	for p: Dictionary in players.values():
		if bool(p.get("demo_boss", false)):
			return p
	return {}


## In the demo, once a player holds the open zone's Seal, a knight comes to wait for him, standing
## still at `pos`, well armed. Returns him when he has just come ({} otherwise).
func demo_boss_check(p_name: String, pos: Vector2) -> Dictionary:
	if not demo or demo_won or not demo_boss().is_empty():
		return {}
	var found := players.values().any(func(q: Dictionary) -> bool:
		return not bool(q.get("bot", false)) and (q["inv"]["stones"] as Array).has(DEMO_ZONE))
	if not found:
		return {}
	var b := add_player(0, p_name, true)
	b["demo_boss"] = true
	b["still"] = true
	for l: Dictionary in lairs:   # not on a lair's doorstep (E would be ambiguous there)
		var d := pos - (l["pos"] as Vector2)
		if d.length() < 280.0:
			pos = (l["pos"] as Vector2) + (d.normalized() if d.length() > 1.0 else Vector2.RIGHT) * 280.0
	b["pos"] = pos.clamp(demo_rect().position, demo_rect().end)
	var inv: Dictionary = b["inv"]
	inv["armour"] = "maglia"
	inv["shield"] = "scudo_ferro"
	inv["gold"] = 120
	return b


## The first zone whose Seal this knight does not hold yet ("" if he has all four).
func _seal_for(p: Dictionary) -> String:
	for z: String in ZONES:
		if not (p["inv"]["stones"] as Array).has(z):
			return z
	return ""


## Moves zone's Seal into `to` (a lair's loot or a knight's pack), out of wherever else it is,
## so there is still exactly one of it in the world.
func _move_seal(zone: String, to: Array) -> void:
	if zone.is_empty() or to.has(zone):
		return
	for l: Dictionary in lairs:
		(l["loot"]["stones"] as Array).erase(zone)
	for q: Dictionary in players.values():
		(q["inv"]["stones"] as Array).erase(zone)
	to.append(zone)


## How a lair's monsters come when it is set to a count (debug, the tour): [how many at once,
## how many waves], each wave from the back of the arena when the last has fallen. Otherwise
## a lair sends a swarm (is_swarm, swarm_size): its monsters walk in from the sides, a few at
## a time (game.gd _next_swarm).
static func lair_lineup(l: Dictionary) -> Array:
	var lv := int(l["level"])
	var together := int(l.get("together", 1))
	var waves := int(l.get("waves", {2: 3}.get(lv, 1)))
	return [together, waves]


## A lair with no count of its own: its monsters swarm in from the sides.
static func is_swarm(l: Dictionary) -> bool:
	return not l.has("together")


## How many come in a swarm, within the lair level's SWARM range: drawn for that fight (the same
## every time it is asked with the same salt; fight_entries keeps a random one for each fight).
static func swarm_size(fid: int, l: Dictionary, salt: int = 0) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = hash([fid, int(l["id"]), salt, "sciame"])
	var range: Array = SWARM[clampi(int(l["level"]), 1, 3)]
	return r.randi_range(int(range[0]), int(range[1]))


## The most of a swarm standing at once, for a lair level.
static func swarm_on_floor(level: int) -> int:
	return int(SWARM[clampi(level, 1, 3)][2])


## Monster id inside the arena for a lair fight (negative, so it never clashes with a peer id).
## Up to MONSTER_IDS a lair (a swarm brings up to 10, WorldSim.SWARM).
const MONSTER_IDS := 16
static func monster_id(lair_id: int, n: int = 0) -> int:
	return -1000 - lair_id * MONSTER_IDS - n


## Who fights in an arena, with their arena stats.
func fight_entries(fid: int) -> Array:
	var f: Dictionary = _fights.get(fid, {})
	var out: Array = []
	for pid: int in f.get("players", []):
		var p: Dictionary = players[pid]
		var e := {"id": pid, "name": p["name"], "color": p["color"],
			"potions": 0, "bot": bool(p.get("bot", false))}   # no drinking in the arena: potions are drunk before
		# The blood bond and the weather are fixed when the fight starts (no weather at the Observatory).
		var w := weather_hits(p) if not f.get("kind", "") in ["guardian", "drago"] + TRAINING else {}
		# In the alley no potion counts (they wait for the next real fight), nor the blood bond.
		var training: bool = f.get("kind", "") in TRAINING
		e.merge(knight_stats(p["inv"], {} if training else p["buffs"], on_home_land(p) and not training, w))
		if not w.is_empty():
			e["weather"] = weather_zone()
		out.append(e)
	if f.get("kind", "") in TRAINING:
		var e := {"id": TRAINER_ID, "name": TRAINER_NAME, "color": TRAINER_COLOR, "potions": 0, "bot": true, "white": true}
		e.merge(knight_stats(TRAINER_KIT, {}, false, {}))
		if f["kind"] == "lezione":   # he teaches: he cannot fall and his blows do not hurt
			e["max_hp"] = TRAINER_HP
			e["power"] = 0.0
			e["tutor"] = true
		out.append(e)
	if f.get("kind", "") == "guardian":
		var g := Monsters.GUARDIAN
		var ms := Monsters.stamina_of(Monsters.stat(g, Monsters.STA)) * GUARDIAN_STAMINA
		out.append({"id": GUARDIAN_ID, "name": "Il Testimone", "color": 4,
			"max_hp": Monsters.hp_of(Monsters.stat(g, Monsters.HP)) * GUARDIAN_HP,
			"power": Monsters.power_of(Monsters.stat(g, Monsters.DMG)) * GUARDIAN_POWER,
			"max_stamina": ms, "regen": ms / Monsters.KNIGHT_STAMINA, "bot": true,
			"kind": g, "wave": 0, "level": 4})
	if f.get("kind", "") == "drago":
		var g := Monsters.DRAGON
		var ms := Monsters.stamina_of(Monsters.stat(g, Monsters.STA)) * DRAGON_STAMINA
		out.append({"id": DRAGON_ID, "name": "Il Drago Vermiglio", "color": 4,
			"max_hp": Monsters.hp_of(Monsters.stat(g, Monsters.HP)) * DRAGON_HP,
			"power": Monsters.power_of(Monsters.stat(g, Monsters.DMG)) * DRAGON_POWER,
			"max_stamina": ms, "regen": ms / Monsters.KNIGHT_STAMINA, "bot": true,
			"kind": g, "wave": 0, "level": 4})
	if f.get("kind", "") == "lair":
		var l: Dictionary = lairs[int(f["lair"])]
		var lv := int(l["level"])
		var swarm := is_swarm(l)
		if swarm and not f.has("salt"):
			f["salt"] = randi()   # a new count every fight, not the same for the first fight of each game
		var lineup := [1, swarm_size(fid, l, int(f.get("salt", 0)))] if swarm else lair_lineup(l)
		var kind := Monsters.for_lair(str(l["zone"]), lv)
		var boss := lv >= 3
		var ms := Monsters.stamina_of(Monsters.stat(kind, Monsters.STA)) * (LAIR3_STAMINA if boss else 1.0)
		var hp := Monsters.hp_of(Monsters.stat(kind, Monsters.HP)) * (LAIR3_HP if boss else 1.0) \
			* (float(SWARM_HP[clampi(lv, 1, 3)]) if swarm else 1.0)
		var n := 0
		for wave in lineup[1]:
			for i in lineup[0]:
				var e := {"id": monster_id(int(l["id"]), n), "name": "%s (liv. %d)" % [l["monster"], lv],
					"color": 4, "max_hp": hp,
					"power": Monsters.power_of(Monsters.stat(kind, Monsters.DMG)) * (LAIR3_POWER if boss else 1.0),
					"max_stamina": ms, "regen": ms / Monsters.KNIGHT_STAMINA, "bot": true,
					"kind": kind, "wave": wave, "level": lv}
				if swarm:
					e["wave"] = 1        # nobody on the floor at first: they all walk in (game.gd)
					e["swarm"] = swarm_on_floor(lv)   # how many of them may stand at once
				out.append(e)
				n += 1
	return out


## The arena reports who is left standing and how many healing potions each knight still
## has (`potions_left`: id -> n; missing = none drunk). Starts looting / respawns, returns events.
## level: the difficulty (difficulty.gd), for what a beaten player loses; bots lose the normal.
func end_fight(fid: int, winner_id: int, potions_left: Dictionary = {}, level: Dictionary = {}) -> Array:
	var events: Array = []
	var f: Dictionary = _fights.get(fid, {})
	if f.is_empty():
		return events
	_fights.erase(fid)
	if f["kind"] in TRAINING:   # the alley: back in the courtyard as he was, nothing won or lost
		for pid: int in f["players"]:
			var p: Dictionary = players.get(pid, {})
			if not p.is_empty():
				p["state"] = PState.FREE
				p["fight"] = 0
				events.append({"type": "training_over", "player": pid, "kind": f["kind"], "won": winner_id == pid})
		return events
	for pid: int in f["players"]:
		var p: Dictionary = players.get(pid, {})
		if p.is_empty():
			continue
		p["buffs"] = {"forza": false, "vigore": false, "cura": false}   # they last one fight
	if f["kind"] == "guardian":
		guardian_busy = false
		var pid: int = f["players"][0]
		var p: Dictionary = players.get(pid, {})
		if p.is_empty():
			return events
		if winner_id == pid and bool(f.get("debug", false)):   # --fight testimone: just a test
			p["state"] = PState.FREE
			p["fight"] = 0
		elif winner_id == pid:   # the door opens: the game is won
			winner = pid
			p["state"] = PState.WON
			p["fight"] = 0
			events.append({"type": "victory", "player": winner, "name": p["name"]})
		else:   # wakes as after any defeat, Seals and gold kept
			_defeat(events, p, not bool(p.get("bot", false)) and bool(level.get("horse", false)))
			events.append({"type": "guardian_lost", "player": pid})
		return events
	if f["kind"] == "drago":
		dragon_busy = false
		var pid: int = f["players"][0]
		var p: Dictionary = players.get(pid, {})
		if p.is_empty():
			dragon_next = time + dragon_rng.randf_range(DRAGON_GAP.x, DRAGON_GAP.y)
			return events
		if winner_id == pid:
			dragon_next = time + DRAGON_GAP_BEATEN
			_dragon_epics()
			_begin_loot(p, {"drago": true}, dragon_hoard)
			events.append({"type": "dragon_beaten", "player": pid, "seal": _dragon_reveals(p)})
		else:
			dragon_next = time + dragon_rng.randf_range(DRAGON_GAP.x, DRAGON_GAP.y)
			var took := _dragon_takes(p)
			_defeat(events, p, not bool(p.get("bot", false)) and bool(level.get("horse", false)))
			events.append({"type": "dragon_won", "player": pid, "gold": took[0], "item": took[1]})
		return events
	if f["kind"] == "lair":
		var l: Dictionary = lairs[int(f["lair"])]
		l["busy"] = false
		var pid: int = f["players"][0]
		var p: Dictionary = players.get(pid, {})
		if p.is_empty():
			return events
		if winner_id == pid:
			l["raided"] = true
			l["raided_at"] = time
			_begin_loot(p, {"lair": l["id"]}, l["loot"])
			events.append({"type": "lair_won", "player": pid, "lair": l["id"]})
		else:
			var human := not bool(p.get("bot", false))
			var take := float(level.get("gold", MONSTER_GOLD_TAKE)) if human else MONSTER_GOLD_TAKE
			var lost := int(ceil(int(p["inv"]["gold"]) * take))
			p["inv"]["gold"] = int(p["inv"]["gold"]) - lost
			l["loot"]["gold"] = int(l["loot"]["gold"]) + lost
			_defeat(events, p, human and bool(level.get("horse", false)))
			events.append({"type": "lair_lost", "player": pid, "lair": l["id"], "gold": lost})
	else:
		# The loser first: if he falls for good, the winner loots his cross (it holds all he had).
		var grave := -1
		for pid: int in f["players"]:
			var p: Dictionary = players.get(pid, {})
			if not p.is_empty() and pid != winner_id:
				grave = _defeat(events, p, not bool(p.get("bot", false)) and bool(level.get("horse", false)))
		if players.has(winner_id):
			var loser_id: int = (f["players"] as Array).filter(func(x: int) -> bool: return x != winner_id)[0]
			var loser: Dictionary = players.get(loser_id, {})
			_begin_loot(players[winner_id], {"grave": grave} if grave >= 0 else {"player": loser_id},
				loser["inv"] if not loser.is_empty() else {})
		events.append({"type": "duel_over", "players": f["players"], "winner": winner_id})
	return events


## A knight beaten: he wakes again later, or, with no lives left (hardcore), falls for good.
## Adds an "eliminated" event then. Returns the id of the cross he left (-1: he wakes again).
func _defeat(events: Array, p: Dictionary, keep_horse: bool = false) -> int:
	_kill(p, keep_horse)
	if lives_max <= 0:
		return -1
	p["lives"] = int(p.get("lives", lives_max)) - 1
	if int(p["lives"]) > 0:
		return -1
	var gid := _bury(p)
	events.append({"type": "eliminated", "player": p["id"], "name": p["name"], "grave": gid})
	return gid


## He falls for good: a cross where he fell with all he had (worn and in his pack), and he is out.
func _bury(p: Dictionary) -> int:
	var gid := _next_grave
	_next_grave += 1
	var inv: Dictionary = p["inv"]
	inv["horse"] = false   # his horse, if any, already stands there riderless (_kill)
	inv["ferri"] = false
	graves.append({"id": gid, "pos": p["pos"], "name": p["name"], "home": int(p["home"]), "inv": inv})
	p["inv"] = {"gold": 0, "potions": 0, "forza": 0, "vigore": 0, "chest": 0, "stones": [],
		"armour": "", "weapon": "", "shield": "", "ring": "", "ring2": "", "horse": false, "ferri": false, "pack": []}
	p["buffs"] = {"forza": false, "vigore": false, "cura": false}
	p["state"] = PState.OUT
	p["lives"] = 0
	return gid


## The cross a knight could loot from where he stands (index in graves, or -1): one with something left.
func grave_near(p: Dictionary) -> int:
	for i in graves.size():
		var g: Dictionary = graves[i]
		if (p["pos"] as Vector2).distance_to(g["pos"]) <= GRAVE_RADIUS and not grave_empty(g):
			return i
	return -1


static func grave_empty(g: Dictionary) -> bool:
	var v := _pile_view(g["inv"])
	return int(v["gold"]) <= 0 and int(v["chest"]) <= 0 and (v["stones"] as Array).is_empty() \
		and int(v["potions"]) + int(v["forza"]) + int(v["vigore"]) <= 0 and (v["gear"] as Array).is_empty()


## Public: the crosses, {id, pos, name, home, empty}.
func public_graves() -> Array:
	return graves.map(func(g: Dictionary) -> Dictionary:
		return {"id": g["id"], "pos": g["pos"], "name": g["name"], "home": g["home"], "empty": grave_empty(g)})


func _kill(p: Dictionary, keep_horse: bool = false) -> void:
	if bool(p["inv"].get("horse", false)) and not keep_horse:
		# His horse stays where he fell, saddled, for whoever gets there first.
		horses.append({"id": _next_horse, "pos": p["pos"], "ferri": bool(p["inv"].get("ferri", false)),
			"human": not bool(p.get("bot", false))})
		_next_horse += 1
		p["inv"]["horse"] = false
		p["inv"]["ferri"] = false
	p["state"] = PState.DEAD
	p["respawn_at"] = time + RESPAWN_TIME
	p["fight"] = 0


func _begin_loot(p: Dictionary, source: Dictionary, pile: Dictionary) -> void:
	p["state"] = PState.LOOT
	p["fight"] = 0
	p["loot_from"] = source
	p["loot_until"] = time + LOOT_TIMEOUT


## What the looting knight may choose from and his budget. The pile is always in the same
## shape: gold, chest, stones, potion counts (potions = healing, forza, vigore) and gear
## (the other things that go in a pack). A loser's pack and what he wears can be taken.
func loot_offer(pid: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.LOOT:
		return {}
	return {"pile": _pile_view(_pile(p["loot_from"])), "budget": loot_budget(p),
		"has_chest": int(p["inv"]["chest"]) > 0, "source": p["loot_from"],
		"until": float(p["loot_until"]) - time}


func _pile(source: Dictionary) -> Dictionary:
	if source.has("drago"):
		return dragon_hoard
	if source.has("lair"):
		return lairs[int(source["lair"])]["loot"]
	if source.has("grave"):
		for g: Dictionary in graves:
			if int(g["id"]) == int(source["grave"]):
				return g["inv"]
	var other: Dictionary = players.get(int(source.get("player", 0)), {})
	return other["inv"] if not other.is_empty() else {"gold": 0, "potions": 0, "chest": 0, "stones": [], "gear": []}


static func _pile_view(pile: Dictionary) -> Dictionary:
	var gear: Array = (pile.get("gear", []) as Array).duplicate() if not pile.has("pack") else Pack.gear(pile)
	if pile.has("pack"):   # a beaten knight: what he wears can be taken too
		for s: String in WORN_SLOTS:
			if str(pile.get(s, "")) != "":
				gear.append(str(pile[s]))
	return {"gold": int(pile.get("gold", 0)), "chest": int(pile.get("chest", 0)),
		"stones": (pile.get("stones", []) as Array).duplicate(), "potions": int(pile.get("potions", 0)),
		"forza": int(pile.get("forza", 0)), "vigore": int(pile.get("vigore", 0)), "gear": gear}


## Takes one thing that goes in a pack out of a pile (a lair's loot or a loser's inventory).
static func _pile_take(pile: Dictionary, item: String) -> bool:
	if pile.has("pack"):   # a knight's inventory: his pack first, then what he wears
		if Pack.remove(pile, item) == 1:
			return true
		for s: String in WORN_SLOTS:
			if str(pile.get(s, "")) == item:
				pile[s] = ""
				return true
		return false
	if Pack.POTIONS.has(item):
		var key: String = Pack.COUNTER[item]
		if int(pile.get(key, 0)) <= 0:
			return false
		pile[key] = int(pile[key]) - 1
		return true
	var g: Array = pile.get("gear", [])
	if not g.has(item):
		return false
	g.erase(item)
	return true


## Takes what the knight chose (clamped to what is there, to his budget and to the room in his
## pack), then releases him with a few seconds of protection. Returns what was actually taken.
## want: {"stones": [zone], "chest": 0|1, "gold": n, "items": [{"item", "x", "y"}]} where x/y is
## where he put it in his pack (-1: anywhere it fits).
func finish_loot(pid: int, want: Dictionary) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.LOOT:
		return {}
	var pile := _pile(p["loot_from"])
	var inv: Dictionary = p["inv"]
	var left := loot_budget(p)
	var took := {"gold": 0, "chest": 0, "stones": [], "items": []}
	# Most valuable first: Seals, chest, the pack things, gold.
	for z in want.get("stones", []):
		if (pile["stones"] as Array).has(z) and left >= VALUE["stone"] and not (inv["stones"] as Array).has(z):
			(pile["stones"] as Array).erase(z)
			(inv["stones"] as Array).append(z)
			(took["stones"] as Array).append(z)
			left -= VALUE["stone"]
	if int(want.get("chest", 0)) > 0 and int(pile.get("chest", 0)) > 0 and int(inv["chest"]) == 0 and left >= VALUE["chest"]:
		pile["chest"] = int(pile["chest"]) - 1
		inv["chest"] = 1
		took["chest"] = 1
		left -= VALUE["chest"]
	for e: Dictionary in want.get("items", []):
		var item := str(e.get("item", ""))
		if not Pack.known(item) or item_value(item) > left:
			continue
		var x := int(e.get("x", -1))
		var y := int(e.get("y", -1))
		var at := Vector2i(x, y) if x >= 0 and Pack.fits(Pack.items(inv), item, x, y) else Pack.free_spot(Pack.items(inv), item)
		if at.x < 0 or not _pile_take(pile, item):
			continue
		Pack.add(inv, item, at.x, at.y)
		(took["items"] as Array).append(item)
		left -= item_value(item)
	var g := mini(mini(int(want.get("gold", 0)), int(pile.get("gold", 0))), left)
	if g > 0:
		pile["gold"] = int(pile["gold"]) - g
		inv["gold"] = int(inv["gold"]) + g
		took["gold"] = g
	var src: Dictionary = p["loot_from"]
	p["state"] = PState.FREE
	p["loot_from"] = {}
	p["protect_until"] = time + PROTECT_TIME
	return took


# --- Backpack and worn gear (on the map) -------------------------------------------------

## Moves a thing inside the pack. Returns {"ok", "msg"}.
func move_item(pid: int, index: int, x: int, y: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or not int(p["state"]) in [PState.FREE, PState.LOOT]:   # also to make room while looting
		return {"ok": false, "msg": ""}
	var pack := Pack.items(p["inv"])
	if index < 0 or index >= pack.size():
		return {"ok": false, "msg": ""}
	if not Pack.fits(pack, pack[index]["item"], x, y, index):
		return {"ok": false, "msg": "Lì non entra."}
	pack[index]["x"] = x
	pack[index]["y"] = y
	return {"ok": true, "msg": ""}


## Puts on a piece of gear from the pack; what was worn goes back into the pack (where the new
## piece was, if it fits there). `want`: the slot it was dropped on (a ring: which finger; else
## a free finger, or the first). Returns {"ok", "msg"}.
func equip(pid: int, index: int, want := "") -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE:
		return {"ok": false, "msg": ""}
	var inv: Dictionary = p["inv"]
	var pack := Pack.items(inv)
	if index < 0 or index >= pack.size():
		return {"ok": false, "msg": ""}
	var e: Dictionary = pack[index]
	var item: String = e["item"]
	var slot := gear_slot(item)
	if slot == "":
		return {"ok": false, "msg": "Non si indossa."}
	if want != "" and slot_kind(want) != slot:
		return {"ok": false, "msg": "Non va lì."}
	if slot == "ring":
		slot = want if want != "" else ("ring2" if str(inv.get("ring", "")) != "" and str(inv.get("ring2", "")) == "" else "ring")
	if slot == "shield" and _two_hands(inv):
		return {"ok": false, "msg": "Con lo spadone non puoi tenere lo scudo."}
	var before := pack.duplicate(true)
	pack.remove_at(index)
	var old := str(inv.get(slot, ""))
	var back: Array = []   # what has to go into the pack
	if old != "":
		back.append(old)
	if two_handed(item) and str(inv.get("shield", "")) != "":
		back.append(inv["shield"])
	for b: String in back:
		if not Pack.add(inv, b, int(e["x"]), int(e["y"])):
			inv["pack"] = before
			Pack.sync(inv)
			return {"ok": false, "msg": ["Non c'è posto nello zaino per %s.", "~" + str(GOODS[b]["name"])]}
	inv[slot] = item
	if two_handed(item):
		inv["shield"] = ""
	Pack.sync(inv)
	return {"ok": true, "msg": ["Indossi: %s.", "~" + str(GOODS[item]["name"])]}


## Takes off a piece of gear into the pack (at x, y if it fits there). Returns {"ok", "msg"}.
func unequip(pid: int, slot: String, x := -1, y := -1) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not slot in WORN_SLOTS:
		return {"ok": false, "msg": ""}
	var inv: Dictionary = p["inv"]
	var item := str(inv.get(slot, ""))
	if item == "":
		return {"ok": false, "msg": ""}
	if not Pack.add(inv, item, x, y):
		return {"ok": false, "msg": "Lo zaino è pieno."}
	inv[slot] = ""
	var msg := ["Tolto: %s.", "~" + str(GOODS[item]["name"])]
	if slot == "weapon":
		msg[0] = "Tolto: %s. A mani nude si combatte male: rimetti un'arma."
	return {"ok": true, "msg": msg}


## Swaps worn gear with a piece of the same kind in the pack (index): the worn piece goes to (x, y),
## where it fits once the other is out (a greatsword dropped on the sword's column), and the other
## is put on. With a greatsword put on, the shield goes into the pack too. Returns {"ok", "msg"}.
func swap_worn(pid: int, slot: String, index: int, x: int, y: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE or not slot in WORN_SLOTS:
		return {"ok": false, "msg": ""}
	var inv: Dictionary = p["inv"]
	var worn := str(inv.get(slot, ""))
	var pack := Pack.items(inv)
	if worn == "" or index < 0 or index >= pack.size():
		return {"ok": false, "msg": ""}
	var item: String = pack[index]["item"]
	if gear_slot(item) != slot_kind(slot) or not Pack.fits(pack, worn, x, y, index):
		return {"ok": false, "msg": "Lì non entra."}
	if slot == "shield" and _two_hands(inv):
		return {"ok": false, "msg": "Con lo spadone non puoi tenere lo scudo."}
	var before := pack.duplicate(true)
	pack.remove_at(index)
	pack.append({"item": worn, "x": x, "y": y})
	if two_handed(item) and str(inv.get("shield", "")) != "":
		if not Pack.add(inv, inv["shield"]):
			inv["pack"] = before
			Pack.sync(inv)
			return {"ok": false, "msg": ["Non c'è posto nello zaino per %s.", "~" + str(GOODS[inv["shield"]]["name"])]}
		inv["shield"] = ""
	inv[slot] = item
	Pack.sync(inv)
	return {"ok": true, "msg": ["Indossi: %s.", "~" + str(GOODS[item]["name"])]}


## Sells a thing of the pack (index) in a town or a castle, for SELL_SHARE of its base price.
## Worn gear must be taken off first. Returns {"ok", "msg"}.
const SELL_SHARE := 0.5


static func sell_price(item: String) -> int:
	return maxi(1, int(round(int(GOODS.get(item, {}).get("price", 0)) * SELL_SHARE))) if GOODS.has(item) else 0


func sell(pid: int, index: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty() or int(p["state"]) != PState.FREE:
		return {"ok": false, "msg": ""}
	if shop_at(p["pos"]) < 0:
		return {"ok": false, "msg": "Si vende solo nei villaggi e nei castelli."}
	var inv: Dictionary = p["inv"]
	var pack := Pack.items(inv)
	if index < 0 or index >= pack.size():
		return {"ok": false, "msg": ""}
	var item := str(pack[index]["item"])
	var price := sell_price(item)
	if price <= 0:
		return {"ok": false, "msg": "Questo non lo compra nessuno."}
	pack.remove_at(index)
	Pack.sync(inv)
	inv["gold"] = int(inv["gold"]) + price
	return {"ok": true, "msg": ["Vendi %s per %d monete.", "~" + str(GOODS[item]["name"]), price]}


static func _empty(pile: Dictionary) -> bool:
	return int(pile["gold"]) <= 0 and int(pile["potions"]) <= 0 and int(pile.get("forza", 0)) <= 0 \
		and int(pile.get("vigore", 0)) <= 0 and int(pile["chest"]) <= 0 and (pile.get("gear", []) as Array).is_empty() \
		and (pile["stones"] as Array).is_empty()


## A knight whose peer left in the middle of a fight: the fight ends against him.
func forfeit(pid: int) -> int:
	for fid: int in _fights:
		if (_fights[fid]["players"] as Array).has(pid):
			return fid
	return 0


# --- What clients may see ----------------------------------------------------------

## Public: positions and states of everybody (not what they carry).
func public_players() -> Array:
	var out: Array = []
	for p: Dictionary in players.values():
		out.append([p["id"], (p["pos"] as Vector2).x, (p["pos"] as Vector2).y, int(p["state"]),
			p["color"], is_protected(p) and int(p["state"]) == PState.FREE, bool(p["inv"].get("horse", false))])
	return out


## Public: lairs that still exist, with their monster and whether they were already raided.
func public_lairs() -> Array:
	var out: Array = []
	for l: Dictionary in lairs:
		if bool(l.get("gone", false)):
			continue
		out.append({"id": l["id"], "pos": l["pos"], "zone": l["zone"], "monster": l["monster"],
			"level": l["level"], "raided": l["raided"], "busy": l["busy"], "shut_for": shut_for(l)})
	return out


func private_state(pid: int) -> Dictionary:
	var p: Dictionary = players.get(pid, {})
	if p.is_empty():
		return {}
	var shop := shop_at(p["pos"]) if int(p["state"]) == PState.FREE else -1
	var st := {"inv": (p["inv"] as Dictionary).duplicate(true), "state": int(p["state"]),
		"buffs": (p["buffs"] as Dictionary).duplicate(), "rumours": (p["rumours"] as Dictionary).duplicate(true),
		"protect": maxf(0.0, float(p["protect_until"]) - time), "respawn": maxf(0.0, float(p["respawn_at"]) - time),
		"budget": loot_budget(p), "room": int(p.get("room", -1)), "home": int(p["home"]),
		"weather": public_weather(), "weather_hits": not weather_hits(p).is_empty(),
		"lives": int(p.get("lives", lives_max)), "lives_max": lives_max}
	if shop >= 0:
		var info := shop_info(shop)
		info["room_price"] = room_price(p, shop)
		info["rumour_done"] = (p["rumour_shops"] as Array).has(shop)
		st["shop"] = info
	return st


## Public: abandoned horses on the map.
func public_horses() -> Array:
	return horses.map(func(h: Dictionary) -> Dictionary: return {"id": h["id"], "pos": h["pos"]})

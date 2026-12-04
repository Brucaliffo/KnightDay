extends RefCounted
## The itch.io demo: the export preset "Windows Demo" (custom feature "demo"), or `--demo` on the
## command line to try it from the editor.
##
## One zone open (the Ruins, starting from their castle), the other three visible on the map but
## shut. Once the knight holds the Seal of the Ruins, a knight waits, standing still, in the Ruins'
## corner by the Observatory: beat him and the demo is over (end screen with the Steam page).
## Playing alone only; games are saved as usual and carry on in the full game (the waiting knight
## is dropped there: scripts/world.gd start_server).

const ZONE := "rovine"
const HOME := 1                              # WorldSim.CASTLES / ZONES index of the Ruins
const BOSS_NAME := "Ser Tancredi"
const BOSS_POS := Vector2(4900, 2650)        # the Ruins' south-west corner, a little short of the Observatory
const BORDER := 60.0                         # how close to the shut zones a knight may walk
## The Steam store page, for the "wishlist" buttons ("" hides them until the page exists).
const STEAM_URL := ""


static func on() -> bool:
	return OS.has_feature("demo") or OS.get_cmdline_user_args().has("--demo")

extends RefCounted
## Keyboard schemes, chosen in Opzioni ("mano"): right-handed (default) or left-handed. The pad is
## the same for both. Applied at start and whenever the option changes.
##
##   (both)    left / right turn the knight in a fight; with Shift held (L2 on the pad) he steps
##             back without turning.
##   destra    WASD (or arrows) to move, the right hand on J K L I: J blow, K guard, L dodge, I pack,
##             E interact.
##   sinistra  the arrows to move with the right hand, the left hand on E S D F: F blow, D guard,
##             S dodge, E pack, R interact (Enter too, by the arrows).
##
## Every action keeps its pad buttons; only the keys change. The help lines on screen ask key()
## for the key to show, so they follow the scheme.

const HANDS := {"destra": "Destrorso", "sinistra": "Mancino"}
## What each scheme puts under the hands, shown under the choice in Opzioni.
const HAND_NOTES := {
	"destra": "WASD muovi, Shift + A/D arretra, J colpo, K para, L schiva, I zaino, E interagisci. Il pad non cambia.",
	"sinistra": "Frecce muovi, Shift + frecce arretra, F colpo, D para, S schiva, E zaino, R interagisci. Il pad non cambia.",
}
## The control charts (tools/comandi_prompts.py): assets/ui/comandi/<name>.png, <name>_en.png in English.
const CHARTS := "res://assets/ui/comandi/"


## A chart in the current language: Italian for Italian, English for any other.
static func chart(name: String) -> String:
	var en := TranslationServer.get_locale().substr(0, 2) != "it"
	return CHARTS + name + ("_en" if en else "") + ".png"

const SCHEMES := {
	"destra": {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "retreat": [KEY_SHIFT],
		"attack": [KEY_J, KEY_Z], "block": [KEY_K, KEY_X], "dodge": [KEY_L, KEY_SPACE],
		"interact": [KEY_E, KEY_ENTER], "inventory": [KEY_I, KEY_TAB], "pack_use": [KEY_J],
		"diary": [KEY_N], "pack_sell": [KEY_V], "menu": [KEY_ESCAPE],
	},
	"sinistra": {
		"move_left": [KEY_LEFT], "move_right": [KEY_RIGHT],
		"move_up": [KEY_UP], "move_down": [KEY_DOWN], "retreat": [KEY_SHIFT],
		"attack": [KEY_F], "block": [KEY_D], "dodge": [KEY_S, KEY_SPACE],
		"interact": [KEY_R, KEY_ENTER], "inventory": [KEY_E, KEY_TAB], "pack_use": [KEY_F],
		"diary": [KEY_N], "pack_sell": [KEY_V], "menu": [KEY_ESCAPE],
	},
}

static var hand := "destra"
## The last input came from a pad (game.gd calls note() on every input): the prompts then show its
## button instead of the key. pad_kind: "ps" (Cross, Circle...) or "xbox" (A, B...), from its name.
static var pad := false
static var pad_kind := "xbox"
## Each action's pad button (main.gd _setup_input_map): what the prompts draw.
const PAD_BUTTONS := {"interact": JOY_BUTTON_A, "inventory": JOY_BUTTON_Y, "dodge": JOY_BUTTON_A,
	"pack_use": JOY_BUTTON_X, "bash": JOY_BUTTON_B}


static func note(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.3):
		pad = true
		var n := Input.get_joy_name(e.device).to_lower()
		pad_kind = "ps" if ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"].any(
			func(w: String) -> bool: return n.contains(w)) else "xbox"
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false


## Puts the keys of scheme `h` on the actions (which must already exist), leaving pad events alone.
static func apply(h: String) -> void:
	hand = h if SCHEMES.has(h) else "destra"
	var scheme: Dictionary = SCHEMES[hand]
	for action: String in scheme:
		if not InputMap.has_action(action):
			continue
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey:
				InputMap.action_erase_event(action, ev)
		for k: Key in scheme[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


## The key shown for an action in the help lines ("J", "F", "Frecce"...), in the current language.
static func key(action: String) -> String:
	if action == "move":
		return "WASD" if hand == "destra" else String(TranslationServer.translate("Frecce"))
	var keys: Array = (SCHEMES[hand] as Dictionary).get(action, [])
	return OS.get_keycode_string(keys[0]) if not keys.is_empty() else ""


## Each action's name on the pad, for help lines written as text (the lesson's hints):
## PlayStation symbols as the loot screen writes them, Xbox letters.
const PAD_NAMES := {
	"ps": {"attack": "R1", "block": "L1", "dodge": "✕", "thrust": "■", "bash": "●", "retreat": "L2",
		"move": "Levetta sinistra", "interact": "✕", "inventory": "▲"},
	"xbox": {"attack": "RB", "block": "LB", "dodge": "A", "thrust": "X", "bash": "B", "retreat": "LT",
		"move": "Levetta sinistra", "interact": "A", "inventory": "Y"},
}


## A help line with {attack}, {block}, {dodge}, {move}, {retreat}, {thrust}, {bash}... filled in for
## what the player plays with now: the pad's buttons if the pad was used last, else the keys.
static func prompt(text: String) -> String:
	var out := text
	for a: String in ["move", "attack", "block", "dodge", "retreat", "thrust", "bash", "interact", "inventory"]:
		var name := String(TranslationServer.translate(PAD_NAMES[pad_kind].get(a, ""))) if pad else key(a)
		out = out.replace("{%s}" % a, name)
	# {sides}: only left / right (stepping back without turning): A / D, the side arrows, the stick.
	var sides := "A / D" if hand == "destra" else "← / →"
	out = out.replace("{sides}", String(TranslationServer.translate(PAD_NAMES[pad_kind]["move"])) if pad else sides)
	return out


## A help line with {move}, {attack}, {block}, {dodge}, {interact}, {inventory} filled in.
static func fill(text: String) -> String:
	var out := text
	for a: String in ["move", "attack", "block", "dodge", "interact", "inventory", "pack_use"]:
		out = out.replace("{%s}" % a, key(a))
	return out

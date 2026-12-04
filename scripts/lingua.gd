extends RefCounted
## The game's languages. Italian is the source: every text is written in Italian in the code and is
## its own key; assets/lingue/<code>.json maps it to another language ({"testo italiano": "text"}).
## Rebuild the list of texts with `python3 -I tools/testi.py .` (it keeps the translations already done).
##
## - A Label, Button or CheckBox whose text is a key translates itself, and changes at once when the
##   language changes.
## - A text built with % (or joined) goes through tr() before the %: tr("Connessione a %s...") % a.
##   From a static function, Lingua.t(). Text drawn by hand (draw_string) the same, and its node
##   redraws on NOTIFICATION_TRANSLATION_CHANGED.
## - A missing translation shows the Italian.
## - Over the network only the Italian keys travel: each player reads them in their own language.

const DIR := "res://assets/lingue/"
const LANGS := {"it": "Italiano", "en": "English"}   # code -> its own name, as shown in the options
const AUTO := ""                                      # the setting's default: the system's language

static var _loaded := false


## Loads every language's table once (the JSON files are exported: export_presets.cfg).
static func setup() -> void:
	if _loaded:
		return
	_loaded = true
	for code: String in LANGS:
		if code == "it":
			continue
		var f := FileAccess.open(DIR + code + ".json", FileAccess.READ)
		if f == null:
			continue
		var data = JSON.parse_string(f.get_as_text())
		if not data is Dictionary:
			push_warning("lingua: %s%s.json is not a JSON object" % [DIR, code])
			continue
		var t := Translation.new()
		t.locale = code
		for key: String in data:
			var text := str(data[key])
			if not text.is_empty():
				t.add_message(key, text)
		TranslationServer.add_translation(t)


## The language a setting means: its own code, or for AUTO the system's (English if we lack it).
## Without a screen (server, tests) always Italian, the language of the code.
static func resolve(code: String) -> String:
	if LANGS.has(code):
		return code
	if DisplayServer.get_name() == "headless":
		return "it"
	var system := OS.get_locale_language()
	return system if LANGS.has(system) else "en"


static func apply(code: String) -> void:
	setup()
	var locale := resolve(code)
	if TranslationServer.get_locale() != locale:
		TranslationServer.set_locale(locale)


static func current() -> String:
	return TranslationServer.get_locale().substr(0, 2)


## A fighter's name as the server sends it: a knight's own name stays, a monster's is translated,
## with its level: "Lupo mannaro (liv. 2)" -> "Werewolf (lvl 2)".
static func fighter(n: String) -> String:
	var at := n.find(" (liv. ")
	if at < 0:
		return t(n)
	var level := n.substr(at + 7).trim_suffix(")")
	return t("%s (liv. %s)") % [t(n.substr(0, at)), level]


## A message as the server sends it (scripts/world.gd _tell): a text, or [text, args...], written here in
## this player's language. Each text arg is translated too (an item, a monster, a hand of dice: Italian
## keys); one starting with "~" is also lowercased (a name in the middle of a sentence); an arg that is
## itself an array is a message of its own; ["&list", a, b...] is a, b... joined by commas.
static func say(m: Variant) -> String:
	if m is Array:
		var a: Array = m
		if a.is_empty():
			return ""
		if str(a[0]) == "&list":
			return ", ".join(a.slice(1).map(func(x: Variant) -> String: return say(x)))
		var args := []
		for x: Variant in a.slice(1):
			if x is String and (x as String).begins_with("~"):
				args.append(t((x as String).substr(1)).to_lower())
			elif x is String or x is Array:
				args.append(say(x))
			else:
				args.append(x)
		return t(str(a[0])) % args
	return t(str(m))


## tr() for static functions.
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))

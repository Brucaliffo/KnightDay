extends SceneTree
## The languages (scripts/lingua.gd), headless:  godot --headless --path . -s tests/test_lingua.gd

const Lingua = preload("res://scripts/lingua.gd")

var _fails := 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


## The %s, %d, %02d... of a text, in order: a translation must keep them, or the % fails in game.
func _formats(text: String) -> Array:
	var out := []
	var re := RegEx.create_from_string("%[-+0#]*\\d*(?:\\.\\d+)?[sdfxXc%]")
	for m in re.search_all(text):
		out.append(m.get_string())
	return out


func _init() -> void:
	_check(Lingua.resolve(Lingua.AUTO) == "it", "without a screen the automatic language is Italian")
	_check(Lingua.resolve("en") == "en" and Lingua.resolve("xx") == "it", "a known code stays, an unknown one falls back")
	Lingua.apply("en")
	_check(Lingua.current() == "en", "English is set")
	_check(Lingua.t("Opzioni") == "Options", "a menu text is translated")
	_check(Lingua.t("Testo che non esiste") == "Testo che non esiste", "a missing text stays in Italian")
	var l := Label.new()
	l.text = "Opzioni"
	root.add_child(l)
	_check(l.tr(l.text) == "Options", "a Label's key translates")
	Lingua.apply("it")
	_check(Lingua.t("Opzioni") == "Opzioni", "back to Italian")

	for code: String in Lingua.LANGS:
		if code == "it":
			continue
		var f := FileAccess.open(Lingua.DIR + code + ".json", FileAccess.READ)
		_check(f != null, "%s.json exists" % code)
		if f == null:
			continue
		var data = JSON.parse_string(f.get_as_text())
		_check(data is Dictionary, "%s.json is a JSON object" % code)
		var bad := []
		for key: String in data:
			var text := str(data[key])
			if not text.is_empty() and _formats(key) != _formats(text):
				bad.append(key)
		_check(bad.is_empty(), "%s: every translation keeps the %%s and %%d of its text %s" % [code, bad])
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)

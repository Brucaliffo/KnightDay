extends SceneTree
## The loot screen's choice logic, headless:  godot --headless --path . -s tests/test_loot_screen.gd

const LootScreen = preload("res://scripts/loot_screen.gd")
const Pack = preload("res://scripts/pack.gd")

var _fails := 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func _find(ls: LootScreen, item: String) -> int:
	for i in ls._tokens.size():
		if ls._tokens[i]["item"] == item and not ls._tokens[i]["taken"]:
			return i
	return -1


func _init() -> void:
	var ls := LootScreen.new()
	root.add_child(ls)
	var pile := {"stones": ["monti", "palude"], "chest": 1, "potions": 2, "forza": 1, "vigore": 0, "gold": 37,
		"gear": ["piastre", "spadone"]}
	var inv := {"gold": 40, "chest": 0, "stones": ["palude"], "armour": "", "weapon": "spada", "shield": "scudo",
		"pack": [{"item": "cura", "x": 0, "y": 0}, {"item": "cura", "x": 1, "y": 3}, {"item": "maglia", "x": 2, "y": 0},
			{"item": "scudo_ferro", "x": 2, "y": 2}]}
	Pack.sync(inv)
	ls.open({"budget": 250, "has_chest": false, "until": 30.0, "source": {"lair": 0}, "pile": pile}, inv, "t")
	var toks: Array = ls._tokens
	_check(toks.size() == 2 + 1 + 2 + 3 + 4, "every piece on its own, gold in 4 heaps")
	ls._toggle(1)
	_check(not toks[1]["taken"], "a Seal I already have is refused")
	ls._toggle(0)
	_check(ls.used() == 100, "Seal: 100 points")
	# My pack: potions at 0,0 and 1,3, mail 2x2 at 2,0, iron shield 2x2 at 2,2. Free: 1,0, 0,3 and the 2x2 at 0,1.
	var sp := _find(ls, "spadone")
	ls._take(sp)
	_check(not toks[sp]["taken"], "a 1x4 greatsword does not fit in this pack")
	var pi := _find(ls, "piastre")
	ls._take(pi, Vector2i(1, 1))
	_check(not toks[pi]["taken"], "a 2x2 does not fit where it would overlap")
	ls._take(pi, Vector2i(0, 1))
	_check(toks[pi]["taken"] and int(toks[pi]["x"]) == 0 and int(toks[pi]["y"]) == 1 and ls.used() == 150, "the plate armour goes where I dropped it (50 points)")
	var c1 := _find(ls, "cura")
	ls._take(c1)
	_check(toks[c1]["taken"] and int(toks[c1]["x"]) == 1 and int(toks[c1]["y"]) == 0, "a potion goes in the first free place")
	var w: Dictionary = ls.want()
	_check(w["stones"] == ["monti"] and (w["items"] as Array).size() == 2, "the choice sent to the server")
	_check((w["items"] as Array).any(func(e: Dictionary) -> bool: return e["item"] == "piastre" and int(e["x"]) == 0 and int(e["y"]) == 1), "with where each thing goes")
	ls._toggle(pi)
	_check(not toks[pi]["taken"] and ls.used() == 125, "putting it back frees the points and the place")
	# Gold: all of it fits in what is left of the purse.
	ls._toggle(2)   # chest, 50 -> 175
	for n in 9:
		for i in ls._tokens.size():
			if ls._tokens[i]["kind"] == "gold" and not ls._tokens[i]["taken"]:
				ls._toggle(i)
				break
	var total := 0
	for t: Dictionary in ls._tokens:
		if t["kind"] == "gold":
			total += int(t["n"])
	_check(total == 37, "no gold lost in the heaps (%d)" % total)
	_check(int(ls.want()["gold"]) == 37 and ls.used() == 212, "all the gold fits in a 250 purse (%d used)" % ls.used())
	_pad_pack()
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)


## The pack with a pad: the cursor walks the grid and the worn slots; Square asks first.
func _pad_pack() -> void:
	var ls := LootScreen.new()
	ls.open_pack({"armour": "cuoio", "weapon": "spada", "shield": "scudo", "gold": 10, "stones": [],
		"pack": [{"item": "cura", "x": 0, "y": 0}, {"item": "ascia", "x": 3, "y": 0}]})
	ls._pad = true
	_check(ls._at_cursor()["item"] == "cura", "the cursor starts on the first place of the pack")
	ls._ask_about_cursor()
	_check(ls._ask.get("method", "") == "drink_potion" and ls._ask["args"] == ["cura"], "Square on a potion: drink it? (asks first)")
	ls._ask = {}
	ls._move_cursor(Vector2i.RIGHT)
	ls._move_cursor(Vector2i.RIGHT)
	ls._move_cursor(Vector2i.RIGHT)
	ls._move_cursor(Vector2i.DOWN)
	_check(ls._at_cursor()["item"] == "ascia", "a 1x3 axe is found from any of its places")
	ls._ask_about_cursor()
	_check(ls._ask.get("method", "") == "pack_equip" and ls._ask["args"] == [1], "Square on gear in the pack: put it on?")
	ls._ask = {}
	for i in 4:
		ls._move_cursor(Vector2i.LEFT)
	_check(ls._cur_worn == "shield", "left of the grid: the worn slots (the shield first)")
	ls._move_cursor(Vector2i.DOWN)
	_check(ls._cur_worn == "ring2", "down from the shield: the second ring")
	ls._move_cursor(Vector2i.UP)
	_check(ls._cur_worn == "shield", "and up again")
	for i in 5:
		ls._move_cursor(Vector2i.LEFT)
	_check(ls._cur_worn == "armour", "and it stops at the armour")
	ls._ask_about_cursor()
	_check(ls._ask.get("method", "") == "pack_unequip" and ls._ask["args"][0] == "armour", "Square on what you wear: take it off?")
	ls._ask = {}
	for i in 5:
		ls._move_cursor(Vector2i.RIGHT)
	_check(ls._cur_worn == "" and ls._cur.x == 0, "right of the shield: back in the grid")
	ls._cur = Vector2i(1, 2)
	ls._ask_about_cursor()
	_check(ls._ask.is_empty(), "an empty place: nothing to ask")
	ls.free()

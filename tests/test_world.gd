extends SceneTree
## Map rules, headless:  godot --headless --path . -s tests/test_world.gd

const Lingua = preload("res://scripts/lingua.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const World = preload("res://scripts/world.gd")
const Pack = preload("res://scripts/pack.gd")
const Monsters = preload("res://scripts/monsters.gd")
const MapBot = preload("res://scripts/map_bot.gd")
const Saves = preload("res://scripts/saves.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const Controls = preload("res://scripts/controls.gd")
const Lezione = preload("res://scripts/lezione.gd")
const CastellanoTesti = preload("res://scripts/castellano_testi.gd")

var _fails := 0


func _init() -> void:
	_generation()
	_moving()
	_blood_bond()
	_weather()
	_dragon()
	_epics()
	_tavern_lore()
	_safe_places()
	_duel_and_loot()
	_bots_hunt()
	_lair_win_and_loot()
	_lair_loss()
	_chest_budget()
	_victory()
	_backgrounds()
	_outposts()
	_buying()
	_tavern()
	_horse()
	_hardcore()
	_horse_after_respawn()
	_potions_in_fights()
	_pack_and_gear()
	_selling_and_diary()
	_shooting_kit()
	_seats()
	_random_castle()
	_rooms()
	_bot_plays()
	_save_and_resume()
	_castellano()
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func _run(w: WorldSim, seconds: float) -> Array:
	var ev: Array = []
	var t := 0.0
	while t < seconds:
		ev.append_array(w.step(1.0 / 30.0))
		t += 1.0 / 30.0
	return ev


func _generation() -> void:
	print("generation")
	var w := WorldSim.new(7)
	_check(w.lairs.size() == WorldSim.LAIRS_PER_ZONE * 4, "%d lairs" % w.lairs.size())
	var stones := {}
	for l: Dictionary in w.lairs:
		for z in l["loot"]["stones"]:
			stones[z] = int(stones.get(z, 0)) + 1
			_check(z == l["zone"], "Seal of %s lies in its own zone" % z)
	_check(stones.size() == 4 and stones.values().all(func(n: int) -> bool: return n == 1), "exactly one Seal per zone")
	_check(w.lairs.all(func(l: Dictionary) -> bool: return not w.is_safe(l["pos"])), "no lair inside a safe place")
	var w2 := WorldSim.new(7)
	_check(w2.lairs[5]["pos"] == w.lairs[5]["pos"], "same seed, same map")


func _moving() -> void:
	print("moving")
	var w := WorldSim.new(1)
	var p := w.add_player(10, "A")
	p["home"] = 0   # the Palude house, at its castle (the seed would pick any)
	p["pos"] = WorldSim.CASTLES[0]
	var start: Vector2 = p["pos"]
	w.set_input(10, Vector2(1, 0), 0)
	_run(w, 1.0)
	_check(absf((p["pos"] as Vector2).x - start.x - WorldSim.SPEED * WorldSim.BOND_SPEED) < 8.0,
		"walks SPEED units per second, 10% more on his house's land")
	w.set_input(10, Vector2(-1, -1), 0)
	_run(w, 10.0)
	_check(p["pos"] == Vector2.ZERO, "stays on the map")
	p["inv"]["stones"] = ["palude", "rovine"]
	p["pos"] = Vector2(3000, 3000)
	w.set_input(10, Vector2(1, 0), 0)
	_run(w, 1.0)
	_check((p["pos"] as Vector2).x - 3000.0 < WorldSim.SPEED * 0.9, "carrying Seals slows you down")
	# A lair's trunk is solid: walking up into it from the front stops at the entrance.
	p["inv"]["stones"] = []
	var l: Dictionary = w.lairs[0]
	p["pos"] = (l["pos"] as Vector2) + Vector2(0, 150)
	w.set_input(10, Vector2(0, -1), 0)
	_run(w, 2.0)
	var stop: Vector2 = p["pos"]
	_check(stop.y > (l["pos"] as Vector2).y - 6.0 and stop.y < (l["pos"] as Vector2).y + 10.0, "stops at the lair's entrance, not in its trunk")
	_check(w.lair_near(p) == int(l["id"]), "and can go in from there")


## Blood bond: in his house's region a knight walks faster on the map; a fight that starts
## there gives him more life and damage; elsewhere nothing.
func _blood_bond() -> void:
	print("blood bond")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	var home := int(a["home"])
	var zone: String = WorldSim.ZONES[home]
	var mid := WorldSim.zone_rect(zone).get_center()
	var away: String = WorldSim.ZONES[(home + 1) % 4]
	var far := WorldSim.zone_rect(away).get_center()
	_check(w.shop_info(WorldSim.CASTLE_SHOP + home)["name"] == "Castello " + WorldSim.HOUSES[home], "the castle bears its house's name")
	var walk := func(at: Vector2) -> float:
		a["pos"] = at
		a["protect_until"] = 0.0
		w.set_input(10, Vector2(1, 0), 0)
		w.step(0.5)
		w.set_input(10, Vector2.ZERO, 0)
		return (a["pos"] as Vector2).x - at.x
	var here: float = walk.call(mid)
	var there: float = walk.call(far)
	_check(absf(here / there - WorldSim.BOND_SPEED) < 0.01, "10%% faster on his own land (%.1f vs %.1f)" % [here, there])
	var l: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return x["zone"] == zone and int(x["level"]) == 1)[0]
	var m: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return x["zone"] == away and int(x["level"]) == 1)[0]
	var entry := func(lair: Dictionary) -> Dictionary:
		a["state"] = WorldSim.PState.FREE
		a["pos"] = lair["pos"]
		var ev: Dictionary = w._start_lair_fight(a, lair)
		var e: Dictionary = w.fight_entries(int(ev["fight"]))[0]
		w.end_fight(int(ev["fight"]), 10)
		w.finish_loot(10, {})
		return e
	var e1: Dictionary = entry.call(l)
	var e2: Dictionary = entry.call(m)
	_check(absf(float(e1["max_hp"]) / float(e2["max_hp"]) - WorldSim.BOND_HP) < 0.001 and bool(e1.get("bond", false))
		and not e2.has("bond"), "more life in a lair of his own land")
	_check(absf(float(e1["power"]) / float(e2["power"]) - WorldSim.BOND_POWER) < 0.001, "and more damage")


## Weather: foretold, breaks over one land, ends; slows and weakens everyone but that land's house.
## The Red Dragon: heard DRAGON_WARN s before it comes over the edge, it crosses the map; who is
## under its shadow outside a castle is taken into a fight, who is in a safe place is not; it is
## saved with the game; its hoard always holds a ring; beating it adds 1 or 2 epic pieces and opens the hoard
## (a bigger budget) and tells where a Seal lies; losing to it costs half the gold and one thing.
func _dragon() -> void:
	print("dragon")
	var w := WorldSim.new(9)
	_check(w.dragon.is_empty() and w.dragon_next >= WorldSim.DRAGON_FIRST.x and w.dragon_next <= WorldSim.DRAGON_FIRST.y,
		"no dragon at first, the first within %d-%d s" % [WorldSim.DRAGON_FIRST.x, WorldSim.DRAGON_FIRST.y])
	var gear: Array = w.dragon_hoard["gear"]
	_check(not gear.any(func(g: String) -> bool: return WorldSim.is_epic(g)) and gear.any(func(g: String) -> bool: return WorldSim.RINGS.has(g)),
		"its hoard holds a ring, no epic piece until it is beaten: %s" % [gear])
	var a := w.add_player(10, "A")
	var safe := w.add_player(11, "B")
	a["protect_until"] = 0.0
	safe["protect_until"] = 0.0
	var open := Vector2.ZERO   # a spot in the open, far from castles, towns and outposts
	var rect := WorldSim.zone_rect("foresta")
	for i in 400:
		var q := rect.position + rect.size * Vector2(0.15 + 0.7 * fmod(i * 0.618, 1.0), 0.15 + 0.7 * fmod(i * 0.382, 1.0))
		var clear := true
		for r in 8:
			if w.is_safe(q + Vector2.from_angle(r * TAU / 8.0) * (WorldSim.DRAGON_REACH + 60.0)):
				clear = false
		if not w.is_safe(q) and clear:
			open = q
			break
	a["pos"] = open
	safe["pos"] = WorldSim.CASTLES[0]
	_check(not w.is_safe(open) and w.is_safe(safe["pos"]), "one out in the open, one in his castle")
	w.dragon_next = w.time + 0.5
	var ev := _run(w, 1.0)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "dragon_coming") and not bool(w.public_dragon()["on"]),
		"heard first, not yet in sight")
	ev = _run(w, WorldSim.DRAGON_WARN)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "dragon_start"), "over the edge %d s later" % WorldSim.DRAGON_WARN)
	var back = WorldSim.from_save(w.save_data())
	_check(not back.dragon.is_empty() and back.dragon_pos().distance_to(w.dragon_pos()) < 1.0
		and (back.dragon_hoard["gear"] as Array) == gear, "saved with the game: where it flies and its hoard")
	# Straight over both of them.
	w.force_dragon(0.0, open)
	w.step(0.01)
	var strike: Array = []
	for i in int(30.0 * 30.0):
		ev = w.step(1.0 / 30.0)
		safe["pos"] = w.dragon_pos()   # the shadow over the castle too: still nothing
		if not w.is_safe(safe["pos"]):
			safe["pos"] = WorldSim.CASTLES[0]
		strike = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start" and e.get("kind", "") == "drago")
		if not strike.is_empty():
			break
	_check(strike.size() == 1 and (strike[0]["players"] as Array) == [10], "the knight under its shadow is taken, the one in his castle is not")
	_check(w.dragon.is_empty() and w.public_dragon().is_empty(), "it comes down to fight: gone from the sky")
	var fid := int(strike[0]["fight"]) if not strike.is_empty() else 0
	var entries := w.fight_entries(fid)
	var foe: Array = entries.filter(func(e: Dictionary) -> bool: return str(e.get("kind", "")) == "drago")
	_check(foe.size() == 1 and int(foe[0]["level"]) == 4, "it fights as the deepest monster")
	var me: Array = entries.filter(func(e: Dictionary) -> bool: return int(e["id"]) == 10)
	_check(me.size() == 1 and float(me[0].get("fire", 0.0)) == 1.0, "his plain armour does not stop its fire")
	# He loses: half his gold and one thing of his pack.
	a["inv"]["gold"] = 80
	for e: Dictionary in Pack.items(a["inv"]):
		Pack.remove(a["inv"], str(e["item"]))
	var thing: String = Pack.POTIONS[0]
	Pack.add(a["inv"], thing)
	var hoard_gold := int(w.dragon_hoard["gold"])
	ev = w.end_fight(fid, -998)
	var won: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "dragon_won")
	_check(won.size() == 1 and int(won[0]["gold"]) == 40 and int(a["inv"]["gold"]) == 40 and int(w.dragon_hoard["gold"]) == hoard_gold + 40,
		"half his gold goes to its hoard")
	_check(not won.is_empty() and str(won[0]["item"]) == thing and Pack.items(a["inv"]).is_empty(), "and the one thing in his pack")
	_check(not w.dragon_busy and w.dragon_next > w.time, "it flies again later")
	# Another knight beats it: the hoard is his to loot, with a bigger budget, and a Seal is told.
	var c := w.add_player(12, "C")
	c["protect_until"] = 0.0
	c["pos"] = open
	w.force_dragon(0.0, open)
	ev = _run(w, 30.0)
	strike = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start" and e.get("kind", "") == "drago")
	_check(strike.size() == 1, "it takes the next one under it")
	if strike.is_empty():
		return
	ev = w.end_fight(int(strike[0]["fight"]), 12)
	var beaten: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "dragon_beaten")
	_check(beaten.size() == 1 and str(beaten[0]["seal"]) != "" and int(c["rumours"][beaten[0]["seal"]]["level"]) == 3,
		"beaten, it tells where a Seal lies")
	_check(int(c["state"]) == WorldSim.PState.LOOT and w.loot_budget(c) == WorldSim.budget(c["inv"]) + WorldSim.DRAGON_BUDGET,
		"its hoard is looted with %d more" % WorldSim.DRAGON_BUDGET)
	var epics: Array = (w.dragon_hoard["gear"] as Array).filter(func(g: String) -> bool: return WorldSim.is_epic(g))
	_check(epics.size() in [1, 2], "beaten, it leaves 1 or 2 epic pieces: %s" % [epics])
	var epic: String = epics[0]
	w.finish_loot(12, {"items": [{"item": epic}]})
	_check(Pack.items(c["inv"]).any(func(e: Dictionary) -> bool: return e["item"] == epic), "he carries off the %s" % epic)
	_check(w.dragon_next >= w.time + WorldSim.DRAGON_GAP_BEATEN - 1.0, "beaten, it keeps away %d s" % WorldSim.DRAGON_GAP_BEATEN)
	_check(WorldSim.fire_resist({"armour": "piastre_rovine", "ring": "anello_brace"}) == 0.25
		and WorldSim.knight_hp({"armour": "piastre_rovine", "ring": "anello_vita"}) == 100.0 + 60.0 + 20.0,
		"the Ruins' armour and the ring of embers quarter its fire; armour and ring of life add their life")
	_check(WorldSim.knight_hp({"ring": "anello_vita", "ring2": "anello_vita"}) == 140.0
		and WorldSim.fire_resist({"ring": "anello_brace", "ring2": "anello_forza"}) == 0.5,
		"two rings worn: their effects add up")
	var rings := {1: 0, 2: 0, 3: 0}
	for i in 600:
		for lv: int in [1, 2, 3]:
			if (w._lair_loot(lv)["gear"] as Array).any(func(g: String) -> bool: return WorldSim.RINGS.has(g)):
				rings[lv] += 1
	_check(rings[1] == 0 and rings[2] == 0 and rings[3] > 80 and rings[3] < 160,
		"a ring only in a level 3 lair, about one time in five (%d of 600)" % rings[3])


## 30 epic pieces, each one only once: 4 in lairs at the start (one per land), more in reopened lairs
## while fewer than EPIC_MAX are about; worth 150 points; a beaten knight's worn gear can be taken.
func _epics() -> void:
	print("epics")
	_check(WorldSim.EPICS.size() == 30 and WorldSim.EPICS.all(func(e: String) -> bool: return WorldSim.GOODS.has(e) and Pack.known(e)),
		"30 epic pieces, all with a name and a place in the pack")
	var w := WorldSim.new(21)
	var placed: Array = []
	var lands := {}
	for l: Dictionary in w.lairs:
		for g: String in l["loot"]["gear"]:
			if WorldSim.is_epic(g):
				placed.append(g)
				lands[l["zone"]] = true
	_check(placed.size() == 4 and lands.size() == 4 and w.free_epics().size() == 26, "4 different epic pieces at the start, one per land: %s" % [placed])
	_check(WorldSim.item_value(placed[0]) == 150 and WorldSim.budget({"chest": 0}) < 150 and WorldSim.budget({"chest": 1}) >= 150,
		"an epic piece is worth 150: only with a chest")
	var l3: Dictionary = w.lairs.filter(func(l: Dictionary) -> bool: return int(l["level"]) == 3 and not (l["loot"]["gear"] as Array).any(func(g: String) -> bool: return WorldSim.is_epic(g)))[0]
	var l1: Dictionary = w.lairs.filter(func(l: Dictionary) -> bool: return int(l["level"]) == 1)[0]
	var got := {3: 0, 1: 0}
	for i in 500:
		for l: Dictionary in [l3, l1]:
			w._restock(l)
			if (l["loot"]["gear"] as Array).any(func(g: String) -> bool: return WorldSim.is_epic(g)):
				got[int(l["level"])] += 1
	_check(got[1] == 0 and got[3] > 25 and got[3] < 80, "a reopened level 3 lair holds a new one about one time in ten (%d of 500), level 1 never" % got[3])
	var free := w.free_epics()
	var others: Array = w.lairs.filter(func(l: Dictionary) -> bool: return l != l3)
	for i in 8:   # 4 + 8 = 12 about: no more
		(others[i]["loot"]["gear"] as Array).append(free[i])
	var more := 0
	for i in 300:
		w._restock(l3)
		if (l3["loot"]["gear"] as Array).any(func(g: String) -> bool: return WorldSim.is_epic(g)):
			more += 1
	_check(more == 0, "with %d about, no new one" % WorldSim.EPIC_MAX)
	var all: Array = []
	for l: Dictionary in w.lairs:
		all.append_array((l["loot"]["gear"] as Array).filter(func(g: String) -> bool: return WorldSim.is_epic(g)))
	var seen := {}
	for e: String in all:
		seen[e] = true
	_check(seen.size() == all.size(), "never the same epic piece twice")
	# A beaten knight: what he wears is in the pile too.
	var loser := {"gold": 0, "chest": 0, "stones": [], "armour": "piastre_monti", "weapon": "spada", "shield": "scudo_monti",
		"ring": "anello_lupo", "ring2": "", "pack": [{"item": "cura", "x": 0, "y": 0}]}
	var view := WorldSim._pile_view(loser)
	_check(view["gear"].has("piastre_monti") and view["gear"].has("scudo_monti") and view["gear"].has("anello_lupo"),
		"a beaten knight's worn gear can be looted: %s" % [view["gear"]])
	_check(WorldSim._pile_take(loser, "scudo_monti") and loser["shield"] == "", "taking it takes it off him")
	var st := WorldSim.gear_stats({"weapon": "spadone_monti", "shield": "scudo_monti"})
	_check(float(st["bash"]) == 2.0 and float(st["bash_stun"]) > 0.0 and st["weapon"] == "spadone",
		"the Mountains' shield: a harder, longer bash; an epic greatsword fights with the greatsword's clips")
	var old := {"gear": ["spada_drago"], "armour": "piastre_drago", "pack": [{"item": "scudo_drago", "x": 0, "y": 0}]}
	WorldSim._rename_epics(old)
	_check(old["gear"] == ["spada_rovine"] and old["armour"] == "piastre_rovine" and old["pack"][0]["item"] == "scudo_rovine",
		"an old save: the dragon's pieces become the Ruins'")


func _weather() -> void:
	print("weather")
	var w := WorldSim.new(5)
	_check(w.weather.is_empty() and w.weather_next >= WorldSim.WEATHER_FIRST.x and w.weather_next <= WorldSim.WEATHER_FIRST.y,
		"a clear sky at first, the first weather within %d-%d s" % [WorldSim.WEATHER_FIRST.x, WorldSim.WEATHER_FIRST.y])
	var a := w.add_player(10, "A")
	var b := w.add_player(11, "B")
	w.weather_next = w.time + 1.0
	var ev := _run(w, 2.0)
	var coming: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "weather_coming")
	_check(coming.size() == 1 and w.weather_zone() == "", "foretold first, not yet on")
	var zone: String = coming[0]["zone"] if not coming.is_empty() else "palude"
	ev = _run(w, WorldSim.WEATHER_WARN)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "weather_start") and w.weather_zone() == zone,
		"it breaks %d s later over the %s" % [WorldSim.WEATHER_WARN, zone])
	var pub := w.public_weather()
	_check(bool(pub["on"]) and float(pub["left"]) >= WorldSim.WEATHER_TIME.x - 1.0, "players see it on and how long it lasts")
	# A native and a stranger, side by side in that land.
	var native := a if WorldSim.ZONES[int(a["home"])] == zone else b
	var stranger := b if native == a else a
	native["home"] = WorldSim.ZONES.find(zone)
	if int(stranger["home"]) == int(native["home"]):
		stranger["home"] = (int(native["home"]) + 1) % 4
	var mid := WorldSim.zone_rect(zone).get_center()
	var elsewhere: Array = WorldSim.ZONES.filter(func(z: String) -> bool: return z != zone and z != WorldSim.ZONES[int(stranger["home"])])
	var away := WorldSim.zone_rect(elsewhere[0]).get_center()
	var walk := func(p: Dictionary, at: Vector2) -> float:
		p["pos"] = at
		p["protect_until"] = 0.0
		w.set_input(int(p["id"]), Vector2(1, 0), int(p["interact_seq"]))
		w.step(0.5)
		w.set_input(int(p["id"]), Vector2.ZERO, int(p["interact_seq"]))
		return (p["pos"] as Vector2).x - at.x
	var slow: float = walk.call(stranger, mid)
	var free: float = walk.call(stranger, away)
	var k := float(WorldSim.WEATHERS[zone]["speed"])
	_check(absf(slow / free - k) < 0.01, "a stranger in the %s goes at x%.2f (%.1f vs %.1f)" % [zone, k, slow, free])
	native["pos"] = mid
	_check(w.weather_hits(native).is_empty() and w.weather_speed(native) == 1.0, "its own house does not mind it")
	# In a fight started there the stranger pays; its own house does not.
	var lair: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return x["zone"] == zone and int(x["level"]) == 1)[0]
	stranger["pos"] = lair["pos"]
	var fe: Dictionary = w._start_lair_fight(stranger, lair)
	var e: Dictionary = w.fight_entries(int(fe["fight"]))[0]
	w.end_fight(int(fe["fight"]), int(stranger["id"]))
	w.finish_loot(int(stranger["id"]), {})
	var hit: Dictionary = WorldSim.WEATHERS[zone]
	_check(e.get("weather", "") == zone and absf(float(e["power"]) - float(e["weapon_power"]) * float(hit.get("power", 1.0))) < 0.001
		and absf(float(e["regen"]) - float(hit.get("regen", 1.0))) < 0.001
		and absf(float(e["slow"]) - WorldSim.gear_stats(stranger["inv"])["slow"] * float(hit.get("slow", 1.0))) < 0.001
		and absf(float(e["max_stamina"]) - Monsters.KNIGHT_STAMINA * float(hit.get("stamina", 1.0))) < 0.001,
		"a stranger's fight there: %s" % hit)
	native["pos"] = lair["pos"]
	native["state"] = WorldSim.PState.FREE
	var lair2: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return x["zone"] == zone and int(x["level"]) == 1 and not bool(x["raided"]))[0]
	native["pos"] = lair2["pos"]
	fe = w._start_lair_fight(native, lair2)
	e = w.fight_entries(int(fe["fight"]))[0]
	w.end_fight(int(fe["fight"]), int(native["id"]))
	w.finish_loot(int(native["id"]), {})
	_check(not e.has("weather") and bool(e.get("bond", false)), "the native fights with his bond and no weather")
	# Snow: ice shoes on a horse beat it.
	w.weather = {"zone": "monti", "start": w.time, "end": w.time + 100.0, "on": true}
	w.weather_last = "monti"
	var rider := {"pos": WorldSim.zone_rect("monti").get_center(), "home": 0, "inv": {"horse": true, "ferri": true}}
	_check(w.weather_speed(rider) == 1.0, "ice shoes on a horse beat the snow")
	rider["inv"]["ferri"] = false
	_check(w.weather_speed(rider) == WorldSim.WEATHERS["monti"]["speed"], "a horse without them does not")
	# It ends, and the next one is a while off, over another land.
	w.weather["end"] = w.time + 0.5
	ev = _run(w, 1.0)
	_check(ev.any(func(e2: Dictionary) -> bool: return e2["type"] == "weather_end") and w.weather.is_empty()
		and w.weather_next - w.time >= WorldSim.WEATHER_GAP.x - 1.0, "it ends; the next comes after a pause")
	w.weather_next = w.time
	ev = _run(w, 0.1)
	_check(not w.weather.is_empty() and str(w.weather["zone"]) != "monti", "never the same land twice running")
	# Saved and resumed with the game.
	var back = WorldSim.from_save(w.save_data())
	_check(back.weather == w.weather and absf(back.weather_next - w.weather_next) < 0.001 and back.weather_last == w.weather_last,
		"the weather is saved with the game")
	# A game saved before a monster was renamed: its lair shows the new name.
	var old: Dictionary = w.save_data()
	var swamp: Array = (old["lairs"] as Array).filter(func(l: Dictionary) -> bool:
		return l["zone"] == "palude" and int(l["level"]) == 1)
	if not swamp.is_empty():
		swamp[0]["monster"] = "Strega delle torbe"
		var renamed = WorldSim.from_save(old)
		var re_lair: Dictionary = renamed.lairs.filter(func(l: Dictionary) -> bool: return l["id"] == swamp[0]["id"])[0]
		_check(re_lair["monster"] == WorldSim.MONSTERS["palude"][0], "an old save shows the lair's new monster")
	# In the demo only over the open land, time after time; a save's weather elsewhere is dropped.
	var d := WorldSim.new(6)
	d.demo = true
	for i in 3:
		d.weather = {}
		d.weather_next = d.time
		_run(d, 1.0)
		_check(not d.weather.is_empty() and d.weather["zone"] == WorldSim.DEMO_ZONE, "in the demo the weather comes to the Ruins only")
	d.force_weather("palude")
	_run(d, 1.0)
	_check(d.weather.is_empty() or d.weather["zone"] == WorldSim.DEMO_ZONE, "in the demo no weather over a shut land")
	# ...and it hits the Ruins' own house too, which is the only one played in the demo.
	var dp := d.add_player(1, "Io", false, 0)
	d.force_weather(WorldSim.DEMO_ZONE, 0.0)
	_run(d, 0.5)
	dp["pos"] = WorldSim.demo_rect().get_center()
	_check(not d.weather_hits(dp).is_empty(), "in the demo the storm slows the De' Ferrai on their own land")
	d.demo = false
	_check(d.weather_hits(dp).is_empty(), "out of the demo their own land spares them")


## The Keeper's Judgement: the order of the hands, Keepers as wild Seals, the curse.
func _judgement() -> void:
	print("judgement")
	const E := 0
	const V := 1
	const M := 2
	const D := 3
	const K := 4
	const X := 5
	var sc := func(d: Array) -> int: return WorldSim.dice_score(d)
	var order := [[K, K, K], [D, D, D], [V, V, K], [E, K, K], [D, D, X], [V, K, M], [D, M, V], [D, M, X], [E, V, X], [X, X, D], [X, X, K]]
	var names := ["Giudizio Supremo", "Tris di Dominio", "Tris di Vita", "Tris di Eternità", "Coppia di Dominio",
		"Coppia di Memoria", "Mano comune", "Mano comune", "Mano comune", "Maledizione", "Maledizione"]
	for i in order.size():
		_check(Lingua.say(WorldSim.hand_name(sc.call(order[i]))) == names[i], "%s is %s" % [str(order[i]), names[i]])
		if i > 0:
			_check(sc.call(order[i - 1]) >= sc.call(order[i]), "%s not below %s" % [str(order[i - 1]), str(order[i])])
	_check(sc.call([V, V, K]) > sc.call([E, E, E]), "a tris of Vita beats a tris of Eternità")
	_check(sc.call([X, X, D]) == sc.call([X, X, X]), "two curses tie")
	_check(sc.call([E, M, V]) > sc.call([X, X, K]), "any uncursed hand beats a curse")
	_check(sc.call([D, D, X]) > sc.call([D, M, V]), "a pair with one Death still wins")
	_check(sc.call([M, M, D]) > sc.call([M, M, V]), "equal pairs: the third die decides")
	_check(WorldSim.keeper_choice([D, D, D]) == [true, true, true], "the innkeeper keeps a tris")
	var k: Array = WorldSim.keeper_choice([X, X, E])
	_check(not (k[0] and k[1]), "and throws away a curse")


## Every tavern tells a piece of the lore: the same for everyone, a new one every LORE_PERIOD.
func _tavern_lore() -> void:
	print("tavern lore")
	var lines: Array = WorldSim.OsteLore.LINES
	_check(lines.size() >= 300, "%d lines of lore" % lines.size())
	var seen := {}
	var longest := 0
	for l: String in lines:
		seen[l] = true
		longest = maxi(longest, l.length())
	_check(seen.size() == lines.size(), "no line told twice")
	_check(longest <= 180, "every line fits the speech bubble (longest %d)" % longest)
	var w := WorldSim.new(4)
	var castle := WorldSim.CASTLE_SHOP + 2
	var now := str(w.shop_info(castle)["lore"])
	_check(lines.has(now) and str(w.shop_info(castle)["lore"]) == now, "a castle's innkeeper tells a line of the lore")
	_check(not str(w.shop_info(0)["lore"]).is_empty(), "so does a village's")
	w.time += WorldSim.LORE_PERIOD * 0.5
	_check(str(w.shop_info(castle)["lore"]) == now, "the same line for a while")
	var changed := false
	for i in 4:
		w.time += WorldSim.LORE_PERIOD
		changed = changed or str(w.shop_info(castle)["lore"]) != now
	_check(changed, "then a new one")
	var told := {}
	for sid: int in [0, 1, 2, 3, 4, 5, 6, 7, 100, 101, 102, 103]:
		told[str(w.shop_info(sid)["lore"])] = true
	_check(told.size() >= 6, "different taverns tell different things (%d of 12)" % told.size())


func _safe_places() -> void:
	print("safe places")
	var w := WorldSim.new(1)
	var a := w.add_player(10, "A")
	var b := w.add_player(11, "B")
	var town: Vector2 = w.towns[0]["pos"]
	a["pos"] = town
	b["pos"] = town + Vector2(20, 0)
	_press(a)
	var ev := _run(w, 0.2)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start").is_empty(), "no duel inside a town")
	a["pos"] = Vector2(7000, 1500)
	b["pos"] = Vector2(7150, 1500)   # away from lairs and towns
	ev = _run(w, 0.5)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start").is_empty(), "two knights close by do not fight until one attacks")
	_check(int(w.foe_near(a).get("id", 0)) == 11 and int(w.foe_near(b).get("id", 0)) == 10, "both can attack the other")
	a["protect_until"] = w.time + 5.0
	_press(b)
	ev = _run(w, 0.2)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start").is_empty(), "no duel while protected")
	a["protect_until"] = 0.0
	b["pos"] = Vector2(7000, 1500 + WorldSim.ATTACK_RADIUS + 40.0)
	_press(b)
	ev = _run(w, 0.2)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start").is_empty(), "too far to attack")
	b["pos"] = Vector2(7150, 1500)
	_press(b)
	ev = _run(w, 0.2)
	var starts := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")
	_check(starts.size() == 1 and starts[0]["kind"] == "duel", "one of the two attacks: the duel starts")
	_check(int(a["state"]) == WorldSim.PState.FIGHT and int(b["state"]) == WorldSim.PState.FIGHT, "both are now fighting")
	var c := w.add_player(12, "C")
	c["pos"] = Vector2(7010, 1500)
	c["protect_until"] = 0.0
	_press(c)
	ev = _run(w, 0.2)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start").is_empty(), "nobody can join a fight in progress")


## Bots and players, by difficulty: easy only lairs; medium hunts a player with a Seal; hard also
## attacks a player close by.
func _bots_hunt() -> void:
	print("bots hunt by difficulty")
	for level: String in ["facile", "medio", "difficile"]:
		for seals: bool in [false, true]:
			var w := WorldSim.new(1)
			var me := w.add_player(1, "Io")
			var bot := w.add_player(0, w.bot_name(), true)
			me["pos"] = Vector2(7000, 1500)
			bot["pos"] = Vector2(7000, 1500 + (600.0 if not seals else 2000.0))
			bot["protect_until"] = 0.0
			if seals:
				me["inv"]["stones"] = ["monti"]
			var duel := false
			for i in int(30.0 / 0.05):
				MapBot.think(w, bot, 0.05, level)
				for e: Dictionary in w.step(0.05):
					if e["type"] == "fight_start" and e["kind"] == "duel":
						duel = true
				if duel:
					break
			var want := level == "medio" and seals or level == "difficile"
			_check(duel == want, "%s, %s: %s" % [level, "with a Seal, far" if seals else "no Seal, close by",
				"the bot attacks" if want else "the bot leaves you alone"])


## The knight presses "interact" (as set_input does with a new number).
func _press(p: Dictionary) -> void:
	p["interact_seq"] = int(p["interact_seq"]) + 1


func _duel_and_loot() -> void:
	print("duel and loot")
	var w := WorldSim.new(1)
	var a := w.add_player(10, "A")
	var b := w.add_player(11, "B")
	b["inv"] = {"gold": 300, "potions": 2, "chest": 0, "stones": ["monti"]}
	a["pos"] = Vector2(4000, 1500)
	b["pos"] = Vector2(4030, 1500)
	_press(a)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w.end_fight(fid, 10)
	_check(int(a["state"]) == WorldSim.PState.LOOT, "winner is looting")
	_check(int(b["state"]) == WorldSim.PState.DEAD, "loser is dead")
	var offer := w.loot_offer(10)
	_check(int(offer["budget"]) == 100 and (offer["pile"]["stones"] as Array).has("monti"), "offer shows the loser's things and a 100 budget")
	var took := w.finish_loot(10, {"stones": ["monti"], "gold": 300})
	_check((took["stones"] as Array) == ["monti"] and int(took["gold"]) == 0, "the Seal uses the whole budget: no gold on top")
	_check((b["inv"]["stones"] as Array).is_empty() and int(b["inv"]["gold"]) == 300, "the loser keeps the rest")
	_check(w.is_protected(a), "winner protected after looting")
	_run(w, WorldSim.RESPAWN_TIME + 0.2)
	_check(int(b["state"]) == WorldSim.PState.FREE and b["pos"] == WorldSim.CASTLES[int(b["home"])], "loser respawns at his castle")
	_check(w.is_protected(b), "and is protected for a while")


func _lair_win_and_loot() -> void:
	print("lair")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	var l: Dictionary = w.lairs[0]
	l["loot"] = {"gold": 130, "potions": 1, "chest": 0, "stones": []}
	a["pos"] = l["pos"]
	w.set_input(10, Vector2.ZERO, 1)
	var ev := _run(w, 0.1)
	var start := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")
	_check(start.size() == 1 and start[0]["kind"] == "lair", "interact at a lair starts a fight")
	var entries := w.fight_entries(start[0]["fight"])
	var lineup := [1, w.fight_entries(start[0]["fight"]).size() - 1] if WorldSim.is_swarm(l) else WorldSim.lair_lineup(l)
	_check(entries.size() == 1 + int(lineup[0]) * int(lineup[1]) and bool(entries[1]["bot"]) and int(entries[1]["id"]) < 0, "the monsters join as bots")
	var ids := {}
	for e: Dictionary in entries:
		ids[e["id"]] = true
	_check(ids.size() == entries.size(), "every monster has its own id")
	_check(WorldSim.is_swarm({"level": 1}) and WorldSim.is_swarm({"level": 3}) and not WorldSim.is_swarm({"level": 1, "together": 2}),
		"every lair sends a swarm (unless set to a count)")
	_check(w.fight_entries(start[0]["fight"]).size() == entries.size(), "the same swarm each time the fight is asked")
	for lv in [1, 2, 3]:
		var sizes := {}
		for fid in 200:
			sizes[WorldSim.swarm_size(fid, {"id": 3, "level": lv})] = true
		var want: Array = WorldSim.SWARM[lv]
		_check(sizes.keys().min() == int(want[0]) and sizes.keys().max() == int(want[1])
			and WorldSim.swarm_size(7, {"id": 3, "level": lv}) == WorldSim.swarm_size(7, {"id": 3, "level": lv}),
			"level %d: a swarm of %d to %d, at most %d standing" % [lv, want[0], want[1], WorldSim.swarm_on_floor(lv)])
	_check(WorldSim.lair_lineup({"level": 2}) == [1, 3], "set to no count, level 2: three waves of one")
	_check(WorldSim.lair_lineup({"level": 3}) == [1, 1], "set to no count, level 3: a single monster")
	var w3 := WorldSim.new(3)
	var hero := w3.add_player(30, "C")
	var l3: Dictionary = w3.lairs.filter(func(x: Dictionary) -> bool: return int(x["level"]) == 3)[0]
	hero["pos"] = l3["pos"]
	w3.set_input(30, Vector2.ZERO, 1)
	var ev3 := _run(w3, 0.1)
	var f3: int = ev3.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	var boss: Dictionary = w3.fight_entries(f3)[1]
	var bk := str(boss["kind"])
	_check(w3.fight_entries(f3).size() >= 2 and w3.fight_entries(f3).size() <= 4 and is_equal_approx(float(boss["max_hp"]), Monsters.hp_of(Monsters.stat(bk, Monsters.HP)) * WorldSim.LAIR3_HP * float(WorldSim.SWARM_HP[3]))
		and is_equal_approx(float(boss["power"]), Monsters.power_of(Monsters.stat(bk, Monsters.DMG)) * WorldSim.LAIR3_POWER),
		"a level 3 lair's monsters (one to three) are much stronger (%.0f life)" % float(boss["max_hp"]))
	w.end_fight(start[0]["fight"], 10)
	var took := w.finish_loot(10, {"items": [{"item": "cura", "x": 3, "y": 3}], "gold": 130})
	_check((took["items"] as Array) == ["cura"] and int(took["gold"]) == 75, "budget 100: one potion (25) and 75 gold")
	_check(Pack.items(a["inv"]).any(func(e: Dictionary) -> bool: return e["item"] == "cura" and int(e["x"]) == 3 and int(e["y"]) == 3), "the potion goes where it was put in the pack")
	_check(bool(l["raided"]) and not bool(l.get("gone", false)), "raided lair stays while it has loot")
	_check(w.public_lairs().any(func(x: Dictionary) -> bool: return x["id"] == l["id"] and x["raided"]), "others see it as raided")
	_check(not w.public_lairs()[0].has("loot"), "others do not see what is inside")
	# Raided: shut for LAIR_RESTOCK, then a new treasure (the Seal left behind stays, no new one).
	a["protect_until"] = 0.0
	l["loot"]["stones"] = ["palude"]
	w.set_input(10, Vector2.ZERO, 2)
	ev = _run(w, 0.1)
	_check(not ev.any(func(e: Dictionary) -> bool: return e["type"] == "fight_start") and w.lair_near(a) == -1, "a raided lair cannot be entered")
	_check(absf(float(w.public_lairs().filter(func(x: Dictionary) -> bool: return x["id"] == l["id"])[0]["shut_for"]) - (WorldSim.LAIR_RESTOCK - 0.1)) < 0.5, "everyone sees how long it stays shut")
	a["pos"] = (l["pos"] as Vector2) + Vector2(3000, 0)
	ev = _run(w, WorldSim.LAIR_RESTOCK)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "lair_restocked" and int(e["lair"]) == int(l["id"])), "after 5 minutes it restocks")
	_check(not bool(l["raided"]) and l["loot"]["stones"] == ["palude"] and int(l["loot"]["gold"]) > 0, "new gold, the Seal still there")
	a["pos"] = l["pos"]
	_check(w.lair_near(a) == int(l["id"]), "and it can be fought again")
	var w2 := WorldSim.new(4)
	var fresh := 0
	for i in 200:
		fresh += (w2._lair_loot(3)["stones"] as Array).size()
	_check(fresh == 0, "a new treasure never holds a Seal")

func _lair_loss() -> void:
	print("beaten by a monster")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	var l: Dictionary = w.lairs[1]
	var gold_before := int(l["loot"]["gold"])
	a["inv"]["gold"] = 200
	a["pos"] = l["pos"]
	w.set_input(10, Vector2.ZERO, 1)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w.end_fight(fid, WorldSim.monster_id(1))
	_check(int(a["inv"]["gold"]) == 150 and int(l["loot"]["gold"]) == gold_before + 50, "the monster keeps a quarter of your gold")
	_check(int(a["state"]) == WorldSim.PState.DEAD and not bool(l["raided"]), "you die, the lair is untouched")
	# Easy (difficulty.gd): a tenth of the gold, and the horse stays with you.
	var w3 := WorldSim.new(3)
	var c := w3.add_player(10, "C")
	var l3: Dictionary = w3.lairs[1]
	c["inv"]["gold"] = 200
	c["inv"]["horse"] = true
	c["pos"] = l3["pos"]
	w3.set_input(10, Vector2.ZERO, 1)
	var ev3 := _run(w3, 0.1)
	var fid3: int = ev3.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w3.end_fight(fid3, WorldSim.monster_id(1), {}, Difficulty.of("facile"))
	_check(int(c["inv"]["gold"]) == 180 and bool(c["inv"]["horse"]) and w3.horses.is_empty(), "easy: you lose a tenth of your gold and keep your horse")


## --riprese: full gear and Seals in the pack, and the Seals given are gone from the lairs.
func _shooting_kit() -> void:
	print("shooting kit")
	var w := WorldSim.new(7)
	w.add_player(1, "Regista")
	w.shooting_kit(1, 2)
	var inv: Dictionary = w.players[1]["inv"]
	_check(inv["armour"] == "piastre" and inv["shield"] == "scudo_ferro" and bool(inv["horse"]), "full gear and a horse")
	_check(int(inv["potions"]) >= 2 and int(inv["gold"]) >= 1000, "potions and gold")
	_check(inv["stones"] == ["palude", "rovine"], "two Seals in the pack")
	var left := 0
	for l: Dictionary in w.lairs:
		left += (l["loot"]["stones"] as Array).size()
	_check(left == 2, "the other two still in their lairs (%d)" % left)
	var diary := WorldSim.diary(w.players[1]["rumours"], inv["stones"])
	_check(diary.size() == 4, "a full diary: four Seals (%d)" % diary.size())
	var levels := []
	for z: String in ["foresta", "monti"]:
		levels.append(int(w.players[1]["rumours"][z]["level"]))
	_check(levels == [1, 2], "the Seals still out: a vague rumour and a sharper one (%s)" % str(levels))
	var w2 := WorldSim.new(7)
	w2.add_player(1, "Regista")
	w2.shooting_kit(1, 0, "spadone")
	_check(w2.players[1]["inv"]["weapon"] == "spadone" and w2.players[1]["inv"]["shield"] == "", "--arma spadone: no shield")
	# --sigillo: the debug fight's lair holds its zone's Seal, and there is still only one of it
	w2.debug_seal = true
	var ev: Dictionary = w2.debug_fight(1, "troll")
	var lair: Dictionary = w2.lairs[int(w2._fights[int(ev["fight"])]["lair"])]
	var count := 0
	for l: Dictionary in w2.lairs:
		count += int((l["loot"]["stones"] as Array).has(lair["zone"]))
	_check((lair["loot"]["stones"] as Array).has(lair["zone"]) and count == 1, "--sigillo: the fight's lair has the Seal (%d in the world)" % count)
	# and in a duel the rival carries one
	var w3 := WorldSim.new(7)
	w3.add_player(1, "Regista")
	w3.shooting_kit(1, 0)
	w3.debug_seal = true
	w3.debug_fight(1, "duello:spada:ascia")
	var rival: Dictionary = {}
	for q: Dictionary in w3.players.values():
		if q["name"] == "Rivale":
			rival = q
	_check(not rival.is_empty() and rival["inv"]["stones"] == ["palude"], "--sigillo: the rival carries a Seal")


func _selling_and_diary() -> void:
	print("selling and diary")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	a["pos"] = WorldSim.CASTLES[int(a["home"])]
	a["inv"]["gold"] = 0
	a["inv"]["pack"] = []
	Pack.sync(a["inv"])
	Pack.add(a["inv"], "spada")
	Pack.add(a["inv"], "cura")
	_check(w.shop_at(a["pos"]) >= 0, "the castle is a place to sell")
	_check(bool(w.sell(10, 0)["ok"]) and int(a["inv"]["gold"]) == 25 and Pack.count(a["inv"], "spada") == 0,
		"a sword sells for half its price")
	_check(bool(w.sell(10, 0)["ok"]) and int(a["inv"]["potions"]) == 0 and int(a["inv"]["gold"]) == 38, "a potion too, and its counter follows")
	_check(not bool(w.sell(10, 0)["ok"]), "nothing left to sell")
	Pack.add(a["inv"], "scudo")
	a["pos"] = Vector2(4000, 1500)
	_check(not bool(w.sell(10, 0)["ok"]) and Pack.count(a["inv"], "scudo") == 1, "not out on the map")
	_check(WorldSim.diary({}, []).is_empty(), "an empty diary")
	var r: Variant = w._rumour(a)
	_check(r is Array, "a rumour")
	var d := WorldSim.diary(a["rumours"], a["inv"]["stones"])
	_check(d.size() == 1 and (d[0][1] as Array) == r, "the diary keeps the rumour as it was told")


func _chest_budget() -> void:
	print("chest")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	a["inv"]["chest"] = 1
	_check(WorldSim.budget(a["inv"]) == 150, "a chest raises the budget to 150")
	# Asking for far more than the budget: the server takes 150 points at most, whatever the client sends.
	var b := w.add_player(11, "B")
	b["inv"]["gold"] = 900
	b["inv"]["chest"] = 1
	b["inv"]["potions"] = 3
	a["inv"]["gold"] = 0
	a["state"] = WorldSim.PState.LOOT
	a["loot_from"] = {"player": 11}
	a["loot_until"] = w.time + 30.0
	var took := w.finish_loot(10, {"chest": 1, "gold": 900, "items": [{"item": "cura", "x": -1, "y": -1}, {"item": "cura", "x": -1, "y": -1}]})
	var pts := int(took["gold"]) + int(took["chest"]) * WorldSim.VALUE["chest"]
	for it: String in took["items"]:
		pts += WorldSim.item_value(it)
	_check(pts <= 150 and int(a["inv"]["gold"]) <= 150, "with a chest no more than 150 points (took %s)" % str(took))
	a["inv"]["chest"] = 0
	a["inv"]["gold"] = 0
	b["inv"]["chest"] = 1
	a["state"] = WorldSim.PState.LOOT
	a["loot_from"] = {"player": 11}
	took = w.finish_loot(10, {"chest": 1, "gold": 900})
	_check(int(took["chest"]) == 1 and int(took["gold"]) == 50, "the chest taken now counts for the next loot, not this one (took %s)" % str(took))


func _victory() -> void:
	print("victory")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	a["inv"]["stones"] = ["palude", "rovine", "foresta"]
	a["pos"] = WorldSim.OBSERVATORY
	var ev := _run(w, 0.1)
	_check(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "victory").is_empty(), "three Seals are not enough")
	a["inv"]["stones"].append("monti")
	ev = _run(w, 0.1)
	var start: Array = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start" and e["kind"] == "guardian")
	_check(start.size() == 1 and w.winner == 0, "four Seals at the Observatory: first the guardian at the door")
	var fid := int(start[0]["fight"])
	var entries := w.fight_entries(fid)
	var g: Array = entries.filter(func(e: Dictionary) -> bool: return str(e.get("kind", "")) == Monsters.GUARDIAN)
	_check(g.size() == 1 and int(g[0]["level"]) == 4, "the guardian is a level 4 monster")
	_check(load("res://scripts/game.gd").music_for(entries) == "scontro_testimone", "the guardian has its own music")
	var gs: GDScript = load("res://scripts/game.gd")
	_check(gs.guardian_intro(entries) == (gs.GUARDIAN_INTRO if FileAccess.file_exists(gs.GUARDIAN_INTRO) else "")
		and gs.guardian_intro([{"kind": "lupo"}]).is_empty(), "the film before the fight: only the guardian's")
	var b := w.add_player(11, "B")
	b["inv"]["stones"] = ["palude", "rovine", "foresta", "monti"]
	b["pos"] = WorldSim.OBSERVATORY
	b["protect_until"] = 1e9
	ev = _run(w, 0.1)
	_check(not ev.any(func(e: Dictionary) -> bool: return e["type"] == "fight_start" and e["kind"] == "guardian"),
		"one knight at a time at the door")
	b["pos"] = Vector2(100, 100)
	ev = w.end_fight(fid, WorldSim.GUARDIAN_ID)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "guardian_lost") and w.winner == 0
		and int(a["state"]) == WorldSim.PState.DEAD and (a["inv"]["stones"] as Array).size() == 4,
		"beaten by the guardian: wakes up again, Seals kept")
	_run(w, WorldSim.RESPAWN_TIME + 1.0)
	a["pos"] = WorldSim.OBSERVATORY
	a["protect_until"] = 0.0
	ev = _run(w, 0.1)
	start = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start" and e["kind"] == "guardian")
	_check(start.size() == 1, "he can challenge it again")
	ev = w.end_fight(int(start[0]["fight"]), 10)
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "victory" and e["player"] == 10) and w.winner == 10,
		"the guardian falls: the game is won")


func _backgrounds() -> void:
	print("backgrounds")
	var w := WorldSim.new(3)
	_check(w.lairs.all(func(l: Dictionary) -> bool: return l.has("bg")), "every lair draws its background at the start")
	var rolls := {}
	for l: Dictionary in w.lairs:
		rolls[int(l["bg"]) % 3] = true
	_check(rolls.size() == 3, "with three paintings, lairs use all three")
	var l: Dictionary = w.lairs[0]
	var first := World.arena_location(l["zone"], true, int(l["bg"]))
	_check(World.arena_location(l["zone"], true, int(l["bg"])) == first, "the same lair always opens on the same background")
	_check(not World.arena_variants("foresta").is_empty(), "the forest arena exists (fallback)")


func _outposts() -> void:
	print("outposts")
	var w := WorldSim.new(5)
	_check(w.towns.size() == 8, "8 outposts")
	for zone: String in WorldSim.ZONES:
		var mine: Array = w.towns.filter(func(t: Dictionary) -> bool: return t["zone"] == zone)
		_check(mine.size() == 2 and mine.all(func(t: Dictionary) -> bool: return WorldSim.zone_at(t["pos"]) == zone), "two outposts in %s" % zone)
		_check((mine[0]["pos"] as Vector2).distance_to(mine[1]["pos"]) > 1000.0, "%s outposts are far apart" % zone)
	_check(w.towns.all(func(t: Dictionary) -> bool: return (t["merchants"] as Array).size() == 2 \
		and t["merchants"][0] != t["merchants"][1]), "each outpost has two different merchants")
	var ok_prices := true
	for t: Dictionary in w.towns:
		for item: String in t["price"]:
			var base := float(WorldSim.GOODS[item]["price"])
			var pr := int(t["price"][item])
			if item == "voce":
				ok_prices = ok_prices and pr >= WorldSim.RUMOUR_MIN and pr <= WorldSim.RUMOUR_MAX
			else:
				ok_prices = ok_prices and pr >= floori(base * 0.8) and pr <= ceili(base * 1.2)
	_check(ok_prices, "prices within 20% of the base, a rumour 3 to 7 coins")
	var castle := w.shop_info(WorldSim.CASTLE_SHOP)
	_check((castle["merchants"] as Array).size() == 4 and (castle["goods"] as Array).all(func(g: Dictionary) -> bool: return int(g["stock"]) == -1), "castles: all four merchants, endless goods")
	_check(w.shop_at(WorldSim.CASTLES[2]) == WorldSim.CASTLE_SHOP + 2 and w.shop_at(w.towns[3]["pos"]) == 3 and w.shop_at(Vector2(4500, 1500)) == -1, "shop_at")
	_check(w.lairs.all(func(l: Dictionary) -> bool: return not w.is_safe(l["pos"])), "no lair inside an outpost")


func _buying() -> void:
	print("buying")
	var w := WorldSim.new(5)
	var a := w.add_player(10, "A")
	a["inv"]["gold"] = 500
	var r := w.buy(10, "maglia")
	_check(bool(r["ok"]) and a["inv"]["armour"] == "maglia" and int(a["inv"]["gold"]) == 370, "buys a mail shirt at the castle (130)")
	_check(not bool(w.buy(10, "maglia")["ok"]), "not the same armour twice")
	w.buy(10, "piastre")
	_check(a["inv"]["armour"] == "maglia" and Pack.count(a["inv"], "piastre") == 1, "a second armour goes in the pack")
	var idx := (Pack.items(a["inv"]) as Array).map(func(e: Dictionary) -> String: return e["item"]).find("piastre")
	_check(bool(w.equip(10, idx)["ok"]) and a["inv"]["armour"] == "piastre" and Pack.count(a["inv"], "maglia") == 1 \
		and WorldSim.knight_hp(a["inv"]) == 145.0, "putting it on swaps it with the old one: +45 HP")
	var ring_at := func(item: String) -> int:
		return (Pack.items(a["inv"]) as Array).map(func(e: Dictionary) -> String: return e["item"]).find(item)
	for item: String in ["anello_vita", "anello_forza", "anello_brace"]:
		Pack.add(a["inv"], item)
	w.equip(10, ring_at.call("anello_vita"))
	w.equip(10, ring_at.call("anello_forza"))
	_check(a["inv"]["ring"] == "anello_vita" and a["inv"]["ring2"] == "anello_forza", "two rings: the second on the free finger")
	_check(bool(w.equip(10, ring_at.call("anello_brace"), "ring2")["ok"]) and a["inv"]["ring2"] == "anello_brace"
		and Pack.count(a["inv"], "anello_forza") == 1, "a ring dropped on a finger swaps with the one there")
	_check(not bool(w.equip(10, ring_at.call("anello_forza"), "shield")["ok"]), "a ring does not go on the shield")
	_check(bool(w.unequip(10, "ring2")["ok"]) and a["inv"]["ring2"] == "", "the second ring comes off")
	_check(not bool(w.buy(10, "ferri")["ok"]), "no ice shoes without a horse")
	a["inv"]["gold"] = 500
	_check(bool(w.buy(10, "cavallo")["ok"]) and bool(w.buy(10, "ferri")["ok"]), "horse, then ice shoes")
	_check(not bool(w.buy(10, "cavallo")["ok"]), "only one horse")
	w.buy(10, "forza")
	_check(int(a["inv"]["forza"]) == 1, "strength potion in the bag")
	a["inv"]["gold"] = 10
	_check(not bool(w.buy(10, "cura")["ok"]) and int(a["inv"]["gold"]) == 10, "not enough money: nothing happens")
	# An outpost: limited stock, its own price, only its own merchants.
	var t: Dictionary = w.towns.filter(func(x: Dictionary) -> bool: return (x["merchants"] as Array).has("pozionista"))[0]
	a["pos"] = t["pos"]
	a["inv"]["gold"] = 1000
	var n := int(t["stock"]["cura"])
	for i in n:
		w.buy(10, "cura")
	_check(int(t["stock"]["cura"]) == 0 and not bool(w.buy(10, "cura")["ok"]), "an outpost runs out (%d healing potions)" % n)
	var missing: String = WorldSim.MERCHANTS.filter(func(m: String) -> bool: return not (t["merchants"] as Array).has(m))[0]
	var item: String = WorldSim.GOODS.keys().filter(func(k: String) -> bool: return WorldSim.GOODS[k]["merchant"] == missing)[0]
	_check(not bool(w.buy(10, item)["ok"]), "an outpost does not sell what its merchants do not have")
	a["pos"] = Vector2(4500, 1500)
	_check(not bool(w.buy(10, "cura")["ok"]), "nothing to buy in the open")


func _tavern() -> void:
	print("tavern")
	var w := WorldSim.new(5)
	var a := w.add_player(10, "A")
	a["inv"]["gold"] = 1000
	_run(w, 0.1)   # arrives at the castle: a visit starts
	for i in 8:   # no limit on hands
		var gold := int(a["inv"]["gold"])
		var r := w.dice_throw(10, 10)
		_check(bool(r["ok"]) and (r["mine"] as Array).size() == 3 and int(a["inv"]["gold"]) == gold - 10,
			"hand %d: three dice each, the stake laid down" % (i + 1))
		_check(not bool(w.dice_throw(10, 10)["ok"]), "one hand at a time")
		var e := w.dice_keep(10, [true, false, true])
		var paid := int(a["inv"]["gold"]) - (gold - 10)
		_check(bool(e["ok"]) and e["mine"][0] == r["mine"][0] and e["mine"][2] == r["mine"][2]
			and paid == 10 * (int(e["outcome"]) + 1), "kept dice stay, the stake settles (%s)" % [e["msg"]])
	_check(not bool(w.dice_throw(10, 30)["ok"]), "only 10, 25 or 50")
	_check(bool(w.dice_throw(10, 10)["ok"]), "still playing after many hands")
	var held := int(a["inv"]["gold"])
	a["pos"] = Vector2(2000, 2000)
	_run(w, 0.1)
	_check(not a.has("dice_hand") and int(a["inv"]["gold"]) >= held, "walking away settles the hand as it lies")
	_judgement()
	a["pos"] = WorldSim.CASTLES[0]
	_run(w, 0.1)
	# Rumours: sharper each time for the same Seal, one per tavern each.
	a["inv"]["stones"] = ["palude", "rovine", "foresta"]   # only the Seal of the Mountains left
	var r1 := w.buy(10, "voce")
	_check(bool(r1["ok"]) and int(a["rumours"]["monti"]["level"]) == 1, "first rumour: which half of the zone")
	_check(not bool(w.buy(10, "voce")["ok"]), "one rumour per tavern")
	for i in 2:
		var t: Dictionary = w.towns.filter(func(x: Dictionary) -> bool:
			return (x["merchants"] as Array).has("taverna") and not (a["rumour_shops"] as Array).has(x["id"]))[0]
		a["pos"] = t["pos"]
		w.buy(10, "voce")
	var seal_lair: Dictionary = w.lairs.filter(func(l: Dictionary) -> bool: return (l["loot"]["stones"] as Array).has("monti"))[0]
	_check(int(a["rumours"]["monti"]["level"]) == 3 and int(a["rumours"]["monti"]["lair"]) == int(seal_lair["id"]), "third rumour: the very lair")
	a["pos"] = WorldSim.CASTLES[1]
	_check(not bool(w.buy(10, "voce")["ok"]), "nothing more to tell")


func _horse() -> void:
	print("horse")
	var w := WorldSim.new(1)
	var a := w.add_player(10, "A")
	var b := w.add_player(11, "B")
	a["home"] = 0   # (3000, 3000) is in the Foresta: no blood bond there
	a["inv"]["horse"] = true
	a["pos"] = Vector2(3000, 3000)
	w.set_input(10, Vector2(1, 0), 0)
	_run(w, 1.0)
	_check(absf((a["pos"] as Vector2).x - 3000.0 - WorldSim.SPEED * WorldSim.HORSE_SPEED) < 20.0, "a horse is 1.8 times faster")
	a["inv"]["stones"] = ["palude", "rovine"]
	a["inv"]["ferri"] = true
	a["pos"] = Vector2(3000, 3000)
	_run(w, 1.0)
	_check(absf((a["pos"] as Vector2).x - 3000.0 - WorldSim.SPEED * WorldSim.HORSE_SPEED) < 20.0, "ice shoes: the Seals do not slow you")
	w.set_input(10, Vector2.ZERO, 0)
	a["pos"] = Vector2(4000, 1500)
	b["pos"] = Vector2(4030, 1500)
	_press(a)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w.end_fight(fid, 11)
	_check(not bool(a["inv"]["horse"]) and w.horses.size() == 1 and (w.horses[0]["pos"] as Vector2).distance_to(Vector2(4000, 1500)) < 1.0, "his horse stays where he fell")
	w.finish_loot(11, {})
	b["pos"] = w.horses[0]["pos"]
	w.set_input(11, Vector2.ZERO, 1)
	ev = _run(w, 0.1)
	_check(bool(b["inv"]["horse"]) and bool(b["inv"]["ferri"]) and w.horses.is_empty(), "the winner takes it, ice shoes and all")
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "horse_taken"), "horse_taken event")


## The tester's report: beaten in a crypt (a lair of the Rovine) on "medio", he wakes at the castle,
## rides back for his horse and it vanishes in front of the crypt. A bot heading for the same lair
## took it. Now the horse of a player waits for a knight: the bots leave it where it is.
func _horse_after_respawn() -> void:
	print("horse after waking up")
	var w := WorldSim.new(5)
	var a := w.add_player(1, "Host")
	for i in 3:
		w.add_player(0, w.bot_name(), true)
	a["inv"]["horse"] = true
	var l: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return x["zone"] == "rovine")[0]
	a["protect_until"] = 0.0
	a["pos"] = (l["pos"] as Vector2) + Vector2(0, 60)
	_press(a)
	var ev := _run(w, 0.05)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w.end_fight(fid, WorldSim.monster_id(1), {}, Difficulty.of("medio"))
	_check(w.horses.size() == 1, "beaten on medio: the horse stays in front of the crypt")
	var hpos: Vector2 = w.horses[0]["pos"]
	var taken_by := 0
	var woke := false
	for i in int(240.0 / 0.05):
		for p: Dictionary in w.players.values():
			if bool(p["bot"]):
				MapBot.think(w, p, 0.05)
		if int(a["state"]) == WorldSim.PState.FREE:
			woke = true
			var d := hpos - (a["pos"] as Vector2)
			w.set_input(1, d.normalized() if d.length() > 20.0 else Vector2.ZERO, int(a["interact_seq"]))
			if d.length() <= 20.0:
				break
		for e: Dictionary in w.step(0.05):
			if e["type"] == "fight_start":
				w.end_fight(int(e["fight"]), int(e["players"][0]))
			elif e["type"] == "horse_taken":
				taken_by = int(e["player"])
	_check(woke and taken_by == 0 and w.public_horses().size() == 1, "back in front of the crypt, the horse is still there for him to see")
	_check(w.horse_near(a) == 0, "and close enough to take")
	_press(a)
	ev = _run(w, 0.05)
	_check(bool(a["inv"]["horse"]) and w.horses.is_empty() and ev.any(func(e: Dictionary) -> bool: return e["type"] == "horse_taken" and int(e["player"]) == 1), "he mounts it")
	# A bot standing on it and pressing (to go into the lair) does not take it; its own horse is fair game.
	var w2 := WorldSim.new(5)
	var h := w2.add_player(1, "Host")
	var bot := w2.add_player(0, w2.bot_name(), true)
	h["inv"]["horse"] = true
	h["pos"] = Vector2(4000, 1500)
	w2._kill(h)
	bot["pos"] = Vector2(4000, 1500)
	bot["inv"]["horse"] = false
	_check(w2.horse_near(bot) == -1 and MapBot._choose(w2, bot).get("kind", "") != "horse", "a bot leaves a player's horse alone")
	bot["inv"]["horse"] = true
	bot["pos"] = Vector2(5000, 1500)
	w2._kill(bot)
	h["state"] = WorldSim.PState.FREE
	h["pos"] = Vector2(5000, 1500)
	_check(w2.horse_near(h) == 1 and not bool(w2.horses[1].get("human", false)), "a bot's horse waits for whoever gets there first")


func _potions_in_fights() -> void:
	print("potions and fights")
	var w := WorldSim.new(3)
	var a := w.add_player(10, "A")
	Pack.add(a["inv"], "cura")
	Pack.add(a["inv"], "cura")
	Pack.add(a["inv"], "forza")
	a["inv"]["armour"] = "cuoio"
	_check(bool(w.drink(10, "forza")["ok"]) and int(a["inv"]["forza"]) == 0, "drinks strength on the map")
	_check(not bool(w.drink(10, "vigore")["ok"]), "no vigour potion to drink")
	_check(bool(w.drink(10, "cura")["ok"]) and int(a["inv"]["potions"]) == 2, "drinks a healing potion on the map")
	_check(not bool(w.drink(10, "cura")["ok"]), "one healing potion at a time")
	var l: Dictionary = w.lairs[0]
	a["home"] = (WorldSim.ZONES.find(l["zone"]) + 1) % 4   # not his land: no blood bond in the fight
	a["pos"] = l["pos"]
	w.set_input(10, Vector2.ZERO, 1)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	var me: Dictionary = w.fight_entries(fid)[0]
	_check(float(me["max_hp"]) == 115.0 + WorldSim.CURE_HP and float(me["power"]) == WorldSim.STRENGTH_POWER and int(me["potions"]) == 0,
		"the arena gets armour, strength and the healing drunk before (nothing to drink in there)")
	var mon: Dictionary = w.fight_entries(fid)[1]
	var mk := str(mon["kind"])
	var b3 := int(l["level"]) >= 3   # the lone level 3 monster is boosted (checked below)
	var hp_x := (WorldSim.LAIR3_HP if b3 else 1.0) * (float(WorldSim.SWARM_HP[int(l["level"])]) if WorldSim.is_swarm(l) else 1.0)   # a swarm's: less
	_check(is_equal_approx(float(mon["max_hp"]), Monsters.hp_of(Monsters.stat(mk, Monsters.HP)) * hp_x) \
			and is_equal_approx(float(mon["power"]), Monsters.power_of(Monsters.stat(mk, Monsters.DMG)) * (WorldSim.LAIR3_POWER if b3 else 1.0)) \
			and is_equal_approx(float(mon["max_stamina"]), Monsters.stamina_of(Monsters.stat(mk, Monsters.STA)) * (WorldSim.LAIR3_STAMINA if b3 else 1.0)),
		"a monster's arena stats come from its points")
	var budget := {1: 8, 2: 12, 3: 18}
	for zone: String in Monsters.BY_ZONE:
		for lv in [1, 2, 3]:
			var st: Array = Monsters.info(Monsters.for_lair(zone, lv))["stats"]
			_check(int(st[0]) + int(st[1]) + int(st[2]) + int(st[3]) == budget[lv], "%s level %d spends %d points" % [zone, lv, budget[lv]])
	w.end_fight(fid, 10, {10: 0})
	_check(int(a["inv"]["potions"]) == 2 and not bool(a["buffs"]["forza"]) and not bool(a["buffs"]["cura"]),
		"the fight takes no potions away; strength and healing wore off")
	var took := w.finish_loot(10, {"items": [{"item": "forza", "x": -1, "y": -1}]})
	_check(WorldSim.cost({"items": [{"item": "forza"}, {"item": "vigore"}, {"item": "cura"}]}) == 75, "every potion is 25 points")


func _pack_and_gear() -> void:
	print("pack and gear")
	var w := WorldSim.new(5)
	var a := w.add_player(10, "A")
	_check(a["inv"]["weapon"] == "spada" and a["inv"]["shield"] == "scudo" and Pack.count(a["inv"], "cura") == 1,
		"a new knight: sword, wooden shield, one healing potion in the pack")
	var inv := {"pack": []}
	_check(Pack.add(inv, "spadone") and Pack.add(inv, "piastre") and Pack.add(inv, "scudo"), "greatsword 1x4, armour 2x2, shield 2x2")
	_check(Pack.add(inv, "spada") and Pack.add(inv, "cura"), "a sword 1x3 and a potion fill the 16 places")
	_check(not Pack.add(inv, "cura") and not Pack.add(inv, "maglia"), "then nothing else fits")
	_check(int(inv["potions"]) == 1, "the potion counter follows the pack")
	_check(not Pack.fits(inv["pack"], "cura", 0, 0) and Pack.fits({"pack": []}["pack"], "spadone", 3, 0), "shapes block each other")
	# Buying a greatsword: both hands, the shield goes into the pack.
	a["inv"]["gold"] = 1000
	a["inv"]["weapon"] = ""
	_check(bool(w.buy(10, "spadone")["ok"]) and a["inv"]["weapon"] == "spadone" and a["inv"]["shield"] == "" \
		and Pack.count(a["inv"], "scudo") == 1, "a greatsword is worn and the shield goes into the pack")
	var si := (Pack.items(a["inv"]) as Array).map(func(e: Dictionary) -> String: return e["item"]).find("scudo")
	_check(not bool(w.equip(10, si)["ok"]), "no shield with a greatsword")
	_check(bool(w.unequip(10, "weapon")["ok"]) and a["inv"]["weapon"] == "" and Pack.count(a["inv"], "spadone") == 1, "taking the greatsword off")
	_check(bool(w.equip(10, si)["ok"]) and a["inv"]["shield"] == "scudo", "now the shield can go back on")
	var pi := (Pack.items(a["inv"]) as Array).map(func(e: Dictionary) -> String: return e["item"]).find("spadone")
	var free := Pack.free_spot(Pack.items(a["inv"]), "cura")
	_check(not bool(w.move_item(10, pi, 3, 1)["ok"]) or Pack.fits(Pack.items(a["inv"]), "spadone", 3, 0, pi), "moving checks the shape")
	_check(free.x >= 0, "room left for a potion")
	# A full pack, the greatsword worn, a sword in a column with one free cell under it: dropping the
	# greatsword on the sword swaps them.
	a["inv"]["weapon"] = "spadone"
	a["inv"]["shield"] = ""
	a["inv"]["pack"] = [{"item": "spada", "x": 0, "y": 0}, {"item": "piastre", "x": 1, "y": 0},
		{"item": "scudo", "x": 1, "y": 2}, {"item": "cura", "x": 3, "y": 0}, {"item": "cura", "x": 3, "y": 1},
		{"item": "cura", "x": 3, "y": 2}, {"item": "cura", "x": 3, "y": 3}]
	Pack.sync(a["inv"])
	_check(not bool(w.unequip(10, "weapon", 0, 0)["ok"]), "the greatsword does not fit over the sword")
	_check(bool(w.swap_worn(10, "weapon", 0, 0, 0)["ok"]) and a["inv"]["weapon"] == "spada" \
		and Pack.count(a["inv"], "spadone") == 1 and Pack.count(a["inv"], "spada") == 0, "greatsword and sword swap places")
	var gi := (Pack.items(a["inv"]) as Array).map(func(e: Dictionary) -> String: return e["item"]).find("spadone")
	_check(not bool(w.swap_worn(10, "armour", gi, 0, 0)["ok"]), "only a piece of the same kind swaps")
	_check(bool(w.swap_worn(10, "weapon", gi, 0, 0)["ok"]) and a["inv"]["weapon"] == "spadone" \
		and Pack.count(a["inv"], "spada") == 1, "and back")
	a["inv"]["pack"] = []
	Pack.sync(a["inv"])
	# Arena stats from the gear.
	var st := WorldSim.gear_stats({"weapon": "ascia", "shield": "scudo_ferro"})
	_check(float(st["weapon_power"]) > 1.0 and float(st["cost_mult"]) > 1.0 and float(st["guard_mult"]) < 1.0, "axe hits harder and tires more, iron shield guards better")
	_check(float(WorldSim.gear_stats({"weapon": "", "shield": ""})["weapon_power"]) < 1.0, "bare hands hit weakly")
	# A duel: the winner takes from the loser's pack, not what he wears.
	var b := w.add_player(11, "B")
	b["inv"]["armour"] = "piastre"
	Pack.add(b["inv"], "mazza")
	a["pos"] = Vector2(4000, 1500)
	b["pos"] = Vector2(4030, 1500)
	a["protect_until"] = 0.0
	b["protect_until"] = 0.0
	_press(a)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	_check(w.fight_entries(fid).all(func(e: Dictionary) -> bool: return e.has("guard_mult")), "the arena gets the gear stats")
	w.end_fight(fid, 10)
	var pile: Dictionary = w.loot_offer(10)["pile"]
	_check((pile["gear"] as Array).has("mazza") and (pile["gear"] as Array).has("piastre"), "the loser's pack is offered, and what he wears")
	var took := w.finish_loot(10, {"items": [{"item": "mazza", "x": -1, "y": -1}]})
	_check((took["items"] as Array) == ["mazza"] and Pack.count(a["inv"], "mazza") == 1 and Pack.count(b["inv"], "mazza") == 0, "the mace changes hands")


## The player's castle is drawn by lot, not always the first (blue, the marshes).
func _random_castle() -> void:
	var homes := {}
	for seed in 12:
		var w := WorldSim.new(seed + 100)
		homes[int(w.add_player(1, "Solo")["home"])] = true
	_check(homes.size() >= 3, "the player starts from different castles (%d of 4 in 12 games)" % homes.size())
	var w := WorldSim.new(5)
	w.add_player(1, "A")
	w.add_player(2, "B")
	_check(int(w.players[1]["home"]) != int(w.players[2]["home"]), "two players never share a castle")
	# The house chosen on the selection screen.
	for want in 4:
		var c := WorldSim.new(9)
		_check(int(c.add_player(1, "Io", false, want)["home"]) == want, "the chosen house %s is honoured" % WorldSim.HOUSES[want])
	var t := WorldSim.new(9)
	t.add_player(1, "A", false, 2)
	_check(int(t.add_player(2, "B", false, 2)["home"]) != 2, "a house already taken goes to nobody else")
	var r := WorldSim.new(9)
	r.add_player(0, "Prenotato", true, 3)
	_check(int(r.players[WorldSim.bot_id(3)]["home"]) == 3, "a friend's seat keeps the house he chose in the lobby")
	r.add_player(1, "Io", false, -1)
	_check(int(r.players[1]["home"]) != 3, "without a choice: a free castle by lot")
	var d := WorldSim.new(9)
	d.demo = true
	_check(int(d.add_player(1, "Io", false, 0)["home"]) == WorldSim.DEMO_HOME, "in the demo the house is always the De' Ferrai")


## Every tavern is open for a room; dice only where the innkeeper plays. A room is where you wake up.
func _rooms() -> void:
	var w := WorldSim.new(3)
	var p := w.add_player(1, "A")
	var all_tavern := true
	var some_dice := false
	var some_without := false
	for t: Dictionary in w.towns:
		var info := w.shop_info(int(t["id"]))
		all_tavern = all_tavern and (info["merchants"] as Array).has("taverna")
		some_dice = some_dice or bool(info["dice"])
		some_without = some_without or not bool(info["dice"])
	_check(all_tavern and some_dice and some_without, "every village has a tavern, only some play dice")
	var quiet: Dictionary = {}
	for t: Dictionary in w.towns:
		if not bool(w.shop_info(int(t["id"]))["dice"]):
			quiet = t
	p["pos"] = quiet["pos"]
	_check(not bool(w.dice_throw(1, WorldSim.DICE_BETS[0])["ok"]), "no dice where the innkeeper does not play")
	p["inv"]["gold"] = 25
	_check(bool(w.take_room(1)["ok"]) and int(p["inv"]["gold"]) == 25 - WorldSim.ROOM_TOWN and int(p["room"]) == int(quiet["id"]),
		"a village room costs %d" % WorldSim.ROOM_TOWN)
	_check(not bool(w.take_room(1)["ok"]), "the same room twice: no")
	# Lose a fight: you wake up in the room.
	p["state"] = WorldSim.PState.DEAD
	p["respawn_at"] = w.time
	w.step(0.1)
	_check(int(p["state"]) == WorldSim.PState.FREE and (p["pos"] as Vector2) == (quiet["pos"] as Vector2), "after a fall you wake up in your room")
	var other := (int(p["home"]) + 1) % WorldSim.CASTLES.size()
	p["pos"] = WorldSim.CASTLES[other]
	p["inv"]["gold"] = 29
	_check(not bool(w.take_room(1)["ok"]), "a room in someone else's castle costs %d" % WorldSim.ROOM_CASTLE)
	p["inv"]["gold"] = 40
	_check(bool(w.take_room(1)["ok"]) and int(p["inv"]["gold"]) == 40 - WorldSim.ROOM_CASTLE, "...and with the money it is yours")
	p["pos"] = WorldSim.CASTLES[int(p["home"])]
	_check(bool(w.take_room(1)["ok"]) and int(p["inv"]["gold"]) == 10 and int(p["room"]) == -1, "your own castle is free: back home")
	p["state"] = WorldSim.PState.DEAD
	p["respawn_at"] = w.time
	p["pos"] = Vector2.ZERO
	w.step(0.1)
	_check((p["pos"] as Vector2) == WorldSim.CASTLES[int(p["home"])], "...and you wake up there again")


func _seats() -> void:
	var w := WorldSim.new(7)
	w.add_player(1, "Host")
	for i in 3:
		w.add_player(0, w.bot_name(), true)
	_check(w.players.size() == 4 and w.free_home() == -1, "four seats, all taken")
	var bots: Array = w.players.keys().filter(func(id: int) -> bool: return WorldSim.is_bot_id(id))
	_check(bots.size() == 3 and bots.all(func(id: int) -> bool: return id == WorldSim.bot_id(int(w.players[id]["home"]))), "three bots with their castle's id")
	var names := {}
	for p: Dictionary in w.players.values():
		names[p["name"]] = true
	_check(names.size() == 4, "every bot has its own name")
	# A friend takes a bot's seat: same knight, same name, his id.
	var bid: int = bots[0]
	var bot: Dictionary = w.players[bid]
	bot["inv"]["gold"] = 321
	var bname: String = bot["name"]
	var q := w.rekey(bid, 500)
	_check(q == bot and w.players.has(500) and not w.players.has(bid) and not bool(q["bot"]) and q["name"] == bname and int(q["inv"]["gold"]) == 321, "a friend takes over a bot and keeps its knight and name")
	# He leaves in the middle of a duel: the computer plays him, and the fight knows.
	var other: Dictionary = w.players[1]
	q["pos"] = Vector2(4000, 3600)
	other["pos"] = Vector2(4030, 3600)
	q["protect_until"] = 0.0
	other["protect_until"] = 0.0
	_press(other)
	var ev := _run(w, 0.1)
	var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
	w.rekey(500, bid)
	_check(bool(w.players[bid]["bot"]) and w.fight_entries(fid).any(func(e: Dictionary) -> bool: return int(e["id"]) == bid and bool(e["bot"])), "a player who leaves becomes a bot, also in his fight")
	w.end_fight(fid, 1)
	_check(int(w.players[bid]["state"]) == WorldSim.PState.DEAD and (w.loot_offer(1)["source"] as Dictionary)["player"] == bid, "the bot loses the duel and can be looted")


## A bot alone on the map for a while, fights decided as between bots (MapBot.auto_fight): it goes into lairs,
## takes their loot and spends its gold.
func _bot_plays() -> void:
	var w := WorldSim.new(11)
	var p := w.add_player(0, w.bot_name(), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var fights := 0
	var won := 0
	var start: Vector2 = p["pos"]
	var far := 0.0
	for i in int(900.0 / 0.05):
		MapBot.think(w, p, 0.05)
		for e: Dictionary in w.step(0.05):
			if e["type"] == "fight_start":
				fights += 1
				var r := MapBot.auto_fight(w, int(e["fight"]), rng)
				won += 1 if int(r["winner"]) == int(p["id"]) else 0
				w.end_fight(int(e["fight"]), int(r["winner"]), r["potions_left"])
		far = maxf(far, (p["pos"] as Vector2).distance_to(start))
	print("  bot: state %d, %d fights, %d won, gold %d, gear %s/%s/%s, stones %s, potions %d" % [int(p["state"]), fights, won,
		int(p["inv"]["gold"]), p["inv"]["armour"], p["inv"]["weapon"], p["inv"]["shield"], p["inv"]["stones"], int(p["inv"]["potions"])])
	_check(far > 1500.0 and fights >= 5, "the bot travels and fights lairs")
	_check(won > 0 and int(p["state"]) != WorldSim.PState.LOOT, "it wins some and is never stuck looting")
	_check(str(p["inv"]["armour"]) != "" or int(p["inv"]["gold"]) < 60, "it buys armour when it can")


func _save_and_resume() -> void:
	var w := WorldSim.new(5)
	var host := w.add_player(1, "Host")
	host["owner"] = "abc"
	for i in 3:
		w.add_player(0, w.bot_name(), true)
	for i in 400:
		for p: Dictionary in w.players.values():
			if bool(p["bot"]):
				MapBot.think(w, p, 0.05)
		for e: Dictionary in w.step(0.05):
			if e["type"] == "fight_start":
				w.end_fight(int(e["fight"]), int(e["players"][0]))
	host["inv"]["gold"] = 77
	host["inv"]["stones"] = ["palude"]
	# The host is in a lair fight when the game is saved.
	var l: Dictionary = w.lairs.filter(func(x: Dictionary) -> bool: return not bool(x["busy"]) and not bool(x["raided"]))[0]
	host["pos"] = l["pos"]
	w.set_input(1, Vector2.ZERO, int(host["interact_seq"]) + 1)
	var fev := _run(w, 0.05)
	_check(int(host["state"]) == WorldSim.PState.FIGHT, "the host is fighting when it saves")
	var meta := {"id": "test_save", "mode": "bot", "saved_at": 1.0, "seals": 1, "knights": [], "finished": false}
	_check(Saves.write("test_save", {"meta": meta, "world": w.save_data()}), "the game is written to a file")
	var back := Saves.read("test_save")
	Saves.remove("test_save")
	_check(not back.is_empty() and str(back["meta"]["mode"]) == "bot", "and read back")
	var r = WorldSim.from_save(back["world"])
	_check(r.players.size() == 4 and r.players.keys().all(func(id: int) -> bool: return WorldSim.is_bot_id(id)), "every knight comes back as a bot until its player joins")
	var me: Dictionary = r.knight_of("abc")
	_check(not me.is_empty() and me["name"] == "Host" and int(me["inv"]["gold"]) == 77 and me["inv"]["stones"] == ["palude"], "the host's knight is found by its owner, with gold and Seals")
	_check(int(me["state"]) == WorldSim.PState.FREE and not bool(r.lairs[int(l["id"])]["busy"]) and (me["pos"] as Vector2) == (l["pos"] as Vector2), "a fight in progress is not saved: the knight waits in front of the lair, free")
	_check(absf(r.time - w.time) < 0.001 and r.towns == w.towns and r.lairs.size() == w.lairs.size() and r._next_fight == w._next_fight, "time, towns and lairs are the same")
	_check(r.rng.randi() == w.rng.randi(), "the random draws carry on where they were")
	var q = r.rekey(int(me["id"]), 1)
	_check(not q.is_empty() and not bool(q["bot"]) and r.players.has(1), "the host takes his knight back")
	# Steam (scripts/profile.gd): the id becomes "steam:<account>|<code of the computer>"; a game saved
	# before Steam still finds the player by the code, and one saved with Steam by the account alone.
	_check(not r.knight_of("steam:76561198000000001|abc").is_empty(), "with Steam, the host still finds the knight saved with his old code")
	_check(WorldSim.same_owner("steam:7656|abc", "steam:7656|zzz"), "the same Steam account on another computer is the same player")
	_check(not WorldSim.same_owner("steam:7656|abc", "steam:9999|xyz") and not WorldSim.same_owner("", ""), "different accounts and empty ids never match")
	_check(fev.size() > 0, "the fight had started")


func _hardcore() -> void:
	print("hardcore: lives and crosses")
	var w := WorldSim.new(7)
	w.lives_max = 2
	var a := w.add_player(10, "A")
	var b := w.add_player(11, "B")
	_check(int(a["lives"]) == 2, "a knight starts with the game's lives")
	a["inv"]["gold"] = 40
	a["inv"]["weapon"] = "spada"
	a["inv"]["stones"] = ["monti"]
	var duel := func() -> Array:
		a["state"] = WorldSim.PState.FREE
		b["state"] = WorldSim.PState.FREE
		a["protect_until"] = 0.0
		b["protect_until"] = 0.0
		a["pos"] = Vector2(4000, 1500)
		b["pos"] = Vector2(4030, 1500)
		_press(b)
		var ev := _run(w, 0.1)
		var fid: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "fight_start")[0]["fight"]
		return w.end_fight(fid, 11)
	duel.call()
	_check(int(a["lives"]) == 1 and int(a["state"]) == WorldSim.PState.DEAD and w.graves.is_empty(), "a defeat costs a life, he wakes again")
	w.finish_loot(11, {})
	var ev: Array = duel.call()
	_check(int(a["lives"]) == 0 and int(a["state"]) == WorldSim.PState.OUT, "the last life: he falls for good")
	_check(ev.any(func(e: Dictionary) -> bool: return e["type"] == "eliminated" and int(e["player"]) == 10), "eliminated event")
	_check(w.graves.size() == 1 and int(w.graves[0]["inv"]["gold"]) > 0 and str(w.graves[0]["inv"]["weapon"]) == "spada" \
		and w.graves[0]["inv"]["stones"] == ["monti"], "a cross with all he had")
	_check(str(a["inv"]["weapon"]) == "" and int(a["inv"]["gold"]) == 0, "he keeps nothing")
	_check(int(b["state"]) == WorldSim.PState.LOOT and b["loot_from"].has("grave"), "the winner loots his cross")
	var took := w.finish_loot(11, {"gold": 5})
	_check(int(took.get("gold", 0)) == 5, "and takes from it")
	_run(w, WorldSim.RESPAWN_TIME + 1.0)
	_check(int(a["state"]) == WorldSim.PState.OUT, "one fallen for good never wakes")
	# Another knight comes by and robs the cross.
	var c := w.add_player(12, "C")
	c["pos"] = w.graves[0]["pos"]
	c["protect_until"] = 0.0
	b["pos"] = Vector2(9000, 9000)
	_press(c)
	ev = _run(w, 0.1)
	_check(int(c["state"]) == WorldSim.PState.LOOT and ev.any(func(e: Dictionary) -> bool: return e["type"] == "grave_loot"), "E by a cross loots it")
	var pile: Dictionary = w.loot_offer(12)["pile"]
	_check((pile["gear"] as Array).has("spada"), "what he wore is there to take")
	took = w.finish_loot(12, {"items": [{"item": "spada", "x": -1, "y": -1}]})
	_check((took["items"] as Array).has("spada") and str(w.graves[0]["inv"]["weapon"]) == "", "his sword is gone from the cross")
	var left: Dictionary = w.graves[0]["inv"]
	for k: String in ["gold", "potions", "forza", "vigore", "chest"]:
		left[k] = 0
	for k: String in WorldSim.WORN_SLOTS:
		left[k] = ""
	left["stones"] = []
	left["pack"] = []
	_check(bool(w.public_graves()[0]["empty"]), "robbed bare, the cross shows empty")
	_check(w.grave_near(c) == -1, "an empty cross is not looted again")
	var back := WorldSim.from_save(w.save_data())
	_check(back.lives_max == 2 and back.graves.size() == 1 and back.players.values().any(func(q: Dictionary) -> bool: return q["name"] == "A" and int(q["lives"]) == 0 and int(q["state"]) == WorldSim.PState.OUT), "lives and crosses are saved")
	var n := WorldSim.new(7)
	n.add_player(10, "A")
	n.end_fight(-1, 0)
	_check(n.lives_max == 0, "without hardcore lives are not counted")


## The Castellano's alley: a lesson and a weapon trial against the white knight, from a castle only,
## nothing won or lost; the lesson's steps follow what the pupil does in the arena.
func _castellano() -> void:
	print("castellano")
	var w := WorldSim.new(5)
	var a := w.add_player(10, "A")
	a["buffs"]["forza"] = true
	var gold := int(a["inv"]["gold"])
	var ev := w.start_training(10, "lezione")
	_check(not ev.is_empty() and ev["kind"] == "lezione", "at his castle he can ask for the lesson")
	_check(int(a["state"]) == WorldSim.PState.FIGHT, "he is in the arena")
	_check(w.start_training(10, "prova").is_empty(), "not twice at once")
	var es := w.fight_entries(int(ev["fight"]))
	var white: Dictionary = es.filter(func(e: Dictionary) -> bool: return int(e["id"]) == WorldSim.TRAINER_ID)[0]
	var mine: Dictionary = es.filter(func(e: Dictionary) -> bool: return int(e["id"]) == 10)[0]
	_check(es.size() == 2 and int(white["color"]) == WorldSim.TRAINER_COLOR and bool(white["tutor"]), "a white knight who teaches")
	_check(float(white["power"]) == 0.0 and float(white["max_hp"]) >= 10000.0, "his blows do not hurt, he does not fall")
	_check(absf(float(mine["power"]) - WorldSim.knight_stats(a["inv"], {}, false, {})["power"]) < 0.001, "the potions drunk do not count in the alley")
	w.end_fight(int(ev["fight"]), WorldSim.TRAINER_ID)
	_check(int(a["state"]) == WorldSim.PState.FREE and int(a["inv"]["gold"]) == gold, "losing to him costs nothing")
	_check(bool(a["buffs"]["forza"]), "the potions wait for the next real fight")
	var ev2 := w.start_training(10, "prova")
	var foe: Dictionary = w.fight_entries(int(ev2["fight"])).filter(func(e: Dictionary) -> bool: return int(e["id"]) == WorldSim.TRAINER_ID)[0]
	_check(not bool(foe.get("tutor", false)) and float(foe["power"]) > 0.0 and bool(foe["bot"]), "in a trial he fights for real")
	w.end_fight(int(ev2["fight"]), 10)
	_check(int(a["state"]) == WorldSim.PState.FREE and w.loot_offer(10).is_empty(), "beating him: no loot, back in the courtyard")
	a["pos"] = WorldSim.CASTLES[(int(a["home"]) + 1) % WorldSim.CASTLES.size()]
	_check(w.shop_at(a["pos"]) >= WorldSim.CASTLE_SHOP and w.start_training(10, "lezione").is_empty(),
		"in another house's castle, no Castellano")
	a["pos"] = w.lairs[0]["pos"]
	_check(w.start_training(10, "lezione").is_empty(), "away from a castle, no Castellano")
	# The lesson: each step waits for the pupil to do it.
	var arena := ArenaSim.new()
	arena.add_fighter(10, "A")
	arena.add_fighter(WorldSim.TRAINER_ID, "B")
	var l := Lezione.new()
	l.arena = arena
	l.pupil = 10
	var frame := {}
	l.think(WorldSim.TRAINER_ID, frame, 0.1)
	_check(l.said == ["inizio"], "he starts with the first step")
	l.said.clear()
	l.think(WorldSim.TRAINER_ID, frame, 1.5)
	var hit := {"type": "hit", "attacker": 10, "target": WorldSim.TRAINER_ID, "attack": "fendente"}
	l.hear([hit])
	_check(l.current() == "inizio" and l.said.is_empty(), "one blow is not enough")
	l.hear([hit])
	_check(l.said.size() == 1 and str(l.said[0]).begins_with("bene"), "two blows: he praises")
	l.said.clear()
	arena.time += Lezione.NEXT_AFTER + 0.1
	l.think(WorldSim.TRAINER_ID, frame, 0.1)
	_check(l.current() == "combo" and l.said == ["combo"], "then the next step")
	l.think(WorldSim.TRAINER_ID, frame, 1.5)
	l.hear([hit])
	_check(l.current() == "combo" and l.said.size() == 1, "a plain blow is no combo")
	l.hear([{"type": "hit", "attacker": 10, "target": WorldSim.TRAINER_ID, "attack": "rovescio"}])
	_check(l.said.size() == 2, "the second blow of a chain is")
	# The dodge: a roll while his blow is in the air counts, even out of reach (no "dodge" event).
	l._go(Lezione.STEPS.find("schivata"))
	l.said.clear()
	var me: FighterSim = arena.fighters[WorldSim.TRAINER_ID]
	var him: FighterSim = arena.fighters[10]
	l.think(WorldSim.TRAINER_ID, frame, 1.5)
	me.state = FighterSim.State.WINDUP
	him.state = FighterSim.State.DODGE
	l.think(WorldSim.TRAINER_ID, frame, 0.05)
	me.state = FighterSim.State.RECOVER
	him.state = FighterSim.State.IDLE
	l.think(WorldSim.TRAINER_ID, frame, 0.05)
	_check(l.said.size() == 1 and str(l.said[0]).begins_with("bene"), "a roll under his blow: the dodge is done")
	for id: String in Lezione.STEPS + Lezione.PRAISE + CastellanoTesti.AFTER_LESSON + ["offerta", "menu", "rifiuto", "dopo_prova"]:
		_check(CastellanoTesti.LINES.has(id) and ResourceLoader.exists(CastellanoTesti.VOICE % id), "line %s is written and said (in English)" % id)
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lingue/en.json"))
	for id: String in CastellanoTesti.LINES:
		_check(en.has(CastellanoTesti.LINES[id]), "line %s has its English subtitle" % id)
	for id: String in CastellanoTesti.HINTS:
		_check(en.has(CastellanoTesti.HINTS[id]), "hint %s has its English" % id)
	for id: String in CastellanoTesti.PAD_HINTS:
		_check(en.has(CastellanoTesti.PAD_HINTS[id]), "pad hint %s has its English" % id)
	var was_pad := Controls.pad
	Controls.pad = false
	_check(CastellanoTesti.hint("spalle").contains("Shift + A / D"), "stepping back: Shift and only left / right")
	_check(CastellanoTesti.hint("affondo").contains(Controls.key("attack")), "on the keyboard the hint names the key")
	Controls.pad = true
	Controls.pad_kind = "ps"
	_check(CastellanoTesti.hint("affondo") == "■: affondo" and CastellanoTesti.hint("schivata").begins_with("✕"), "on a PlayStation pad, its symbols")
	Controls.pad_kind = "xbox"
	_check(CastellanoTesti.hint("spallata").begins_with("B:") and not CastellanoTesti.hint("spalle").contains("{"), "on an Xbox pad, its letters, nothing left unfilled")
	Controls.pad = was_pad

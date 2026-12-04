extends RefCounted
## A rival knight played by the server on the map: it fights lairs a little above its strength,
## goes home to buy better gear when it has the money, asks the taverns about the Seals it is
## missing and takes them to the Observatory. In the arena it fights with bot_brain.gd.
## It only sees what a player could (public lairs, its own rumours and what a shop sells).
## Its memory lives in p["bot_mem"], so a saved game keeps it.
##
## Rival players, by difficulty (difficulty.gd): on easy it never goes after them, only lairs; on
## medium it hunts down a player who carries a Seal or more; on hard it also attacks any player
## who comes within SIGHT. Bots never duel each other.

const WorldSim = preload("res://scripts/world_sim.gd")
const Pack = preload("res://scripts/pack.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

const THINK_EVERY := 1.5          # seconds between two choices of where to go
const ARRIVE := 70.0              # this close to a lair entrance it goes in
const STUCK_TIME := 1.2           # not moving this long while walking: it steps aside
const ARMOUR_RANK := ["", "cuoio", "maglia", "piastre"]
const WEAPON_RANK := ["", "spada", "mazza", "ascia", "spadone"]
const SHIELD_RANK := ["", "scudo", "scudo_ferro"]
const HEALING_WANTED := 2
const LOST_AVOID := 180.0         # a lair that just beat it is left alone this long
## Fights with bots only are not played in the arena (nobody watches them): they are decided
## from the knights' strength. NEED: the strength that wins half the time at each lair level.
const NEED := {1: 0.85, 2: 1.3, 3: 1.75, 4: 2.2}   # 4: the guardian of the Observatory
const SLOPE := 1.2
const CURE_HELP := 0.16           # a healing potion drunk before the fight (more life)
const BUFF_HELP := 0.1            # strength or vigour drunk before it
## With friends (weak = true) a bot knight's chance against a lair or the guardian, times this: it
## takes the Seals slowly and is not the one who wins the game.
const WEAK_CHANCE := 0.55
const HUNT_RADIUS := 3000.0       # medium and hard: how far it rides after a player carrying Seals
const SIGHT := 800.0              # hard: a player this close is attacked, Seals or not


static func memory(p: Dictionary) -> Dictionary:
	if not p.has("bot_mem"):
		p["bot_mem"] = {"goal": {}, "think": 0.0, "tried": [], "last_pos": p["pos"], "still": 0.0,
			"aside": 0.0, "aside_dir": 1, "shopped_at": -1, "lost": {}}
	return p["bot_mem"]


## One server step for a bot knight: sets p["move"] / p["interact_seq"] or acts directly
## (loot, equip, buy, drink) through the same WorldSim calls a player's requests use.
## level: the difficulty (difficulty.gd LEVELS key), for whether it goes after players.
static func think(sim: WorldSim, p: Dictionary, delta: float, level: String = "medio") -> void:
	var m := memory(p)
	match int(p["state"]):
		WorldSim.PState.LOOT:
			_loot(sim, p)
			return
		WorldSim.PState.FREE:
			pass
		_:
			p["move"] = Vector2.ZERO
			m["goal"] = {}
			return
	var pid := int(p["id"])
	var sid := sim.shop_at(p["pos"])
	if sid >= 0 and sid != int(m["shopped_at"]):
		m["shopped_at"] = sid
		m["no_shop_until"] = sim.time + 30.0   # whatever it could not buy, not straight back
		_shop(sim, p, sid)
	elif sid < 0:
		m["shopped_at"] = -1
	_wear_best(sim, pid, p)
	m["think"] = float(m["think"]) - delta
	if float(m["think"]) <= 0.0 or not _goal_ok(sim, p, m["goal"]):
		m["think"] = THINK_EVERY
		m["goal"] = _choose(sim, p, level)
	var goal: Dictionary = m["goal"]
	if goal.is_empty():
		p["move"] = Vector2.ZERO
		return
	var pos: Vector2 = p["pos"]
	if goal["kind"] == "knight":   # it moves: ride at where he is now
		goal["pos"] = sim.players[int(goal["id"])]["pos"]
		if not sim.foe_near(p).is_empty() and int(sim.foe_near(p)["id"]) == int(goal["id"]):
			p["move"] = Vector2.ZERO
			p["interact_seq"] = int(p["interact_seq"]) + 1
			m["goal"] = {}
			return
	var to: Vector2 = goal["pos"]
	var d := pos.distance_to(to)
	if goal["kind"] == "lair" and d <= ARRIVE:
		_before_fight(sim, pid, p, int(goal["level"]))
		p["move"] = Vector2.ZERO
		p["interact_seq"] = int(p["interact_seq"]) + 1
		m["goal"] = {}
		return
	if goal["kind"] == "horse" and d <= WorldSim.HORSE_RADIUS * 0.6:
		p["interact_seq"] = int(p["interact_seq"]) + 1
		m["goal"] = {}
		return
	var dir := (to - pos).normalized()
	# Stuck against a lair's trunk: walk sideways for a moment.
	if (pos - (m["last_pos"] as Vector2)).length() < 20.0 * delta:
		m["still"] = float(m["still"]) + delta
	else:
		m["still"] = 0.0
	m["last_pos"] = pos
	if float(m["still"]) > STUCK_TIME:
		m["still"] = 0.0
		m["aside"] = 1.0
		m["aside_dir"] = -int(m["aside_dir"])
	if float(m["aside"]) > 0.0:
		m["aside"] = float(m["aside"]) - delta
		dir = (dir + dir.orthogonal() * int(m["aside_dir"]) * 1.5).normalized()
	p["move"] = dir if d > 8.0 else Vector2.ZERO


## How strong it is in the arena: 1 = a knight with sword and nothing else.
static func strength(inv: Dictionary) -> float:
	var w: Dictionary = WorldSim.WEAPONS.get(str(inv.get("weapon", "spada")), WorldSim.BARE_HANDS)
	return WorldSim.knight_hp(inv) / 100.0 * float(w["power"])


## The highest lair level it dares to fight.
static func max_level(inv: Dictionary) -> int:
	var s := strength(inv)
	if s >= 1.65:
		return 3
	if s >= 1.2:
		return 2
	return 1


static func _goal_ok(sim: WorldSim, p: Dictionary, goal: Dictionary) -> bool:
	if goal.is_empty():
		return false
	match str(goal["kind"]):
		"lair":
			var l: Dictionary = sim.lairs[int(goal["id"])]
			return not bool(l["busy"]) and sim.shut_for(l) <= 0.0 and not bool(l.get("gone", false))
		"horse":
			return sim.horses.any(func(h: Dictionary) -> bool: return int(h["id"]) == int(goal["id"]) and WorldSim.can_take_horse(p, h))
		"knight":
			var q: Dictionary = sim.players.get(int(goal["id"]), {})
			return not q.is_empty() and not sim.is_protected(q)
	return true


static func _choose(sim: WorldSim, p: Dictionary, level: String = "medio") -> Dictionary:
	var inv: Dictionary = p["inv"]
	var pos: Vector2 = p["pos"]
	var stones: Array = inv["stones"]
	if stones.size() >= WorldSim.ZONES.size():
		return {"kind": "observatory", "pos": WorldSim.OBSERVATORY}
	var prey := _prey(sim, p, level)
	if not prey.is_empty():
		return {"kind": "knight", "id": prey["id"], "pos": prey["pos"]}
	# An abandoned horse close by.
	if not bool(inv.get("horse", false)):
		for h: Dictionary in sim.horses:
			if pos.distance_to(h["pos"]) < 900.0 and WorldSim.can_take_horse(p, h):
				return {"kind": "horse", "id": h["id"], "pos": h["pos"]}
	# Money for something better: to the nearest shop that sells it.
	var want := _shopping_list(sim, inv)
	if not want.is_empty() and sim.time >= float(memory(p).get("no_shop_until", 0.0)):
		var shop := _nearest_shop_with(sim, pos, want)
		if not shop.is_empty():
			return shop
	var top := max_level(inv)
	var best: Dictionary = {}
	var best_score := INF
	for l: Dictionary in sim.lairs:
		if bool(l["busy"]) or sim.shut_for(l) > 0.0 or bool(l.get("gone", false)) or int(l["level"]) > top:
			continue
		if sim.time < float((memory(p)["lost"] as Dictionary).get(str(l["id"]), -INF)) + LOST_AVOID:
			continue
		var score := pos.distance_to(l["pos"]) / (0.6 + 0.4 * int(l["level"]))
		var zone: String = l["zone"]
		if not stones.has(zone) and _may_hold_seal(p, l):
			score *= 0.35
		if best.is_empty() or score < best_score:
			best_score = score
			best = l
	if best.is_empty():
		return {}
	return {"kind": "lair", "id": best["id"], "pos": best["pos"], "level": best["level"]}


## The player it goes after now ({} if none): see the top of this file.
static func _prey(sim: WorldSim, p: Dictionary, level: String) -> Dictionary:
	if level == "facile":
		return {}
	var pos: Vector2 = p["pos"]
	var best: Dictionary = {}
	var best_d := INF
	for q: Dictionary in sim.players.values():
		if bool(q.get("bot", false)) or sim.is_protected(q):
			continue
		var d := pos.distance_to(q["pos"])
		var seals := not (q["inv"]["stones"] as Array).is_empty()
		if (seals and d <= HUNT_RADIUS) or (Difficulty.is_hard(level) and d <= SIGHT):
			if d < best_d:
				best_d = d
				best = q
	return best


## Could this lair hold the Seal of its zone, from what the taverns told it and what it found?
static func _may_hold_seal(p: Dictionary, l: Dictionary) -> bool:
	if int(l["level"]) < 2 or (memory(p)["tried"] as Array).has(int(l["id"])):
		return false
	var r: Dictionary = p["rumours"].get(str(l["zone"]), {})
	match int(r.get("level", 0)):
		0:
			return true
		1:
			return _half(l) == str(r["half"])
		2:
			return _half(l) == str(r["half"]) and int(l["level"]) == int(r["lair_level"])
	return int(l["id"]) == int(r["lair"])


static func _half(l: Dictionary) -> String:
	var rect := WorldSim.zone_rect(str(l["zone"]))
	return "ovest" if (l["pos"] as Vector2).x < rect.get_center().x else "est"


static func _rank(item: String) -> int:
	if WorldSim.RINGS.has(item):   # any ring beats none, an epic one beats a plain one
		return 2 if WorldSim.is_epic(item) else 1
	if WorldSim.is_epic(item):     # epic gear beats every plain piece
		return 10 + _rank(WorldSim.base_item(item))
	for ranks: Array in [ARMOUR_RANK, WEAPON_RANK, SHIELD_RANK]:
		if ranks.has(item):
			return ranks.find(item)
	return 0


## Is `item` better than what it wears in that slot? (No greatsword over a shield: it keeps both hands busy.)
static func _better(inv: Dictionary, item: String) -> bool:
	var slot := WorldSim.gear_slot(item)
	if slot == "" or WorldSim.two_handed(item):
		return false
	if slot == "shield" and WorldSim._two_hands(inv):
		return false
	if slot == "ring":   # a free finger, or one with a worse ring
		return _rank(item) > mini(_rank(str(inv.get("ring", ""))), _rank(str(inv.get("ring2", ""))))
	return _rank(item) > _rank(str(inv.get(slot, "")))


## What it would buy now with its gold, most wanted first.
static func _shopping_list(_sim: WorldSim, inv: Dictionary) -> Array:
	var gold := int(inv["gold"])
	var out: Array = []
	for item: String in ["piastre", "maglia", "cuoio", "ascia", "mazza", "scudo_ferro"]:
		if _better(inv, item) and int(WorldSim.GOODS[item]["price"]) <= gold:
			out.append(item)
			break
	return out


static func _nearest_shop_with(sim: WorldSim, pos: Vector2, want: Array) -> Dictionary:
	var item: String = want[0]
	var home := WorldSim.CASTLES[0]
	var best: Dictionary = {}
	var best_d := INF
	for i in WorldSim.CASTLES.size():
		var c: Vector2 = WorldSim.CASTLES[i]
		if pos.distance_to(c) < best_d:
			best_d = pos.distance_to(c)
			home = c
	best = {"kind": "shop", "pos": home}
	for t: Dictionary in sim.towns:
		var info := sim.shop_info(int(t["id"]))
		for g: Dictionary in info.get("goods", []):
			if g["item"] == item and int(g["stock"]) != 0 and pos.distance_to(t["pos"]) < best_d:
				best_d = pos.distance_to(t["pos"])
				best = {"kind": "shop", "pos": t["pos"]}
	return best


static func _shop(sim: WorldSim, p: Dictionary, sid: int) -> void:
	var pid := int(p["id"])
	var inv: Dictionary = p["inv"]
	var info := sim.shop_info(sid)
	var goods := {}
	for g: Dictionary in info.get("goods", []):
		if int(g["stock"]) != 0:
			goods[g["item"]] = int(g["price"])
	for item: String in ["piastre", "maglia", "cuoio", "ascia", "mazza", "scudo_ferro", "scudo"]:
		if goods.has(item) and _better(inv, item) and int(inv["gold"]) >= int(goods[item]):
			if bool(sim.buy(pid, item)["ok"]):
				_wear_best(sim, pid, p)
	while goods.has("cura") and int(inv["potions"]) < HEALING_WANTED and int(inv["gold"]) >= int(goods["cura"]) + 20:
		if not bool(sim.buy(pid, "cura")["ok"]):
			break
	if goods.has("voce") and (inv["stones"] as Array).size() < WorldSim.ZONES.size() \
			and int(inv["gold"]) >= int(goods["voce"]) + 30:
		sim.buy(pid, "voce")
	if goods.has("cavallo") and not bool(inv.get("horse", false)) and int(inv["gold"]) >= int(goods["cavallo"]) + 80:
		sim.buy(pid, "cavallo")
	if goods.has("forza") and int(inv["forza"]) == 0 and int(inv["gold"]) >= int(goods["forza"]) + 120:
		sim.buy(pid, "forza")


## Puts on any piece in the pack better than what it wears, and leaves the worse ones behind
## (a bot never sells, and old gear would fill its pack).
static func _wear_best(sim: WorldSim, pid: int, p: Dictionary) -> void:
	var inv: Dictionary = p["inv"]
	var pack := Pack.items(inv)
	for i in range(pack.size() - 1, -1, -1):
		if i < pack.size() and _better(inv, str(pack[i]["item"])):
			sim.equip(pid, i)
	for i in range(pack.size() - 1, -1, -1):
		var item := str(pack[i]["item"])
		if WorldSim.gear_slot(item) != "" and not _better(inv, item):
			pack.remove_at(i)


## Strength or vigour before a tougher lair.
static func _before_fight(sim: WorldSim, pid: int, p: Dictionary, level: int) -> void:
	if level < 2:
		return
	for item: String in ["cura", "forza", "vigore"]:
		if int(p["inv"].get(WorldSim.POTION_KEY[item], 0)) > 0 and not bool(p["buffs"].get(item, false)):
			sim.drink(pid, item)


## Takes the Seals, the chest, the gear it would wear, healing potions, then gold.
static func _loot(sim: WorldSim, p: Dictionary) -> void:
	var offer := sim.loot_offer(int(p["id"]))
	if offer.is_empty():
		return
	var pile: Dictionary = offer["pile"]
	var inv: Dictionary = p["inv"]
	var source: Dictionary = offer["source"]
	if source.has("lair"):
		var l: Dictionary = sim.lairs[int(source["lair"])]
		if not (pile["stones"] as Array).has(str(l["zone"])):
			(memory(p)["tried"] as Array).append(int(l["id"]))
	var want := {"stones": (pile["stones"] as Array).filter(func(z: String) -> bool: return not (inv["stones"] as Array).has(z)),
		"chest": 1 if int(pile["chest"]) > 0 and int(inv["chest"]) == 0 else 0, "items": [], "gold": int(pile["gold"])}
	for item: String in pile["gear"]:
		if _better(inv, item):
			(want["items"] as Array).append({"item": item, "x": -1, "y": -1})
	for item: String in ["forza", "vigore"]:
		if int(pile.get(item, 0)) > 0:
			(want["items"] as Array).append({"item": item, "x": -1, "y": -1})
	for i in mini(int(pile["potions"]), maxi(0, HEALING_WANTED + 1 - int(inv["potions"]))):
		(want["items"] as Array).append({"item": "cura", "x": -1, "y": -1})
	sim.finish_loot(int(p["id"]), want)
	_wear_best(sim, int(p["id"]), p)


## A fight with no player in it, decided at once: {"winner", "potions_left", "duration"}.
## A lair: the knight's chance grows with his strength over the lair's level, the healing
## potions he drinks and the strength / vigour he drank before. A duel between two bots:
## the stronger one is more likely to win.
static func auto_fight(sim: WorldSim, fid: int, rng: RandomNumberGenerator, weak := false) -> Dictionary:
	var entries := sim.fight_entries(fid)
	var knights: Array = entries.filter(func(e: Dictionary) -> bool: return str(e.get("kind", "")).is_empty())
	var monsters: Array = entries.filter(func(e: Dictionary) -> bool: return not str(e.get("kind", "")).is_empty())
	var potions_left := {}
	if monsters.is_empty():
		var a: Dictionary = sim.players[int(knights[0]["id"])]
		var b: Dictionary = sim.players[int(knights[1]["id"])]
		var sa := strength(a["inv"]) * (1.0 + BUFF_HELP * _buffs(a))
		var sb := strength(b["inv"]) * (1.0 + BUFF_HELP * _buffs(b))
		var w := a if rng.randf() < sa / (sa + sb) else b
		return {"winner": int(w["id"]), "potions_left": potions_left, "duration": rng.randf_range(15.0, 35.0)}
	var p: Dictionary = sim.players[int(knights[0]["id"])]
	var guardian: bool = sim._fights[fid]["kind"] in ["guardian", "drago"]   # the dragon is as hard as the guardian
	var lv := 4 if guardian else int(sim.lairs[int(sim._fights[fid]["lair"])]["level"])
	var chance := 0.5 + (strength(p["inv"]) - float(NEED[lv])) * SLOPE + BUFF_HELP * _buffs(p) \
		+ (CURE_HELP if bool(p["buffs"].get("cura", false)) else 0.0)
	if weak:
		chance *= WEAK_CHANCE
	var won := rng.randf() < clampf(chance, 0.05 if weak else 0.08, 0.93)
	if not won and not guardian:
		(memory(p)["lost"] as Dictionary)[str(sim._fights[fid]["lair"])] = sim.time
	return {"winner": int(p["id"]) if won else int(monsters[0]["id"]), "potions_left": potions_left,
		"duration": rng.randf_range(12.0, 22.0) * (1.0 + 0.5 * (lv - 1))}


static func _buffs(p: Dictionary) -> int:
	return (1 if bool(p["buffs"]["forza"]) else 0) + (1 if bool(p["buffs"]["vigore"]) else 0)

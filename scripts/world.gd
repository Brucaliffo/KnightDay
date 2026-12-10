extends Node
const ResFile = preload("res://scripts/res_file.gd")
const Lingua = preload("res://scripts/lingua.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
## The shared map over the network. On the server it runs WorldSim, opens a fight in the
## arena (game.gd) when the map says so and feeds the result back. Every client gets
## everybody's position, but only its own inventory: nobody knows who carries the Seals.
## Same path (/root/Main/World) on every peer; all map RPCs live in this script.

const WorldSim = preload("res://scripts/world_sim.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const Pack = preload("res://scripts/pack.gd")
const WorldView = preload("res://scripts/world_view.gd")
const MapBot = preload("res://scripts/map_bot.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const Saves = preload("res://scripts/saves.gd")
const Profile = preload("res://scripts/profile.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Settings = preload("res://scripts/settings.gd")
const Demo = preload("res://scripts/demo.gd")
const AUTOSAVE_EVERY := 120.0
const RESUME_GRACE := 60.0         # a resumed game: friends' knights wait this long for them

const PUBLIC_INTERVAL := 1.0 / 15.0
const PRIVATE_INTERVAL := 0.25

var game: Node = null            # the arena node (game.gd)
var dedicated: bool = false
var use_bot: bool = false
var lag_ms: int = 0

# Server
var sim: WorldSim = null
var _next_painting := {}          # land -> which of its paintings the next fight there takes (_fight_location)
var _pub_accum: float = 0.0
var _priv_accum: float = 0.0

# Client
var names: Dictionary = {}       # peer id -> name
var towns: Array = []            # outposts: {id, name, pos, zone, merchants} (goods only when inside)
var lairs: Array = []            # public lair info
var horses: Array = []           # abandoned horses: {id, pos}
var graves: Array = []           # hardcore: the crosses of knights fallen for good {id, pos, name, home, empty}
var _graves_sent: Array = []     # server: what the clients were last told
var others: Array = []           # public player rows (see WorldSim.public_players)
var dragon: Dictionary = {}      # the dragon as last heard (WorldSim.public_dragon), {} while away
var dragon_at: float = 0.0       # when it was heard (_now()), to move it on between updates
var _force_dragon := false       # DRAGO=1 (test): the dragon is heard as soon as the host is in
var me: Dictionary = {}          # my private state: inv, state, protect, respawn, budget, offer
var log_lines: Array = []        # recent messages for the HUD
var view: WorldView = null
var _interact_seq: int = 0
var _loot_sent: bool = false
var _bot_target: int = -1
var director: Node = null        # the trailer's director (scripts/trailer.gd): it walks the knight


## Seconds before a raided lair (as received) opens again.
func shut_left(l: Dictionary) -> float:
	return maxf(0.0, float(l.get("open_at", 0.0)) - _now())


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _log(msg: String) -> void:
	print("[%s] %s" % ["server" if multiplayer.is_server() else "client %d" % multiplayer.get_unique_id(), msg])


# --- Setup --------------------------------------------------------------------

## --fight a,b*2,c: the host fights these monsters one after another (b*2: two of them, b*1: just one;
## no count: as the lair would send them), starting again
## whenever it is free (after the loot choice or the respawn). For trying monsters out.
var debug_fights: Array = []
var debug_once := false          # --una with --fight: only the first fight, then the map is free (trailer shots)
var _debug_next := 0


## "solo": alone on the map; "bot": against three bot knights; "amici": up to four players,
## bots in the empty seats (a friend who joins takes a bot's place, one who leaves becomes a bot).
var mode: String = "solo"
var _drawing: Array = []           # fight_start events of players, held while the knights draw their swords
var _queued: Array = []            # fight_start events asked for by an RPC (request_training), for the next step
var _auto: Array = []              # fights between bots only: {"fight", "at", "winner", "potions_left"}
var _rng := RandomNumberGenerator.new()
var _waiting: Array = []           # [peer id, name, owner] of friends waiting for a bot to leave a fight
## The saved game this is (user://partite/<save_id>.save); saving = false for test runs.
var save_id: String = ""
var saving: bool = true
var shooting := -1                # --riprese: Seals the host's knight starts with (-1: a normal game)
var shooting_weapon := "spada"    # --arma with --riprese: the knight's weapon
var shooting_strong := false      # --forte with --riprese: epic gear, and every potion on in every --fight
var shooting_seal := false        # --sigillo: the next --fight's lair or rival holds a Seal
var start_gold := -1              # --oro N: the host's knight starts a new game with N gold (-1: as usual)
var house_choice := -1            # the house the host chose on the house-selection screen (-1: by lot)
## With friends: how many bots the host let in from the waiting room (-1: one in every empty seat).
## A seat left empty stays free for a friend who comes in later.
var bots_max := -1
## With friends: the game's password ("" for none): a friend who comes in (now or later) must type it.
## Kept in the saved game, so it holds when the game is carried on.
var password := ""
## With friends: the difficulty the host chose in the waiting room. Fixed for the whole game (saved
## with it): nobody changes it afterwards, not even the host from his options.
var difficulty_choice := ""
var _save_accum: float = 0.0
var _demo_border_said := 0.0      # the demo's "other lands are shut" message: not again before this time
var _demo_end_for := 0            # the player who beat the demo's knight: the end shows once he is free
var _grace_until: float = -1.0


## saved: a game from Saves.read() to carry on ({} for a new one).
## reserved: friends from the waiting room ({name, owner}): a knight is kept for each (a bot
## standing still at its castle until they come in, a moment later).
func start_server(p_dedicated: bool, p_name: String, p_seed: int = 0, p_mode: String = "solo", saved: Dictionary = {}, reserved: Array = []) -> void:
	dedicated = p_dedicated
	mode = "amici" if dedicated else p_mode
	if saved.is_empty():
		sim = WorldSim.new(p_seed)
		save_id = Saves.new_id()
		if mode == "amici" or Difficulty.NAMES.has(difficulty_choice):   # friends, or --difficolta
			sim.difficulty = difficulty_choice if Difficulty.NAMES.has(difficulty_choice) else str(Settings.get_value("difficolta"))
		# Hardcore: the lives are fixed now, for the whole game (difficulty.gd "lives").
		sim.lives_max = int(Difficulty.of(difficulty()).get("lives", 0))
		for p: Dictionary in sim.players.values():
			p["lives"] = sim.lives_max
	else:
		sim = WorldSim.from_save(saved["world"])
		mode = str(saved["meta"]["mode"])
		save_id = str(saved["meta"]["id"])
		for p: Dictionary in sim.players.values():
			names[int(p["id"])] = p["name"]
		_log("game %s resumed (%s, %d knights)" % [save_id, mode, sim.players.size()])
		_grace_until = sim.time + RESUME_GRACE
		if mode == "amici" and sim.difficulty.is_empty():   # saved before it was fixed: fixed from now on
			sim.difficulty = str(Settings.get_value("difficolta"))
	game.fixed_difficulty = sim.difficulty
	game.friends = mode == "amici"
	sim.demo = Demo.on() and not dedicated
	if sim.demo:
		mode = "solo"   # the demo is played alone
	else:
		for b: Dictionary in sim.players.values().filter(func(q: Dictionary) -> bool: return bool(q.get("demo_boss", false))):
			sim.remove_player(int(b["id"]))   # a demo game carried on in the full game: his job is done
	multiplayer.peer_connected.connect(func(id: int) -> void: _log("peer_connected %d" % id))
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	game.match_finished.connect(_on_match_finished)
	_log("map ready: %d lairs" % sim.lairs.size())
	var clima := OS.get_environment("CLIMA")   # test: CLIMA=palude (rovine, foresta, monti) foretells it at once
	if WorldSim.WEATHERS.has(clima) and (not sim.demo or clima == WorldSim.DEMO_ZONE):
		var last := float(OS.get_environment("CLIMA_MINUTI")) * 60.0   # CLIMA_MINUTI=20: it lasts that long
		sim.force_weather(clima, 0.0 if not debug_fights.is_empty() else 3.0,   # with --fight: on from the first fight
			last if last > 0.0 else WorldSim.WEATHER_TIME.y)
	if OS.get_environment("DRAGO") != "" and not sim.demo:   # test: DRAGO=1 the dragon is heard at once
		_force_dragon = true
	if not dedicated:
		_build_view()
		_server_add(1, p_name, Profile.id())
		# Filming the trailer: full gear from the start. Also on a resumed game in a --fight test run
		# (never saved): to try a fight with a given weapon.
		if shooting >= 0 and (saved.is_empty() or not debug_fights.is_empty()):
			sim.shooting_kit(1, shooting, shooting_weapon)
			if shooting_strong:   # the Ruins' epic set, in the --arma weapon
				var inv: Dictionary = sim.players[1]["inv"]
				inv["armour"] = "piastre_rovine"
				if WorldSim.WEAPONS.has(str(inv["weapon"]) + "_rovine"):
					inv["weapon"] = str(inv["weapon"]) + "_rovine"
				if not str(inv["shield"]).is_empty():
					inv["shield"] = "scudo_rovine"
			sim.debug_seal = shooting_seal
			_log("riprese: kit completo (%s), %d Sigilli" % [shooting_weapon, shooting])
		if start_gold >= 0 and saved.is_empty():   # testing the shops: a full purse from the start
			sim.players[1]["inv"]["gold"] = start_gold
			_log("oro iniziale: %d" % start_gold)
	for r: Dictionary in reserved:
		if sim.knight_of(str(r["owner"])).is_empty() and sim.free_home() >= 0:
			var p := sim.add_player(0, str(r["name"]).strip_edges().left(16), true, int(r.get("home", -1)))
			p["owner"] = str(r["owner"])
			names[int(p["id"])] = p["name"]
	if not reserved.is_empty():
		_grace_until = sim.time + RESUME_GRACE
	if not saved.is_empty() and mode == "amici":
		bots_max = 0   # a saved game with friends keeps the knights it had: no new bots
	_fill_bots()
	save_now()


## The game's difficulty: fixed with friends, else the host's options (it may change between fights).
func difficulty() -> String:
	return sim.difficulty if sim != null and not sim.difficulty.is_empty() else str(Settings.get_value("difficolta"))


## Writes the game to its file (the host does it by itself: see AUTOSAVE_EVERY, the end of every
## fight, a player leaving, the victory and closing the window).
func save_now() -> void:
	if sim == null or not saving:
		return
	var knights: Array = []
	var seals := 0
	for p: Dictionary in sim.players.values():
		knights.append({"name": p["name"], "bot": str(p.get("owner", "")).is_empty(), "seals": (p["inv"]["stones"] as Array).size()})
		seals = maxi(seals, (p["inv"]["stones"] as Array).size())
	var meta := {"id": save_id, "mode": mode, "knights": knights, "seals": seals, "finished": sim.winner != 0,
		"saved_at": Time.get_unix_time_from_system(), "played": sim.time, "password": password,
		"host": Profile.id()}   # who hosts it: only he finds it in Continua / Carica
	if not Saves.write(save_id, {"meta": meta, "world": sim.save_data()}):
		_log("could not save the game %s" % save_id)
	_save_accum = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and sim != null:
		save_now()


func start_client(p_name: String) -> void:
	_build_view()
	register.rpc_id(1, p_name, Profile.id())


func _build_view() -> void:
	view = WorldView.new()
	view.world = self
	add_child(view)
	if intro and DisplayServer.get_name() != "headless":
		view.start_at_home()


# --- Server -------------------------------------------------------------------

## Bot knights in the empty seats (not when playing alone).
func _fill_bots() -> void:
	if mode == "solo":
		return
	var added := 0
	while sim.free_home() >= 0 and (bots_max < 0 or added < bots_max):
		added += 1
		var p := sim.add_player(0, sim.bot_name(), true)
		names[int(p["id"])] = p["name"]
		_log("bot %d '%s'" % [p["id"], p["name"]])
	receive_names.rpc(names)


## The bot seat a newcomer takes: one that nobody owns first, then one whose player is away;
## never while it is fighting. 0 when none is free now.
func _free_bot() -> int:
	var best := 0
	for p: Dictionary in sim.players.values():
		if bool(p.get("bot", false)) and not int(p["state"]) in [WorldSim.PState.FIGHT, WorldSim.PState.OUT]:   # not one fallen for good
			if str(p.get("owner", "")).is_empty():
				return int(p["id"])
			if best == 0:
				best = int(p["id"])
	return best


## A player arrives (owner: his profile id). He gets back his own knight if this game has one
## (a saved game), else a free castle, else a bot's seat with its knight and name.
func _server_add(id: int, p_name: String, owner: String = "") -> void:
	var clean := p_name.strip_edges().left(16)
	if clean.is_empty():
		clean = "Cavaliere %d" % (names.size() + 1)
	if id != 1 and mode != "amici":
		_log("%d refused: this game is not open to friends" % id)
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	var mine := sim.knight_of(owner)
	if not mine.is_empty() and bool(mine.get("bot", false)):
		if int(mine["state"]) == WorldSim.PState.FIGHT:
			_waiting.append([id, clean, owner])   # his knight is fighting (as a bot): wait for it
			_log("%d waits for his knight to come out of a fight" % id)
			receive_message.rpc_id(id, "Il tuo cavaliere sta combattendo: entri appena esce dalla tana.")
			return
		_take_seat(int(mine["id"]), id, owner)
		_tell([id], ["Bentornato, %s.", mine["name"]])
		return
	if sim.free_home() < 0:
		var bot := _free_bot()
		if bot == 0:
			if sim.players.values().any(func(q: Dictionary) -> bool: return bool(q.get("bot", false))):
				_waiting.append([id, clean, owner])   # every bot is fighting: wait for one to come out
				_log("%d waits for a bot seat" % id)
				receive_message.rpc_id(id, "Tutti i cavalieri stanno combattendo: entri appena uno esce dalla tana.")
			else:
				_log("map full, %d refused" % id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
			return
		var q := _take_seat(bot, id, owner)
		_tell([id], ["Prendi il posto di %s, con tutto quello che ha.", q["name"]])
		return
	var p := sim.add_player(id, clean, false, house_choice if id == 1 else -1)
	p["owner"] = owner
	names[id] = clean
	# UI_TEST=shop: the host starts in an outpost with money, its merchants open (UI_TEST=castello: at home).
	var ui_test := OS.get_environment("UI_TEST")
	if id == 1 and (ui_test == "shop" or ui_test == "castello"):
		p["inv"]["gold"] = 400
		Pack.add(p["inv"], "forza")
		if ui_test == "shop":
			p["pos"] = sim.towns[int(OS.get_environment("UI_SHOP")) if OS.get_environment("UI_SHOP") != "" else 0]["pos"]
	# UI_TEST=cavallo: the host on horseback at an outpost, a saddled horse beside it (map art check).
	if id == 1 and ui_test == "cavallo":
		var tp: Vector2 = sim.towns[int(OS.get_environment("UI_SHOP")) if OS.get_environment("UI_SHOP") != "" else 0]["pos"]
		p["pos"] = tp + Vector2(-260, 220)
		p["inv"]["horse"] = true
		sim.horses.append({"id": 999, "pos": tp + Vector2(200, 230), "ferri": false})
		receive_horses.rpc(sim.public_horses())
	# UI_TEST=tana: the host just behind a raided lair, half hidden by it (depth and countdown check).
	if id == 1 and ui_test == "tana":
		p["pos"] = (sim.lairs[0]["pos"] as Vector2) + Vector2(60, -90)
		sim.lairs[0]["raided"] = true   # raided a minute ago: shut, with its countdown
		sim.lairs[0]["raided_at"] = sim.time - 60.0
	# UI_TEST=croce: hardcore, two lives left, the cross of a fallen knight beside the host;
	# UI_TEST=caduto: and the host himself has fallen for good (he watches the others).
	if id == 1 and (ui_test == "croce" or ui_test == "caduto"):
		var tp: Vector2 = sim.towns[0]["pos"]
		p["pos"] = tp + Vector2(-260, 220)
		sim.lives_max = 5
		p["lives"] = 2
		var dead := {"id": 2, "name": "Ser Gualtiero", "home": 1, "pos": tp + Vector2(-200, 230), "inv": p["inv"].duplicate(true)}
		dead["inv"]["gold"] = 30
		sim.graves.append({"id": 900, "pos": dead["pos"], "name": dead["name"], "home": 1, "inv": dead["inv"]})
		if ui_test == "caduto":
			sim._bury(p)
	# UI_TEST=demo_cavaliere (with --demo): the host holds the Seal of the Ruins, a few steps from the waiting knight.
	# UI_TEST=demo_duello: the same, and the duel with him starts at once (with --bot: to see the demo's end).
	if id == 1 and ui_test.begins_with("demo_") and sim.demo:   # demo_duello: and the duel starts at once
		(p["inv"]["stones"] as Array).append(WorldSim.DEMO_ZONE)
		p["pos"] = Demo.BOSS_POS + Vector2(320, 60)
	_log("join %d '%s'" % [id, clean])
	_welcome(id)
	var home := int(sim.players[id]["home"])
	_tell([id], ["Sei al %s, casa dei %s. Le tane nascondono tesori e i quattro Sigilli: portali all'Osservatorio! Nelle terre del tuo casato sei più forte.", WorldSim.castle_name(home), WorldSim.HOUSES[home]])


## A player sits in a bot's seat (his own knight, or another's: then he takes its name too).
func _take_seat(bot: int, id: int, owner: String) -> Dictionary:
	var q := sim.rekey(bot, id)
	q.erase("bot_mem")
	q["move"] = Vector2.ZERO
	q["owner"] = owner
	names.erase(bot)
	names[id] = q["name"]
	_log("join %d plays '%s'" % [id, q["name"]])
	_welcome(id)
	return q


## What a knight who just came in needs: names, outposts, lairs, horses.
func _welcome(id: int) -> void:
	receive_names.rpc(names)
	var t: Array = []
	for town: Dictionary in sim.towns:
		t.append({"id": town["id"], "name": town["name"], "pos": town["pos"], "zone": town["zone"],
			"merchants": town["merchants"]})
	receive_map.rpc_id(id, t)
	receive_lairs.rpc_id(id, sim.public_lairs())
	receive_horses.rpc_id(id, sim.public_horses())
	receive_graves.rpc_id(id, sim.public_graves())


func _on_peer_disconnected(id: int) -> void:
	_log("peer_disconnected %d" % id)
	game.server_remove_peer(id)
	_waiting = _waiting.filter(func(w: Array) -> bool: return int(w[0]) != id)
	var p: Dictionary = sim.players.get(id, {})
	if mode != "solo" and not p.is_empty():
		# His knight stays in the game, played by the computer.
		var bid := WorldSim.bot_id(int(p["home"]))
		sim.rekey(id, bid)
		p["move"] = Vector2.ZERO
		names.erase(id)
		names[bid] = p["name"]
		_log("%d left: bot %d plays '%s'" % [id, bid, p["name"]])
		save_now()
	else:
		sim.remove_player(id)
		names.erase(id)
	_broadcast_names.call_deferred()


func _broadcast_names() -> void:
	receive_names.rpc(names)


func _physics_process(delta: float) -> void:
	Watchdog.step = "mondo"
	if sim != null:
		_server_step(delta)
	if view != null:
		Watchdog.step = "comandi del giocatore"
		_client_input(delta)
	_flush_delayed()


func _server_step(delta: float) -> void:
	for p: Dictionary in sim.players.values():
		if bool(p.get("still", false)):   # the demo's waiting knight: he stands where he is
			p["move"] = Vector2.ZERO
			if int(p["state"]) == WorldSim.PState.LOOT:
				sim.finish_loot(int(p["id"]), {})   # he beat you: he takes nothing, he only waits
			continue
		if bool(p.get("bot", false)):
			if sim.time < _grace_until and not str(p.get("owner", "")).is_empty():
				p["move"] = Vector2.ZERO   # just resumed: his player may be about to join
				continue
			Watchdog.step = "bot sulla mappa"
			Watchdog.who = int(p["id"])
			MapBot.think(sim, p, delta, Difficulty.FRIENDS_BOT_KNIGHT if mode == "amici" else difficulty())
			Watchdog.who = 0
	if not _waiting.is_empty() and _free_bot() != 0:
		var w: Array = _waiting.pop_front()
		_server_add(int(w[0]), str(w[1]), str(w[2]))
	_save_accum += delta
	if _save_accum >= AUTOSAVE_EVERY:
		save_now()
	if _force_dragon and sim.players.has(1):   # DRAGO=1: heard now, flying straight over the host
		_force_dragon = false
		sim.force_dragon(3.0, sim.players[1]["pos"] + Vector2(0, 420) if OS.get_environment("DRAGO") == "lontano" else sim.players[1]["pos"])
		receive_dragon_news.rpc("coming", "")
		receive_dragon.rpc(sim.public_dragon())
	Watchdog.step = "mondo (passo)"
	var events := sim.step(delta)
	events.append_array(_queued)
	_queued.clear()
	_test_victory(events)
	_server_finale_step()
	var crosses := sim.public_graves()   # a cross raised or emptied (by anyone, bots too): everyone sees it
	if crosses != _graves_sent:
		_graves_sent = crosses
		receive_graves.rpc(crosses)
	for r: Dictionary in _auto.duplicate():
		if sim.time >= float(r["at"]):
			_auto.erase(r)
			_log("fight %d between bots over, winner %d" % [r["fight"], r["winner"]])
			_on_match_finished(int(r["fight"]), int(r["winner"]), r["potions_left"])
	if not debug_fights.is_empty() and not dedicated and not (debug_once and _debug_next >= 1):
		var spec: PackedStringArray = str(debug_fights[_debug_next % debug_fights.size()]).split("*")
		if shooting_strong and sim.players.has(1):   # healing, strength and vigour for this fight too
			sim.players[1]["buffs"] = {"forza": true, "vigore": true, "cura": true}
		var ev := sim.debug_fight(1, spec[0], int(spec[1]) if spec.size() > 1 else 0)
		if not ev.is_empty():
			_debug_next += 1
			events.append(ev)
			# a duel's "Rivale" is made by the sim: give him a name in the views too (bottino "di Rivale", not "di ?")
			var named := false
			for q: Dictionary in sim.players.values():
				if not names.has(int(q["id"])):
					names[int(q["id"])] = q["name"]
					named = true
			if named:
				receive_names.rpc(names)
	if sim.demo:
		_demo_step(events)
	var lairs_changed := false
	for e: Dictionary in _drawing.duplicate():
		if sim.time >= float(e["_open_at"]):
			_drawing.erase(e)
			if sim._fights.has(int(e["fight"])):
				e["players"] = (sim._fights[int(e["fight"])]["players"] as Array).duplicate()   # one may have left (rekey)
				events.append(e)
	for e: Dictionary in events:
		match e["type"]:
			"lair_restocked":
				lairs_changed = true
			"fight_start":
				lairs_changed = true
				# In the castle's alley (the Castellano) nobody is on the map to draw: straight in.
				if not e.has("_open_at") and not e["kind"] in WorldSim.TRAINING \
						and not (e["players"] as Array).all(func(pid: int) -> bool: return WorldSim.is_bot_id(pid)):
					# On the map they stop and draw their swords first (world_view.gd DRAW_TIME).
					e["_open_at"] = sim.time + WorldView.DRAW_TIME + 0.1
					_drawing.append(e)
					# Meanwhile its painting is read (arena_view.gd prefetch): picked now, read in the
					# background, ready when the arena opens (read then, the fight began with a stutter).
					e["_where"] = _fight_location(e)
					ArenaView.prefetch(str(e["_where"]))
					continue
				var entries := sim.fight_entries(int(e["fight"]))
				if (e["players"] as Array).all(func(pid: int) -> bool: return WorldSim.is_bot_id(pid)):
					Watchdog.step = "scontro tra bot (calcolo)"
					var r := MapBot.auto_fight(sim, int(e["fight"]), _rng, mode == "amici")
					r["fight"] = int(e["fight"])
					r["at"] = sim.time + float(r["duration"])
					_auto.append(r)
					_log("fight %d between bots: %s, decided in %.0f s" % [e["fight"], entries.map(func(x: Dictionary) -> String: return str(x["name"])), r["duration"]])
					continue
				var where: String = e["_where"] if e.has("_where") else _fight_location(e)
				game.server_start_match(int(e["fight"]), where, entries)
				if e["kind"] == "guardian":
					_tell(e["players"], "Il Testimone sbarra la porta dell'Osservatorio.")
				if e["kind"] == "duel":
					var ps: Array = e["players"]
					_tell(ps, ["Duello: %s contro %s!", names.get(ps[0], "?"), names.get(ps[1], "?")])
			"victory":
				_victory(e)
			"respawn":
				var room := int(e.get("room", -1))
				_tell([int(e["player"])], ["Ti risvegli nella tua stanza (%s).", sim.shop_info(room).get("name", "?")] \
					if room >= 0 else "Sei di nuovo al tuo castello.")
				var lives := int(sim.players.get(int(e["player"]), {}).get("lives", 0))
				if sim.lives_max > 0:
					_tell([int(e["player"])], "Ti resta un'ultima vita." if lives == 1 else ["Ti restano %d vite.", lives])
			"grave_loot":
				for g: Dictionary in sim.graves:
					if int(g["id"]) == int(e["grave"]):
						_tell([int(e["player"])], ["Frughi la croce di %s.", str(g["name"])])
			"horse_taken":
				_tell([int(e["player"])], "Monti in sella al cavallo abbandonato.")
				receive_horses.rpc(sim.public_horses())
			"weather_coming", "weather_start", "weather_end":
				receive_weather_news.rpc(str(e["type"]).trim_prefix("weather_"), str(e["zone"]))
			"dragon_coming":
				receive_dragon_news.rpc("coming", "")
				receive_dragon.rpc(sim.public_dragon())
			"dragon_start", "dragon_gone":
				receive_dragon.rpc(sim.public_dragon())
			"dragon_strikes":
				receive_dragon.rpc(sim.public_dragon())
				receive_dragon_news.rpc("strikes", str(names.get(int(e["player"]), "")))
	if lairs_changed:
		receive_lairs.rpc(sim.public_lairs())
	_pub_accum += delta
	if _pub_accum >= PUBLIC_INTERVAL:
		_pub_accum = 0.0
		receive_public.rpc(sim.public_players())
		if not sim.dragon.is_empty():
			receive_dragon.rpc(sim.public_dragon())
	_priv_accum += delta
	if _priv_accum >= PRIVATE_INTERVAL:
		_priv_accum = 0.0
		for pid: int in sim.players:
			if WorldSim.is_bot_id(pid):
				continue
			var st := sim.private_state(pid)
			var offer := sim.loot_offer(pid)
			if not offer.is_empty():
				st["offer"] = offer
			receive_private.rpc_id(pid, st)


## Where a fight opening on the map takes place (arena_location, guardian_location). Every fight in
## a land takes the next of all its paintings in turn, the open arenas and the lairs alternating
## (foresta, tana_foresta/1, foresta/2, tana_foresta/2...), so all six are seen, a duel or a lair alike.
func _fight_location(e: Dictionary) -> String:
	if e["kind"] == "guardian":
		return guardian_location()
	if e["kind"] in WorldSim.TRAINING:   # the alley behind the castle courtyard
		var v := arena_variants("vicolo")
		return v[0] if not v.is_empty() else arena_location("rovine", false, 0)
	var zone := str(e["zone"])
	var all := zone_paintings(zone)
	if OS.get_environment("UI_ARENA") != "" or all.is_empty():
		return arena_location(zone, e["kind"] == "lair", randi_range(0, 999))
	var i := int(_next_painting.get(zone, randi() % all.size())) % all.size()
	_next_painting[zone] = (i + 1) % all.size()
	return all[i]


## All the paintings of a land, the open ones and the lairs' taking turns.
static func zone_paintings(zone: String) -> Array:
	var open := arena_variants(zone)
	var lair := arena_variants("tana_" + zone)
	var out: Array = []
	for i in maxi(open.size(), lair.size()):
		if i < open.size():
			out.append(open[i])
		if i < lair.size():
			out.append(lair[i])
	return out


## Arena background: inside the lair for a monster fight ("tana_palude"...), the zone outdoors
## for a duel. Falls back to the zone, then to the forest, until the others are painted.
## Each place can have several paintings: assets/backgrounds/<place>/full.png and/or
## <place>/1/full.png, <place>/2/full.png...; `roll` picks one (the lair's own, fixed per match).
static func arena_location(zone: String, in_lair: bool, roll: int) -> String:
	if OS.get_environment("UI_ARENA") != "":   # test: always this painting (UI_ARENA=tana_foresta/1)
		return OS.get_environment("UI_ARENA")
	var tries: Array = (["tana_" + zone] if in_lair else []) + [zone, "foresta"]
	for loc: String in tries:
		var variants := arena_variants(loc)
		if not variants.is_empty():
			return variants[roll % variants.size()]
	return "foresta"


## The guardian's arena: the Observatory's threshold once painted, until then the ruins.
static func guardian_location() -> String:
	var v := arena_variants("osservatorio")
	return v[0] if not v.is_empty() else arena_location("rovine", true, 0)


## The demo (scripts/demo.gd): the shut zones, the knight who comes once the Seal is found, the end.
func _demo_step(events: Array) -> void:
	for e: Dictionary in events:
		if e["type"] == "demo_border" and sim.time >= _demo_border_said:
			_demo_border_said = sim.time + 8.0
			_tell([int(e["player"])], "Le altre terre si aprono nel gioco completo.")
	var boss := sim.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS)
	if not boss.is_empty():
		names[int(boss["id"])] = boss["name"]
		receive_names.rpc(names)
		_tell(names.keys(), ["Hai il %s. Ma qualcuno ti aspetta: %s, nell'angolo delle Rovine verso l'Osservatorio.",
			WorldSim.seal_name(WorldSim.DEMO_ZONE), boss["name"]])
		_log("demo: %s waits at %s" % [boss["name"], Demo.BOSS_POS])
		if OS.get_environment("UI_TEST") == "demo_duello" and sim.players.has(1):   # test: straight into his duel
			sim.players[1]["inv"]["armour"] = "piastre"
			sim.players[1]["protect_until"] = 0.0
			events.append(sim._start_duel(sim.players[1], boss))
	if _demo_end_for != 0 and int(sim.players.get(_demo_end_for, {}).get("state", -1)) == WorldSim.PState.FREE:
		_demo_end_for = 0
		var b := sim.demo_boss()
		if not b.is_empty():
			sim.remove_player(int(b["id"]))
			names.erase(int(b["id"]))
			receive_names.rpc(names)
		save_now()
		if not dedicated and DisplayServer.get_name() != "headless":
			get_parent().demo_over()
		_log("demo: over")


## Knight pid fell for good (hardcore).
## Test (VITTORIA=<who>:<s>, who = "host", "ospite" or "bot"): that knight wins the game after
## s seconds, as if he had opened the Observatory's door.
func _test_victory(events: Array) -> void:
	var want := OS.get_environment("VITTORIA")
	if want == "" or sim.winner != 0 or sim.time < want.get_slice(":", 1).to_float():
		return
	var who := want.get_slice(":", 0)
	for pid: int in sim.players:
		var is_bot := WorldSim.is_bot_id(pid)
		if (who == "bot" and is_bot) or (who == "host" and pid == 1) or (who == "ospite" and not is_bot and pid != 1):
			sim.winner = pid
			sim.players[pid]["state"] = WorldSim.PState.WON
			events.append({"type": "victory", "player": pid, "name": sim.players[pid]["name"]})
			return


func _fallen(pid: int) -> bool:
	return int(sim.players.get(pid, {}).get("state", 0)) == WorldSim.PState.OUT


func _victory(e: Dictionary) -> void:
	game.server_stop_all()   # the game is over: every fight stops, everyone goes to the finale
	_log("victory: %s (%d) at %.0f s" % [e["name"], int(e["player"]), sim.time])
	_tell(names.keys(), ["%s ha portato i quattro Sigilli all'Osservatorio e vince la partita!", e["name"]])
	receive_victory.rpc(int(e["player"]), str(e["name"]))
	_finale_seal = ""
	# A bot that wins has no screen: its Seal is drawn after a while (the others watch it chosen).
	_bot_choose_at = _now() + BOT_CHOOSE_AFTER if WorldSim.is_bot_id(int(e["player"])) else -1.0
	save_now()


# --- The finale, watched by everyone ------------------------------------------------
# Everyone plays it (teatro_finale.gd), each at his own pace; at the choice only the winner chooses,
# the others watch his Seal and his held light live, and all see the ending he chose.

const BOT_CHOOSE_AFTER := 75.0   # s: a bot winner's choice, about when a watcher reaches the altar
const SEALS := ["eternita", "vita", "memoria", "dominio"]
var _finale_seal := ""           # server: the Seal chosen ("" not yet)
var _bot_choose_at := -1.0       # server: when the bot winner chooses (-1: not a bot)
var finale_sel := 0              # client: the Seal the winner is on now
var finale_held := 0.0           # client: how long he has held confirm (s)
var finale_seal := ""            # client: the Seal he chose ("" not yet)
var finale_winner := 0
var finale_winner_name := ""
var _pick_sent := 0.0


func _server_finale_step() -> void:
	if _bot_choose_at >= 0.0 and _now() >= _bot_choose_at and _finale_seal == "":
		_bot_choose_at = -1.0
		_finale_seal = SEALS[randi() % SEALS.size()]
		receive_finale_seal.rpc(_finale_seal)


func _winner_peer() -> int:
	return sim.winner


## The winner's screen: where he is in the row of Seals and how long he has held (a few times a second).
@rpc("any_peer", "call_local", "unreliable_ordered")
func finale_pick(sel: int, held: float) -> void:
	if not multiplayer.is_server():
		return
	var pid := multiplayer.get_remote_sender_id()
	if pid == 0:
		pid = 1
	if pid != _winner_peer() or _finale_seal != "":
		return
	receive_finale_pick.rpc(clampi(sel, 0, SEALS.size() - 1), clampf(held, 0.0, 10.0))


@rpc("any_peer", "call_local", "reliable")
func finale_chosen(seal: String) -> void:
	if not multiplayer.is_server():
		return
	var pid := multiplayer.get_remote_sender_id()
	if pid == 0:
		pid = 1
	if pid != _winner_peer() or _finale_seal != "" or not seal in SEALS:
		return
	_finale_seal = seal
	receive_finale_seal.rpc(seal)


@rpc("authority", "call_local", "unreliable_ordered")
func receive_finale_pick(sel: int, held: float) -> void:
	finale_sel = sel
	finale_held = held


@rpc("authority", "call_local", "reliable")
func receive_finale_seal(seal: String) -> void:
	finale_seal = seal


## The winner's finale tells the server what he does at the choice.
func _on_finale_picking(sel: int, held: float) -> void:
	var now := _now()
	if now - _pick_sent >= 0.1:
		_pick_sent = now
		finale_pick.rpc_id(1, sel, held)


func _on_finale_picked(seal: String) -> void:
	finale_chosen.rpc_id(1, seal)


static func arena_variants(loc: String) -> Array:
	var out: Array = []
	if ResFile.exists("res://assets/backgrounds/%s/full.png" % loc):
		out.append(loc)
	for n in range(1, 10):
		if ResFile.exists("res://assets/backgrounds/%s/%d/full.png" % [loc, n]):
			out.append("%s/%d" % [loc, n])
	return out


func _on_match_finished(mid: int, winner_id: int, potions_left: Dictionary) -> void:
	var horses_before := sim.horses.size()
	var fighters: Array = (sim._fights.get(mid, {}) as Dictionary).get("players", [])
	var events := sim.end_fight(mid, winner_id, potions_left, Difficulty.of(difficulty()))
	if fighters.any(func(pid: int) -> bool: return not WorldSim.is_bot_id(pid)):
		save_now.call_deferred()   # a player's fight is over: keep what he won or lost
	receive_lairs.rpc(sim.public_lairs())
	if sim.horses.size() != horses_before:
		receive_horses.rpc(sim.public_horses())
	for e: Dictionary in events:
		match e["type"]:
			"lair_won":
				var l: Dictionary = sim.lairs[int(e["lair"])]
				_tell([int(e["player"])], ["Hai sconfitto %s! Scegli il bottino.", l["monster"]])
			"lair_lost":
				var l: Dictionary = sim.lairs[int(e["lair"])]
				_tell([int(e["player"])], ["%s ti ha sconfitto e tiene %d monete. Rinasci al castello.", l["monster"], int(e["gold"])])
			"eliminated":
				_tell(names.keys(), ["%s è caduto per sempre. Dove è caduto resta una croce con le sue cose.", str(e["name"])])
			"victory":
				_victory(e)
			"guardian_lost":
				_tell([int(e["player"])], "Il Testimone ti ha respinto. Tieni i tuoi Sigilli: torna a sfidarlo.")
			"dragon_beaten":
				_tell([int(e["player"])], "Hai abbattuto il Drago Vermiglio! Il suo tesoro è tuo: scegli.")
				if not str(e["seal"]).is_empty():
					_tell([int(e["player"])], ["Tra le ossa del suo nido c'è una mappa: il %s è nella tana segnata.", WorldSim.seal_name(str(e["seal"]))])
				receive_dragon_news.rpc("beaten", str(names.get(int(e["player"]), "")))
			"dragon_won":
				var item := str(e["item"])
				if item.is_empty():
					_tell([int(e["player"])], ["Il Drago Vermiglio ti ha sconfitto e si porta via %d monete. Rinasci al castello.", int(e["gold"])])
				else:
					_tell([int(e["player"])], ["Il Drago Vermiglio ti ha sconfitto e si porta via %d monete e %s. Rinasci al castello.",
						int(e["gold"]), "~" + str(WorldSim.GOODS[item]["name"]) if WorldSim.GOODS.has(item) else item])
			"duel_over":
				var w := int(e["winner"])
				if sim.demo and not WorldSim.is_bot_id(w) \
						and (e["players"] as Array).any(func(pid: int) -> bool: return bool(sim.players.get(pid, {}).get("demo_boss", false))):
					sim.demo_won = true   # the demo is over once he has taken his loot (_demo_step)
					_demo_end_for = w
				for pid: int in e["players"]:
					if pid == w:
						_tell([pid], "Hai vinto il duello! Scegli cosa prendere.")
					else:
						_tell([pid], ["Hai perso il duello contro %s. Rinasci al castello.", names.get(w, "?")])


## msg: a text, or [text, args...]: each player's screen writes it in their language (Lingua.say).
## A knight fallen for good (hardcore) is not told he will wake at his castle: that line is cut.
func _tell(ids: Array, msg: Variant) -> void:
	for id: int in ids:
		if names.has(id) and not WorldSim.is_bot_id(id):
			receive_message.rpc_id(id, _no_respawn(msg) if _fallen(id) else msg)


const RESPAWN_LINE := " Rinasci al castello."


static func _no_respawn(msg: Variant) -> Variant:
	if msg is String:
		return (msg as String).trim_suffix(RESPAWN_LINE)
	if msg is Array and not (msg as Array).is_empty() and msg[0] is String:
		var m: Array = (msg as Array).duplicate()
		m[0] = (m[0] as String).trim_suffix(RESPAWN_LINE)
		return m
	return msg


# --- RPCs ---------------------------------------------------------------------

@rpc("any_peer", "reliable")
func register(p_name: String, owner: String) -> void:
	if multiplayer.is_server():
		_server_add(multiplayer.get_remote_sender_id(), p_name, owner.left(64))


@rpc("any_peer", "unreliable_ordered")
func submit_map_input(move: Vector2, interact_seq: int) -> void:
	if multiplayer.is_server():
		sim.set_input(multiplayer.get_remote_sender_id(), move, interact_seq)


@rpc("any_peer", "call_local", "reliable")
func choose_loot(want: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var pid := multiplayer.get_remote_sender_id()
	if pid == 0:
		pid = 1
	var took := sim.finish_loot(pid, want)
	if took.is_empty():
		return
	receive_lairs.rpc(sim.public_lairs())
	var parts: Array = ["&list"]   # Lingua.say joins them
	for z in took["stones"]:
		parts.append(["il %s", WorldSim.seal_name(z)])
	if int(took["chest"]) > 0:
		parts.append("uno scrigno")
	var counts := {}
	for item: String in took["items"]:
		counts[item] = int(counts.get(item, 0)) + 1
	for item: String in counts:
		var n := int(counts[item])
		var nm := "~" + str(WorldSim.GOODS[item]["name"]) if WorldSim.GOODS.has(item) else item
		parts.append(["%s", nm] if n == 1 else ["%d × %s", n, nm])
	if int(took["gold"]) > 0:
		parts.append(["%d monete", int(took["gold"])])
	_tell([pid], ["Prendi %s.", parts] if parts.size() > 1 else "Non prendi niente.")


## Shops (an outpost or a castle, wherever the sender stands): buy one thing, throw dice at
## the tavern, drink a strength or vigour potion. The answer comes back as a message.
@rpc("any_peer", "call_local", "reliable")
func buy_item(item: String) -> void:
	if multiplayer.is_server():
		_answer(sim.buy(_sender(), item))


## The Castellano (village.gd, the castle's alley): "lezione" his lesson, "prova" a fight with the
## white knight. The server checks the knight is free and in a castle (WorldSim.start_training).
@rpc("any_peer", "call_local", "reliable")
func request_training(what: String) -> void:
	if multiplayer.is_server():
		var ev := sim.start_training(_sender(), what)
		if not ev.is_empty():
			_queued.append(ev)


@rpc("any_peer", "call_local", "reliable")
func take_room() -> void:
	if multiplayer.is_server():
		_answer(sim.take_room(_sender()))


@rpc("any_peer", "call_local", "reliable")
func roll_dice(bet: int) -> void:
	if multiplayer.is_server():
		var r: Dictionary = sim.dice_throw(_sender(), bet)
		if bool(r.get("ok", false)):
			receive_dice.rpc_id(_sender(), r)
		_answer(r, "")


## Keep these dice (true), throw the others once: the hand is settled.
@rpc("any_peer", "call_local", "reliable")
func keep_dice(keep: Array) -> void:
	if multiplayer.is_server():
		var r: Dictionary = sim.dice_keep(_sender(), keep)
		if bool(r.get("ok", false)):
			receive_dice.rpc_id(_sender(), r)
		_answer(r, "")


## The dice back from the server: the first throw ({mine, his, bet}) or the settled hand
## ({first, mine, keep, his_first, his, his_keep, outcome, my_hand, his_hand}).
@rpc("authority", "call_local", "reliable")
func receive_dice(r: Dictionary) -> void:
	_deliver(func() -> void:
		if view != null:
			view.village.show_dice(r))


@rpc("any_peer", "call_local", "reliable")
func drink_potion(item: String) -> void:
	if multiplayer.is_server():
		_answer(sim.drink(_sender(), item), "pozione")


## The backpack (on the map): move a thing inside it, put on gear from it, take gear off.
@rpc("any_peer", "call_local", "reliable")
func pack_move(index: int, x: int, y: int) -> void:
	if multiplayer.is_server():
		_answer(sim.move_item(_sender(), index, x, y), "")


@rpc("any_peer", "call_local", "reliable")
func pack_equip(index: int) -> void:
	if multiplayer.is_server():
		_answer(sim.equip(_sender(), index), "indossa")


## Gear dropped on a worn slot (for a ring: on which finger).
@rpc("any_peer", "call_local", "reliable")
func pack_equip_in(index: int, slot: String) -> void:
	if multiplayer.is_server():
		_answer(sim.equip(_sender(), index, slot), "indossa")


@rpc("any_peer", "call_local", "reliable")
func pack_unequip(slot: String, x: int, y: int) -> void:
	if multiplayer.is_server():
		_answer(sim.unequip(_sender(), slot, x, y), "indossa")


## Worn gear dropped on a piece of the same kind in the backpack: the two change places.
@rpc("any_peer", "call_local", "reliable")
func pack_swap(slot: String, index: int, x: int, y: int) -> void:
	if multiplayer.is_server():
		_answer(sim.swap_worn(_sender(), slot, index, x, y), "indossa")


## Sells a thing of the backpack (in a town or a castle).
@rpc("any_peer", "call_local", "reliable")
func pack_sell(index: int) -> void:
	if multiplayer.is_server():
		_answer(sim.sell(_sender(), index))


func _sender() -> int:
	var pid := multiplayer.get_remote_sender_id()
	return 1 if pid == 0 else pid


## good: the sound the knight hears when it went well (UiSound); a refusal with a message is "errore".
func _answer(r: Dictionary, good := "conferma") -> void:
	var pid := _sender()
	var msg: Variant = r.get("msg", "")
	var said := not (msg is String and (msg as String).is_empty())
	if said:
		_tell([pid], msg)
	var sound := good if bool(r.get("ok", false)) else ("errore" if said else "")
	if not sound.is_empty() and names.has(pid) and not WorldSim.is_bot_id(pid):
		receive_ui_sound.rpc_id(pid, sound)
	_priv_accum = PRIVATE_INTERVAL   # send the new inventory at once


@rpc("authority", "call_local", "reliable")
func receive_ui_sound(sound: String) -> void:
	UiSound.play(self, sound)


@rpc("authority", "call_local", "reliable")
func receive_horses(p_horses: Array) -> void:
	_deliver(func() -> void: horses = p_horses)


@rpc("authority", "call_local", "reliable")
func receive_graves(p_graves: Array) -> void:
	_deliver(func() -> void: graves = p_graves)


@rpc("authority", "call_local", "reliable")
func receive_names(p_names: Dictionary) -> void:
	names = p_names


@rpc("authority", "call_local", "reliable")
func receive_map(p_towns: Array) -> void:
	_deliver(func() -> void: towns = p_towns)


@rpc("authority", "call_local", "reliable")
func receive_lairs(p_lairs: Array) -> void:
	# "open_at": when a raided lair opens again, on this machine's clock (for the countdown).
	for l: Dictionary in p_lairs:
		l["open_at"] = _now() + float(l.get("shut_for", 0.0))
	_deliver(func() -> void: lairs = p_lairs)


@rpc("authority", "call_local", "unreliable_ordered")
func receive_public(rows: Array) -> void:
	_deliver(func() -> void: others = rows)


@rpc("authority", "call_local", "unreliable_ordered")
func receive_private(st: Dictionary) -> void:
	_deliver(func() -> void:
		me = st
		if int(st.get("state", 0)) != WorldSim.PState.LOOT:
			_loot_sent = false)


@rpc("authority", "call_local", "reliable")
func receive_message(msg: Variant) -> void:
	_deliver(func() -> void:
		log_lines.append({"t": _now(), "text": Lingua.say(msg)})
		while log_lines.size() > 6:
			log_lines.pop_front())


## The weather of a land is foretold ("coming"), breaks ("start") or ends ("end"): a line in
## everybody's messages, and the big notice on the map when it breaks (WorldView.show_weather).
@rpc("authority", "call_local", "reliable")
func receive_weather_news(phase: String, zone: String) -> void:
	_deliver(func() -> void:
		if not WorldView.WEATHER_NEWS.has(phase) or not WorldSim.WEATHERS.has(zone):
			return
		log_lines.append({"t": _now(), "text": tr(WorldView.WEATHER_NEWS[phase][zone])})
		while log_lines.size() > 6:
			log_lines.pop_front()
		if view != null and phase == "start":
			view.show_weather(zone))


## The dragon as everyone sees it (WorldSim.public_dragon; {} while it is away): the map draws
## it and its shadow (world_view.gd), moving it on between updates.
@rpc("authority", "call_local", "unreliable_ordered")
func receive_dragon(d: Dictionary) -> void:
	_deliver(func() -> void:
		dragon = d
		dragon_at = _now())


## The dragon is heard ("coming"), takes someone ("strikes", his name) or falls ("beaten", his name):
## a line in everybody's messages, the roar, and the big notice on the map.
@rpc("authority", "call_local", "reliable")
func receive_dragon_news(phase: String, who: String) -> void:
	_deliver(func() -> void:
		var text: String
		match phase:
			"coming": text = tr("Un ruggito scuote il cielo: il Drago Vermiglio sta arrivando. Mettiti al riparo!")
			"strikes": text = tr("Il Drago Vermiglio piomba su %s!") % who
			"beaten": text = tr("%s ha abbattuto il Drago Vermiglio!") % who
			_: return
		log_lines.append({"t": _now(), "text": text})
		while log_lines.size() > 6:
			log_lines.pop_front()
		if view != null:
			view.dragon_news(phase))


@rpc("authority", "call_local", "reliable")
func receive_victory(pid: int, p_name: String) -> void:
	_deliver(func() -> void:
		finale_winner = pid
		finale_winner_name = p_name
		if view != null:
			view.show_victory(pid == multiplayer.get_unique_id(), p_name)
			# Every screen plays the finale at once, whatever it was doing: a fight (the host stopped
			# them all), a town or shop, the backpack, the menu.
			_interrupt_for_finale()
			if DisplayServer.get_name() != "headless" and OS.get_environment("FINALE") != "0":
				_finale_wanted = true)


## Everything this screen has open closes for the finale.
func _interrupt_for_finale() -> void:
	if game.in_match():
		game.match_end(game.current_match)
	if view.village != null and str(view.village.mode) != "":
		view.village.close()
	if view.loot_screen != null and view.loot_screen.visible:
		view.loot_screen.close()
	get_parent().menu_close_pause()   # the pause / options menu, if open (and the pause lifted)


## The finale (scripts/teatro_finale.gd) over the hidden map, then the title screen: the game is over.
func _start_finale() -> void:
	_finale_wanted = false
	Watchdog.step = "finale"
	view.visible = false
	view.set_active(false)
	var layer := CanvasLayer.new()   # its stage drawn where the screen is, not where the map camera looks
	layer.layer = 3
	add_child(layer)
	_finale = preload("res://scripts/teatro_finale.gd").new()
	# Alone my keys lead it. With friends the winner leads it: when he goes on or skips, every
	# finale does (finale_step); the others only watch, or hold Esc to leave. A bot winner: nobody.
	# (mode is the host's: a guest's world never sets it, but a guest is always in a shared game.)
	var shared := mode == "amici" or not multiplayer.is_server()
	_finale.controls = not shared or finale_winner == multiplayer.get_unique_id()
	if shared and _finale.controls:
		_finale.stepped.connect(func(skip: bool) -> void: finale_step.rpc_id(1, skip))
	if not _finale.controls:
		_finale.left.connect(_leave_finale)
		var shot := OS.get_environment("FINALE_MENU")   # test: Esc's menu after 8 s, saved, then "menu"
		if shot != "":
			get_tree().create_timer(8.0).timeout.connect(func() -> void:
				_finale._leave_menu(true)
				await get_tree().create_timer(0.5).timeout
				get_viewport().get_texture().get_image().save_png(shot)
				_finale.left.emit("menu"))
		var menus: Variant = get_parent().get("_menus")
		if menus != null:
			_finale.menu_theme = menus.get("_theme")
	if finale_winner == multiplayer.get_unique_id():
		_finale.picking.connect(_on_finale_picking)
		_finale.picked.connect(_on_finale_picked)
	else:   # he watches the winner choose
		_finale.watch = self
		_finale.chooser_name = finale_winner_name
	_finale.finished.connect(func() -> void: _finale_over.emit())
	var press := OS.get_environment("FINALE_AVANTI").to_float()   # test: the leader skips a part every <s>
	if press > 0.0 and _finale.controls:
		var t := get_tree().create_timer(press)
		t.timeout.connect(_test_press.bind(press))
	layer.add_child(_finale)
	await _finale_over
	# The host's screen keeps the game open (black) until the others' finales are over too: closing it
	# would cut theirs. They leave by themselves; at most FINALE_WAIT seconds.
	var until := _now() + FINALE_WAIT
	if multiplayer.is_server() and not multiplayer.get_peers().is_empty():
		var note := Label.new()
		note.text = tr("Gli altri stanno ancora guardando il finale · Esc per chiudere la partita")
		note.size = Vector2(1280, 40)
		note.position = Vector2(0, 340)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78, 0.8))
		var top := CanvasLayer.new()
		top.layer = 30   # over the finale's black
		add_child(top)
		top.add_child(note)
		await get_tree().create_timer(1.0).timeout   # an Esc still held from the finale does not count
		while not multiplayer.get_peers().is_empty() and _now() < until and not Input.is_key_pressed(KEY_ESCAPE):
			await get_tree().process_frame
	get_parent()._back_to_title()


const FINALE_WAIT := 600.0
signal _finale_over


## A watcher left from the finale's Esc menu: his finale stops. "quit": the game closes. "menu": a
## guest goes to the title screen; the host's screen goes to the wait below, the game kept open for
## the others' finales.
func _leave_finale(where: String) -> void:
	if where == "quit":
		get_parent()._close_peer()
		get_tree().quit()
		return
	if not is_instance_valid(_finale) or _finale.is_queued_for_deletion():
		return
	_log("left the finale (%s)" % where)
	var f := _finale
	f.get_parent().queue_free()   # its layer, films and sounds with it
	_finale_over.emit()


func _test_press(every: float) -> void:
	if is_instance_valid(_finale) and not _finale.is_queued_for_deletion():
		_finale.follow(true)
		_finale.stepped.emit(true)
		get_tree().create_timer(every).timeout.connect(_test_press.bind(every))


## The winner went on (skip false) or skipped a part (true): every other finale does the same.
@rpc("any_peer", "call_local", "reliable")
func finale_step(skip: bool) -> void:
	if not multiplayer.is_server():
		return
	var pid := multiplayer.get_remote_sender_id()
	if pid == 0:
		pid = 1
	if pid != _winner_peer():
		return
	for peer: int in [1] + Array(multiplayer.get_peers()):
		if peer != pid:
			receive_finale_step.rpc_id(peer, skip)


@rpc("authority", "call_local", "reliable")
func receive_finale_step(skip: bool) -> void:
	_log("finale: the winner %s" % ("skips a part" if skip else "goes on"))
	if is_instance_valid(_finale) and not _finale.controls:
		_finale.follow(skip)


## Still linked to the game (the finale's watchers follow the winner's choice through it)?
func finale_live() -> bool:
	return not finale_cut   # the game is here (solo too) or still linked to the host


var finale_cut := false   # the host closed the game while my finale played (main.gd)


## Is the finale playing (the pause menu stays shut: Esc skips its parts)?
func in_finale() -> bool:
	return _finale != null or _finale_wanted


# --- Client -------------------------------------------------------------------

var _delayed: Array = []
## A new game (main.menu_new_game): it starts inside the player's castle (WorldView.start_at_home).
var intro := false
var _finale_wanted := false      # this player won: the finale starts when he leaves the arena
var _finale: Node = null


## Simulated latency for incoming data (one way), same as the arena.
func _deliver(fn: Callable) -> void:
	if multiplayer.is_server() or lag_ms <= 0:
		fn.call()
	else:
		_delayed.append({"due": _now() + lag_ms / 2000.0, "fn": fn})


func _flush_delayed() -> void:
	if _delayed.is_empty():
		return
	var now := _now()
	var keep: Array = []
	for item: Dictionary in _delayed:
		if float(item["due"]) <= now:
			(item["fn"] as Callable).call()
		else:
			keep.append(item)
	_delayed = keep


func my_row() -> Array:
	var id := multiplayer.get_unique_id()
	for r: Array in others:
		if int(r[0]) == id:
			return r
	return []


func _client_input(_delta: float) -> void:
	if _finale != null:
		return
	var fighting: bool = game.in_match()
	if _finale_wanted and not fighting:
		_start_finale()
		return
	view.visible = not fighting
	view.set_active(not fighting)
	if fighting:
		return
	var move := Vector2.ZERO
	var state := int(me.get("state", WorldSim.PState.FREE))
	if state == WorldSim.PState.LOOT:
		if (use_bot or (director != null and director.loot_ok())) and not _loot_sent and me.has("offer"):
			_loot_sent = true
			var pile: Dictionary = me["offer"]["pile"]
			var items: Array = []
			for k: String in ["cura", "forza", "vigore"]:
				for i in int(pile[{"cura": "potions", "forza": "forza", "vigore": "vigore"}[k]]):
					items.append({"item": k, "x": -1, "y": -1})
			for g: String in pile.get("gear", []):
				items.append({"item": g, "x": -1, "y": -1})
			send_loot({"stones": pile["stones"], "chest": pile["chest"], "items": items, "gold": pile["gold"]})
	elif director != null:
		move = director.map_move()
	elif use_bot:
		move = _bot_move()
	elif view.shop_open() or view.pack_open():
		pass   # the shop / the backpack has the keys (they close themselves)
	elif not view.is_typing():
		move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("inventory"):
			view.open_pack()
		elif Input.is_action_just_pressed("interact"):
			if me.has("shop") and view.horse_here().is_empty() and view.grave_here().is_empty():
				view.open_shop()
			else:
				_interact_seq += 1
	if multiplayer.is_server():
		if sim != null:   # a friend just left the game: offline for a frame, before the title
			sim.set_input(1, move, _interact_seq)
	else:
		var seq := _interact_seq
		var send := func() -> void: submit_map_input.rpc_id(1, move, seq)
		if lag_ms > 0:
			_delayed.append({"due": _now() + lag_ms / 2000.0, "fn": send})
		else:
			send.call()


func send_loot(want: Dictionary) -> void:
	_loot_sent = true
	choose_loot.rpc_id(1, want)


## Practice bot on the map: walks to the nearest lair and goes in.
func _bot_move() -> Vector2:
	var row := my_row()
	if row.is_empty() or int(me.get("state", 0)) != WorldSim.PState.FREE:
		return Vector2.ZERO
	var pos := Vector2(float(row[1]), float(row[2]))
	var best: Dictionary = {}
	var best_d := INF
	for l: Dictionary in lairs:
		if bool(l["busy"]) or shut_left(l) > 0.0:
			continue
		var d := pos.distance_to(l["pos"])
		if d < best_d:
			best_d = d
			best = l
	if best.is_empty():
		return Vector2.ZERO
	if best_d < WorldSim.LAIR_RADIUS * 0.6:
		if _bot_target != int(best["id"]) or randf() < 0.02:
			_bot_target = int(best["id"])
			_interact_seq += 1
		return Vector2.ZERO
	return pos.direction_to(best["pos"])

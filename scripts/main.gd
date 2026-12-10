extends Node
const Watchdog = preload("res://scripts/watchdog.gd")
## Entry point: input map, main menu, and hosting/joining.
##
## Command line (arguments after `--`):
##   --server             dedicated server (no player), e.g. with --headless
##   --host               host and play (listen server)
##   --join <address>     join a server
##   --name <name>        player name
##   --password <p>       with --join: the password of the friend's game
##   --port <port>        default 7777
##   --lag <ms>           simulated round-trip latency on this client
##   --bot                this client is played by a simple AI
##   --quit-after <sec>   exit automatically (for tests)
##   --mode <m>           with --host: solo (default), bot (3 bot rivals), amici (friends, bots in the empty seats)
##   --continue           with --host: carry on the most recent saved game
##   --load <id>          with --host: carry on this saved game (user://partite/<id>.save)
##   --seed <n>           map seed (server; default random)
##   --difficolta <d>     with --host, a new game: facile|medio|difficile|hardcore, the options left as they are
##   --una                with --fight: only the first fight, then free on the map (trailer shots)
##   --screenshot <path>  save a PNG at 70% of --quit-after (needs a window, not --headless)
## Env KNIGHT_TIME_SCALE=<k> (tests): the game's time runs k times faster (and --quit-after with it).
##   --fight <a,b*2,...>  with --host: fight these monsters (scripts/monsters.gd ids) in turn;
##                        b*2 = two of them at once (up to 3), b*1 = just one; no count = as the lair sends them

const Game = preload("res://scripts/game.gd")
const World = preload("res://scripts/world.gd")
const Ink = preload("res://scripts/ink.gd")
const Saves = preload("res://scripts/saves.gd")
const Profile = preload("res://scripts/profile.gd")
const Settings = preload("res://scripts/settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Lingua = preload("res://scripts/lingua.gd")
const Menus = preload("res://scripts/menus.gd")
const Music = preload("res://scripts/music.gd")
const Demo = preload("res://scripts/demo.gd")
const SteamLink = preload("res://scripts/steam_link.gd")
const WorldSim = preload("res://scripts/world_sim.gd")
const HouseSelect = preload("res://scripts/house_select.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const DEFAULT_PORT := 7777
const MAX_PEERS := 8

var _game: Game
var _world: World
var _menus: Menus = null
var _steam: SteamLink = null       # Steam lobbies and invites (does nothing without Steam)
var _menu_name := ""              # the name chosen in the menus
var _quitting := false            # _quit_clean under way
var _in_game := false
var _refused := ""                # why the host sent us away
var _lobby_open := false
var _lobby: Array = []            # waiting room (host): [{id, name, owner, home}]
var _lobby_saved: Dictionary = {}
var _lobby_bots := 3              # waiting room (host, new game): the bots he wants (at most the empty seats)
const LOBBY_MIN_PLAYERS := 2      # a game with friends starts with at least two players
var _lobby_password := ""         # waiting room (host): "" lets in every friend who has the game
var _lobby_difficulty := ""       # waiting room (host): the game's difficulty, fixed once it starts
var _game_difficulty := ""        # a friend in a game with friends: its difficulty (the host said it)
var _house_screen: HouseSelect = null   # the house-selection screen, while it is up
var _my_chosen := false           # in a friend's waiting room: our choice is made (the motto said)
## Waiting room of a new game: "wait" (friends come in), then "choose" once the host starts it: every
## player chooses his house at the same time, seeing the others' choices; the game begins when all
## have chosen, and the bots get the castles left.
var _lobby_phase := "wait"
var _cli := false
## Survive a scene reload: the command line is used only at the very first start, and a
## message (why we are back) is shown on the title screen.
static var _started := false
static var _title_message := ""
## Joining a friend's game with a password: where we were going ({"via": "ip"/"steam", "to", "name"}),
## the password typed, and whether the title screen asks for it (the host said it is needed / wrong).
static var _join_to: Dictionary = {}
static var _join_password := ""
static var _ask_password := 0     # 0: no; 1: the game wants one; 2: the one typed was wrong
var _opts := {"server": false, "host": false, "join": "", "name": "", "port": DEFAULT_PORT,
	"lag": 0, "bot": false, "quit_after": 0.0, "screenshot": "", "seed": 0, "fight": "", "mode": "solo", "load": "", "riprese": -1, "oro": -1, "lingua": "", "difficolta": "", "arma": "spada", "forte": false, "una": false, "sigillo": false, "house": -1}


func _init() -> void:
	# The game's own text font in place of Godot's built-in one, before any text is laid out.
	ThemeDB.fallback_font = Ink.text_font()


## As the game closes (the window, Cmd+Q, or the menu's quit): let the pictures still being read on
## other threads finish first. A thread decoding a painting or a finisher's frames while the engine
## shut down crashed it on quit (signal 11).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_clean()
	elif what == NOTIFICATION_PREDELETE:
		ArenaView.drain()
		SpriteKnightView.drain()


## Every way out of the game (Cmd+Q, the window's close button, the menu's Esci): the sounds
## stopped, then a moment for the audio server to let go of them, then out. Quitting while the
## menu music still played left its stream alive past the engine (the leak warnings at exit).
func _quit_clean(code := 0) -> void:
	if _quitting:
		return
	_quitting = true
	# Nothing of the game runs on while it closes: Music.release() takes every player's stream away,
	# and the map's sound loops (world_view.gd _update_ambience) would play them again, streamless.
	# (The world, the arena and the menus each have their own process mode: each is stopped.)
	process_mode = Node.PROCESS_MODE_DISABLED
	for n: Node in get_children():
		n.process_mode = Node.PROCESS_MODE_DISABLED
	ArenaView.drain()
	SpriteKnightView.drain()
	Music.release()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(code)


func _ready() -> void:
	get_tree().auto_accept_quit = false   # _quit_clean says when
	var teatro := OS.get_environment("TEATRO")   # a theatre scene alone: 1 the trial, locanda the old prologue (locanda_en in English), prologo2 the prologue (prologo2_en), finale the end (finale_en in English)
	if teatro != "":
		var show: Node = (preload("res://scripts/teatro_locanda.gd") if teatro.begins_with("locanda") \
			else preload("res://scripts/teatro_prologo2.gd") if teatro.begins_with("prologo2") \
			else preload("res://scripts/teatro_finale.gd") if teatro.begins_with("finale") \
			else preload("res://scripts/teatro_prologo.gd")).new()
		if teatro.ends_with("_en"):
			show.lang = "en"
		show.finished.connect(get_tree().quit)
		add_child(show)
		return
	Watchdog.start()
	process_priority = 1000    # the last code of each frame: after it, "motore" (the engine draws)
	_setup_input_map()
	if not _started:
		_parse_args()
		if Demo.on():   # the demo is played alone: no server, no joining (--host plays it alone)
			_opts["server"] = false
			_opts["join"] = ""
			_opts["mode"] = "solo"
	_started = true
	# Steam (who the player is, invites), not for command-line runs (tests, servers).
	if not _opts["server"] and not _opts["host"] and str(_opts["join"]).is_empty():
		SteamLink.start()
	Settings.apply()
	if OS.get_environment("KNIGHT_TIME_SCALE") != "":   # tests: the game's time runs this many times faster
		var k := clampf(float(OS.get_environment("KNIGHT_TIME_SCALE")), 0.1, 50.0)
		Engine.time_scale = k
		Engine.physics_ticks_per_second = int(60 * k)   # the same steps as at normal speed, more of them
		Engine.max_physics_steps_per_frame = int(8 * k)
	if not str(_opts["lingua"]).is_empty():   # --lingua en: this run only, the saved setting stays as it is
		Lingua.apply(str(_opts["lingua"]))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_game = Game.new()
	_game.name = "Game"
	add_child(_game)
	_world = World.new()
	_world.name = "World"
	_world.game = _game
	add_child(_world)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	_game.process_mode = Node.PROCESS_MODE_PAUSABLE
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	_menus = Menus.new()
	_menus.main = self
	add_child(_menus)
	_menus.visible = false
	_steam = SteamLink.new()
	_steam.name = "Steam"
	add_child(_steam)
	_steam.lobby_ready.connect(_on_steam_lobby_ready)
	_steam.lobby_entered.connect(_on_steam_lobby_entered)
	_steam.lobby_failed.connect(func() -> void: _fail("Non riesco a entrare nella partita dell'amico."))
	_steam.join_asked.connect(menu_join_steam)
	if OS.get_environment("TRAILER") == "1" or OS.get_environment("GIRO") in ["1", "2"]:
		# The trailer (scripts/trailer.gd) or the tour of the game (scripts/giro.gd) plays itself.
		var director: Node = (preload("res://scripts/giro.gd") if OS.get_environment("GIRO") in ["1", "2"] \
			else preload("res://scripts/trailer.gd")).new()
		director.main = self
		director.world = _world
		director.game = _game
		_world.director = director
		add_child(director)

	if not str(_opts["screenshot"]).is_empty():
		get_tree().create_timer(float(_opts["quit_after"]) * 0.7).timeout.connect(func() -> void:
			get_viewport().get_texture().get_image().save_png(_opts["screenshot"])
			print("screenshot saved"))

	# Test (shots for the store pages): SCATTI=<prefix> saves <prefix>_<n>.png every SCATTI_OGNI s
	# (default 1), SCATTI_N of them (default 10), the first after SCATTI_DA s (default 3).
	var burst := OS.get_environment("SCATTI")
	if not burst.is_empty():
		var every := float(OS.get_environment("SCATTI_OGNI")) if OS.get_environment("SCATTI_OGNI") != "" else 1.0
		var count := int(OS.get_environment("SCATTI_N")) if OS.get_environment("SCATTI_N") != "" else 10
		var first := float(OS.get_environment("SCATTI_DA")) if OS.get_environment("SCATTI_DA") != "" else 3.0
		for n in count:
			get_tree().create_timer(first + every * n).timeout.connect(func() -> void:
				get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [burst, n]))

	if _opts["quit_after"] > 0.0:
		get_tree().create_timer(_opts["quit_after"]).timeout.connect(_quit_gracefully)

	if _opts["server"]:
		_cli = true
		_host(true)
	elif _opts["host"]:
		_cli = true
		_host(false)
	elif not str(_opts["join"]).is_empty():
		_cli = true
		_join(_opts["join"])
	else:
		_menus.show_title(_title_message)
		_title_message = ""
		if _ask_password != 0:   # the friend's game wants a password: ask it, then try again
			_menus.show_password(_ask_password == 2)
			_ask_password = 0
		_menu_test(OS.get_environment("MENU_TEST"))
		var invited := SteamLink.take_launch_lobby()   # the game was started from a friend's invite
		if invited != 0:
			menu_join_steam(invited)


## MENU_TEST=nuova|carica|partecipa|password|opzioni|sala|pausa|demo_fine|bot|schermo|ospita|casate: opens that screen at start (to check the art).
## MENU_TEST=casate: the house-selection screen; CASATA_FOCUS=n opens that house's panel (its clip plays),
## CASATA_SCEGLI=n chooses that house after 2 s.
func _menu_test(which: String) -> void:
	match which:
		"nuova": _menus.show_new_game()
		"casate":
			var s := HouseSelect.new()
			s.taken = {3: "Marta"} if OS.get_environment("CASATA_PRESA") == "1" else {}
			if Demo.on():
				s.locked = [0, 2, 3]
			add_child(s)
			_menus.visible = false
			if OS.get_environment("CASATA_FOCUS") != "":
				s.call_deferred("_set_focus", int(OS.get_environment("CASATA_FOCUS")))
			s.chosen.connect(func(h: int) -> void: print("casata scelta: %s" % WorldSim.HOUSES[h]))
			if OS.get_environment("CASATA_SCEGLI") != "":   # and chooses it after 2 s (the motto is said)
				get_tree().create_timer(2.0).timeout.connect(s._pick.bind(int(OS.get_environment("CASATA_SCEGLI"))))
		"carica": _menus.show_saves()
		"password": _menus.show_password(OS.get_environment("PASSWORD_SBAGLIATA") == "1")
		"partecipa": _menus.show_join()
		"opzioni": _menus.show_options(_menus.show_title)
		"sala": _menus.show_lobby(true, [{"name": "Danilo", "here": true, "note": "ospita", "home": 1},
			{"name": "Pippo", "here": true, "note": "pronto", "home": 3}, {"name": "Bot", "here": false, "note": "lo guida il computer"},
			{"name": "Posto libero", "here": false, "note": "resta libero: un amico può entrare dopo"}], ["192.168.1.20"], "Danilo",
			{"players": 2, "min": 2, "bots": 1, "bots_max": 2, "password": "drago", "difficulty": "difficile",
			"difficulty_fixed": OS.get_environment("SALA_RIPRESA") == "1"})   # SALA_RIPRESA=1: a saved game's room
		"demo_fine":   # the demo's end screen
			_menus.show_demo_end()
		"pausa":
			_menus._in_game = true
			_menus.show_pause(true, false, true, ["192.168.1.20"])
		"bot":   # a new game against bots from the title screen, after 3 s (as a player would)
			_opts["port"] = int(OS.get_environment("MENU_PORT")) if OS.get_environment("MENU_PORT") != "" else DEFAULT_PORT
			get_tree().create_timer(3.0).timeout.connect(menu_new_game.bind("bot", "Prova"))
		"schermo":   # full screen turned on from the options, then a new game against bots
			_opts["port"] = int(OS.get_environment("MENU_PORT")) if OS.get_environment("MENU_PORT") != "" else DEFAULT_PORT
			_menus.show_options(_menus.show_title)
			get_tree().create_timer(2.0).timeout.connect(func() -> void: Settings.set_value("fullscreen", true))
			get_tree().create_timer(5.0).timeout.connect(func() -> void: _menus.show_title())
			get_tree().create_timer(7.0).timeout.connect(menu_new_game.bind("bot", "Prova"))
		"ospita":   # a waiting room that starts by itself after 6 s (network test; LOBBY_BOT=n: n bots;
		            # LOBBY_PASSWORD=p: the game's password; LOBBY_DIFFICOLTA=d: its difficulty)
			_opts["port"] = int(OS.get_environment("MENU_PORT")) if OS.get_environment("MENU_PORT") != "" else DEFAULT_PORT
			await menu_new_game("amici", "Host")
			_lobby_password = OS.get_environment("LOBBY_PASSWORD")
			if OS.get_environment("LOBBY_DIFFICOLTA") != "":
				_lobby_difficulty = OS.get_environment("LOBBY_DIFFICOLTA")
			if OS.get_environment("LOBBY_BOT") != "":
				_lobby_bots = int(OS.get_environment("LOBBY_BOT"))
			get_tree().create_timer(6.0).timeout.connect(menu_start_lobby)


## Close the connection first so the other side sees a clean disconnect,
## then give ENet a moment to flush before exiting.
func _quit_gracefully() -> void:
	print("quit-after reached")
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	_close_peer()
	_quit_clean()


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var a := args[i]
		var nxt := args[i + 1] if i + 1 < args.size() else ""
		match a:
			"--server": _opts["server"] = true
			"--host": _opts["host"] = true
			"--bot": _opts["bot"] = true
			"--join":
				_opts["join"] = nxt if not nxt.is_empty() else "127.0.0.1"; i += 1
			"--continue":
				_opts["load"] = Saves.latest()
			"--load":
				_opts["load"] = nxt; i += 1
			"--mode":
				_opts["mode"] = nxt; i += 1
			"--seed":
				_opts["seed"] = int(nxt); i += 1
			"--name":
				_opts["name"] = nxt; i += 1
			"--password":
				_join_password = nxt; i += 1
			"--port":
				_opts["port"] = int(nxt); i += 1
			"--lag":
				_opts["lag"] = int(nxt); i += 1
			"--quit-after":
				_opts["quit_after"] = float(nxt); i += 1
			"--fight":
				_opts["fight"] = nxt; i += 1
			"--screenshot":
				_opts["screenshot"] = nxt; i += 1
			"--riprese":   # filming the trailer (docs/trailer_vigilans.md): full gear, horse, gold
				_opts["riprese"] = maxi(int(_opts["riprese"]), 0)
			"--sigillo":   # with --riprese --fight: a Seal in the lair's loot, or in the rival's pack
				_opts["sigillo"] = true
			"--arma":   # with --riprese: spada, ascia, mazza or spadone
				_opts["arma"] = nxt; i += 1
			"--una":   # with --fight: only the first fight, then free on the map (to film what comes after)
				_opts["una"] = true
			"--forte":   # with --riprese: the Ruins' epic gear and every potion's effect in every fight (filming on hard)
				_opts["forte"] = true
			"--lingua":   # it / en for this run (trailer shots in English), without touching the options
				_opts["lingua"] = nxt; i += 1
			"--difficolta":   # facile / medio / difficile / hardcore for this new game (trailer shots), without touching the options
				_opts["difficolta"] = nxt; i += 1
			"--oro":   # a new game with this much gold (to try the shops)
				_opts["oro"] = maxi(int(nxt), 0); i += 1
			"--sigilli":   # with --riprese: this many Seals already in the pack
				_opts["riprese"] = clampi(int(nxt), 0, 4); i += 1
		i += 1


func _player_name() -> String:
	if not _menu_name.is_empty():
		return _menu_name
	if not str(_opts["name"]).is_empty():
		return str(_opts["name"])
	return Profile.player_name() if not Profile.player_name().is_empty() else "Cavaliere"


## Opens the network game as host (dedicated: nobody plays here). reserved: friends from the
## waiting room ({name, owner}), their knights kept for them.
func _host(dedicated: bool, reserved: Array = []) -> void:
	if not _networked():
		if not _listen():
			return
	print("server listening on port %d (%s)" % [_opts["port"], "dedicated" if dedicated else "host+player"])
	_close_menu()
	_game.dedicated = dedicated
	_game.use_bot = bool(_opts["bot"])     # --host --bot: the host plays itself (for tests)
	_world.use_bot = bool(_opts["bot"])
	if not str(_opts["fight"]).is_empty():
		_world.debug_fights = str(_opts["fight"]).split(",", false)
	_world.shooting = int(_opts["riprese"])
	_world.shooting_weapon = str(_opts["arma"])
	_world.shooting_seal = bool(_opts["sigillo"])
	_world.shooting_strong = bool(_opts["forte"])
	_world.debug_once = bool(_opts["una"])
	if not str(_opts["difficolta"]).is_empty():
		_world.difficulty_choice = str(_opts["difficolta"])
	_world.start_gold = int(_opts["oro"])
	_world.house_choice = int(_opts["house"])
	# Filming: the views leave out the key hints and the names over the fighters.
	Engine.set_meta("riprese", int(_opts["riprese"]) >= 0)
	# Test runs (--quit-after, --fight, UI_TEST, MENU_TEST) do not leave saved games behind, unless KNIGHT_SAVE=1.
	_world.saving = OS.get_environment("KNIGHT_SAVE") == "1" or (float(_opts["quit_after"]) <= 0.0 \
		and str(_opts["fight"]).is_empty() and OS.get_environment("UI_TEST").is_empty() \
		and OS.get_environment("MENU_TEST").is_empty() \
		and OS.get_environment("TRAILER").is_empty() and OS.get_environment("GIRO").is_empty() \
		and int(_opts["riprese"]) < 0)
	var saved := Saves.read(str(_opts["load"])) if not str(_opts["load"]).is_empty() else {}
	if not str(_opts["load"]).is_empty() and saved.is_empty():
		push_warning("saved game %s not found: starting a new one" % _opts["load"])
	Watchdog.step = "avvio del mondo"
	_world.start_server(dedicated, _player_name(), int(_opts["seed"]), str(_opts["mode"]), saved, reserved)


## A connection is open (ENet over IP, or Steam).
func _networked() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not peer is OfflineMultiplayerPeer


## Closes the connection, whatever it is, and leaves the Steam lobby.
func _close_peer() -> void:
	if _networked():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	SteamLink.leave()


func _listen() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(int(_opts["port"]), MAX_PEERS)
	if err != OK:
		_fail(tr("Impossibile ospitare la partita (porta %d): %s") % [_opts["port"], error_string(err)])
		return false
	multiplayer.multiplayer_peer = peer
	return true


func _join(address: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, int(_opts["port"]))
	if err != OK:
		_fail(tr("Impossibile connettersi: %s") % error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	print("joining %s:%d" % [address, _opts["port"]])


# --- Through Steam --------------------------------------------------------------------------

## The host's Steam lobby is there: friends reach the host through Steam from now on.
func _on_steam_lobby_ready(lobby_id: int) -> void:
	if lobby_id == 0:
		_fail("Steam non ha aperto la partita agli amici: riprova.")
		return
	var peer := SteamLink.new_peer()
	var err: int = peer.call("create_host", 0) if peer != null else ERR_UNAVAILABLE
	if err != OK:
		_fail(tr("Impossibile ospitare la partita su Steam: %s") % error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	print("steam lobby %d" % lobby_id)
	_lobby_changed()


## Joins a friend's game from a Steam invite (accepted now, or the one the game was started from).
func menu_join_steam(lobby_id: int) -> void:
	if Demo.on():
		return   # the demo is played alone: invites and the friends list lead nowhere
	if _in_game or _lobby_open:
		return   # already playing or hosting: the invite waits for the friends list
	_join_to = {"via": "steam", "to": lobby_id}
	_refused = ""
	_menu_name = _player_name()
	_close_peer()
	if _menus != null:
		_menus.set_status("Entro nella partita dell'amico...")
	_steam.join_lobby(lobby_id)


## In the friend's lobby: connect to the friend who hosts it.
func _on_steam_lobby_entered(owner_id: int) -> void:
	var peer := SteamLink.new_peer()
	var err: int = peer.call("create_client", owner_id, 0) if peer != null else ERR_UNAVAILABLE
	if err != OK:
		_fail(tr("Impossibile connettersi: %s") % error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	print("joining %d through steam" % owner_id)


func _on_connected() -> void:
	print("connected_to_server as %d" % multiplayer.get_unique_id())
	lobby_hello.rpc_id(1, _player_name(), Profile.id(), _join_password)
	_join_password = ""   # used once: coming back after leaving, it is asked again


## Into the running game (the host said so).
func _enter_game() -> void:
	_close_menu()
	_game.lag_ms = int(_opts["lag"])
	_game.use_bot = bool(_opts["bot"])
	_world.lag_ms = int(_opts["lag"])
	_world.use_bot = bool(_opts["bot"])
	if not str(_opts["fight"]).is_empty():
		_world.debug_fights = str(_opts["fight"]).split(",", false)
	_world.start_client(_player_name())


func _on_connection_failed() -> void:
	print("connection_failed")
	var steam := SteamLink.lobby_id != 0
	_close_peer()
	_fail("Connessione fallita: l'amico ha chiuso la partita?" if steam \
		else "Connessione fallita: controlla l'indirizzo e che l'amico stia ospitando.")


func _on_server_disconnected() -> void:
	print("server_disconnected")
	_close_peer()
	if _world != null and _world.in_finale() and not _cli:
		_world.finale_cut = true
		return   # the finale plays on; it goes back to the title when it is over
	if _cli:
		get_tree().quit()
	else:
		_back_to_title(_refused if not _refused.is_empty() else "La partita è stata chiusa da chi la ospitava.")


func _fail(msg: String) -> void:
	push_error(msg)
	if _cli:
		get_tree().quit(1)
	elif _menus != null:
		_menus.set_status(msg)


func _close_menu() -> void:
	if _menus != null:
		_menus.hide_menu()
	_in_game = true


## Reloads everything and shows the title screen (with a message, if any).
func _back_to_title(message: String = "") -> void:
	get_tree().paused = false
	_title_message = message
	_close_peer()
	get_tree().reload_current_scene.call_deferred()


# --- Menu actions (called by menus.gd) ----------------------------------------------------

func _process(delta: float) -> void:
	# A frame that took too long: what ran, and where the time went (to hunt stutters).
	if delta > 0.03 and Engine.get_process_frames() > 120:
		print("[scatto] %d ms (fps %d)  logica %.1f ms  fisica %.1f ms  disegni %d  oggetti %d  ultimo: %s" % [
			int(delta * 1000.0), int(Engine.get_frames_per_second()),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), Watchdog.step])
	Watchdog.step = "motore (disegno, video, suoni)"


func _exit_tree() -> void:
	Watchdog.stop()


func menu_new_game(mode: String, p_name: String) -> void:
	Watchdog.step = "nuova partita (avvio)"
	if Demo.on():
		mode = "solo"
	_menu_name = p_name
	_opts["mode"] = mode
	_opts["load"] = ""
	await _prologue()
	_world.intro = true   # the game starts inside his castle
	if mode == "amici":   # with friends the houses are chosen together, when the host starts the game
		_opts["house"] = -1
		_menus.visible = true
		_open_lobby({})
		return
	var home := await _choose_house({})
	if home == -2:   # Esc on the house screen: back to the new game screen
		_menus.visible = true
		_menus.show_new_game()
		return
	_opts["house"] = home
	_host(false)


## The prologue (scripts/teatro_prologo2.gd) before every new game, over the hidden menus; held Esc
## skips it. Not without a screen (tests, servers) nor with env PROLOGO=0.
func _prologue() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_environment("PROLOGO") == "0":
		return
	Watchdog.step = "prologo"
	_menus.visible = false
	var show: Node = preload("res://scripts/teatro_prologo2.gd").new()
	add_child(show)
	await show.finished
	show.queue_free()   # the menus stay hidden: the game (or the lobby) opens next
	Watchdog.step = "nuova partita (avvio)"


## The house-selection screen (scripts/house_select.gd) over the hidden menus. `taken`: houses others
## chose already ({home: name}). Returns the house, -2 if the player went back, -1 without a screen
## (tests, servers: then the castle is drawn by lot). In the demo only the De' Ferrai can be chosen.
func _choose_house(taken: Dictionary) -> int:
	if OS.get_environment("CASATA") != "":   # tests and automatic runs: this house, no screen
		return int(OS.get_environment("CASATA"))
	if DisplayServer.get_name() == "headless" or _cli or not OS.get_environment("MENU_TEST").is_empty():
		return -1
	_menus.visible = false
	var s := HouseSelect.new()
	s.taken = taken
	if Demo.on():
		s.locked = range(WorldSim.HOUSES.size()).filter(func(h: int) -> bool: return h != WorldSim.DEMO_HOME)
	_house_screen = s
	add_child(s)
	var res := [-3]
	s.chosen.connect(func(h: int) -> void: res[0] = h)
	s.cancelled.connect(func() -> void: res[0] = -2)
	while res[0] == -3 and is_instance_valid(s):
		await get_tree().process_frame
	if is_instance_valid(s):
		s.queue_free()
	_house_screen = null
	return res[0] if res[0] != -3 else -1


## The house screen without waiting for it (the waiting room goes on under it). on_pick: the house
## the moment it is chosen; on_done: after its motto; on_cancel: Esc. Without a screen (tests) the
## house is CASATA's, or -1 (a castle by lot), at once.
func _open_house_screen(taken: Dictionary, on_pick: Callable, on_done: Callable, on_cancel: Callable) -> void:
	_close_house_screen()
	if OS.get_environment("CASATA") != "" or DisplayServer.get_name() == "headless" or _cli \
			or not OS.get_environment("MENU_TEST").is_empty():
		var h := int(OS.get_environment("CASATA")) if OS.get_environment("CASATA") != "" else -1
		if taken.has(h):
			h = -1
		on_pick.call(h)
		on_done.call(h)
		return
	_menus.visible = false
	var s := HouseSelect.new()
	s.taken = taken
	_house_screen = s
	add_child(s)
	s.picked.connect(on_pick)
	s.chosen.connect(func(h: int) -> void:
		_close_house_screen()
		on_done.call(h))
	s.cancelled.connect(func() -> void:
		_close_house_screen()
		_menus.visible = true
		on_cancel.call())


func _close_house_screen() -> void:
	if _house_screen != null and is_instance_valid(_house_screen):
		_house_screen.queue_free()
	_house_screen = null


func menu_resume(id: String) -> void:
	var saved := Saves.read(id)
	if saved.is_empty():
		_menus.show_title("Questa partita non si può aprire.")
		return
	if Demo.on() and str(saved["meta"]["mode"]) == "amici":   # the demo is played alone
		_menus.show_title("Questa partita non si può aprire.")
		return
	_opts["load"] = id
	_opts["mode"] = str(saved["meta"]["mode"])
	if _opts["mode"] == "amici":
		_open_lobby(saved)
	else:
		_host(false)


func menu_join(address: String, p_name: String) -> void:
	if Demo.on():
		return   # the demo is played alone
	_join_to = {"via": "ip", "to": address, "name": p_name}
	_menu_name = p_name
	_refused = ""
	_join(address)


func menu_start_lobby() -> void:
	if _lobby.size() < LOBBY_MIN_PLAYERS or _lobby_phase != "wait":
		return
	if not _lobby_saved.is_empty():   # a saved game: the knights are there already
		_lobby_begin()
		return
	_lobby_phase = "choose"
	for r: Dictionary in _lobby:
		r["home"] = -1
		r["chose"] = false
	_lobby_changed()
	_host_choose()


## The host's own house screen, in the choosing phase.
func _host_choose() -> void:
	_open_house_screen(_lobby_taken(1),
		func(h: int) -> void: _lobby_claim(1, h, false),
		func(h: int) -> void:
			_menus.visible = true
			if not _lobby_claim(1, h, true) and _lobby_phase == "choose":
				_host_choose(),   # a friend took it a moment before: choose again
		func() -> void: _lobby_cancel_choose())


## Esc on the host's house screen: back to the waiting room, the friends' screens close too.
func _lobby_cancel_choose() -> void:
	_lobby_phase = "wait"
	for r: Dictionary in _lobby:
		r["home"] = -1
		r["chose"] = false
	_menus.visible = true
	_lobby_changed()


## The houses others hold, as the house screen of player `id` shows them ({home: name}).
func _lobby_taken(id: int) -> Dictionary:
	var taken := {}
	for r: Dictionary in _lobby:
		if int(r["id"]) != id and int(r.get("home", -1)) >= 0:
			taken[int(r["home"])] = str(r["name"])
	return taken


## Player `id` takes a house (done: his choice is over, the motto said; home -1: a castle by lot).
## False if someone else holds it.
func _lobby_claim(id: int, home: int, done: bool) -> bool:
	if _lobby_phase != "choose":
		return false
	if home >= 0 and (home >= WorldSim.HOUSES.size() or _lobby_taken(id).has(home)):
		return false
	for r: Dictionary in _lobby:
		if int(r["id"]) == id:
			r["home"] = home
			r["chose"] = bool(r.get("chose", false)) or done
	_lobby_changed()
	_lobby_check_chosen()
	return true


## Everyone has chosen: the game begins (the bots take the castles left).
func _lobby_check_chosen() -> void:
	if _lobby_phase != "choose":
		return
	if _lobby.size() < LOBBY_MIN_PLAYERS:   # someone left while choosing: back to waiting
		_lobby_cancel_choose()
		_close_house_screen()
		return
	if _lobby.all(func(r: Dictionary) -> bool: return bool(r.get("chose", false))):
		_lobby_begin()


func _lobby_begin() -> void:
	var reserved: Array = []
	for row: Dictionary in _lobby:
		if int(row["id"]) != 1:
			reserved.append({"name": row["name"], "owner": row["owner"], "home": int(row.get("home", -1))})
	var guests: Array = _lobby.map(func(r: Dictionary) -> int: return int(r["id"])).filter(func(id: int) -> bool: return id != 1)
	_lobby_open = false
	_lobby_phase = "wait"
	if _lobby_saved.is_empty():
		_world.bots_max = _bots_in_lobby()
		_opts["house"] = int(_lobby[0].get("home", -1))
	_world.password = _lobby_password
	_world.difficulty_choice = _lobby_difficulty
	_host(false, reserved)
	for id: int in guests:
		lobby_go.rpc_id(id, _world.difficulty(), _lobby_saved.is_empty())


## The host changes how many bots come in (step: +1 or -1).
func menu_lobby_bots(step: int) -> void:
	if not _lobby_open or _lobby_phase != "wait":
		return
	_lobby_bots = clampi(_bots_in_lobby() + step, 0, 4 - _lobby.size())
	_lobby_changed()


## The bots that come in if the game starts now: the host's choice, in the seats nobody took.
func _bots_in_lobby() -> int:
	return clampi(_lobby_bots, 0, maxi(0, 4 - _lobby.size()))


## A new game's password, ready in the waiting room (the host may change it or clear it): two
## English words and a number, easy to say to a friend.
const PASSWORD_WORDS := ["dragon", "raven", "castle", "shield", "sword", "tower", "falcon", "wolf", "oak",
	"ember", "river", "storm", "crown", "lance", "banner", "moon", "stone", "forest", "marsh", "hill",
	"knight", "boar", "stag", "iron", "ash", "frost", "torch", "bridge", "gate", "owl"]

static func _random_password() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var a: String = PASSWORD_WORDS[rng.randi() % PASSWORD_WORDS.size()]
	var b: String = PASSWORD_WORDS[rng.randi() % PASSWORD_WORDS.size()]
	while b == a:
		b = PASSWORD_WORDS[rng.randi() % PASSWORD_WORDS.size()]
	return "%s-%s-%d" % [a, b, rng.randi_range(10, 99)]


## The host chooses the game's difficulty in the waiting room (a new game; it is fixed once it starts).
func menu_lobby_difficulty(key: String) -> void:
	if _lobby_open and _lobby_phase == "wait" and _lobby_saved.is_empty():
		_lobby_difficulty = key
		_lobby_changed()


## In a game with friends the difficulty is the game's, fixed when it was made: the options show it
## and do not change it (also on a friend's screen, where they never counted). "" when it is free.
func locked_difficulty() -> String:
	if not _in_game:
		return ""
	if multiplayer.is_server():
		return _world.sim.difficulty if _world.sim != null else ""
	return _game_difficulty


## The host types the game's password in the waiting room ("" for none).
func menu_lobby_password(text: String) -> void:
	_lobby_password = text.strip_edges()


## The password for a friend's game, typed on the title screen: try to join again with it.
func menu_join_password(text: String) -> void:
	_join_password = text.strip_edges()
	if str(_join_to.get("via", "")) == "steam":
		menu_join_steam(int(_join_to["to"]))
	elif not _join_to.is_empty():
		menu_join(str(_join_to["to"]), str(_join_to.get("name", _player_name())))


func menu_leave_lobby() -> void:
	_lobby_open = false
	_back_to_title()


func menu_close_pause() -> void:
	_menus.hide_menu()
	get_tree().paused = false


## "Abbandona tutorial" / "Abbandona la prova" in the menu: out of the Castellano's arena, back to him.
func menu_leave_training() -> void:
	menu_close_pause()
	if _world != null and _world.view != null and _world.game != null and _world.game.in_match():
		_world.view.castellano_after = "menu"
		_world.game.leave_training.rpc_id(1)


## The demo is over (scripts/demo.gd, world.gd _demo_step): the game stops under its end screen.
func demo_over() -> void:
	get_tree().paused = true
	_menus.show_demo_end()


func menu_exit_to_title() -> void:
	if multiplayer.is_server() and _world.sim != null:
		_world.save_now()
	_back_to_title()


func menu_quit() -> void:
	if multiplayer.is_server() and _world.sim != null:
		_world.save_now()
	_quit_clean()


func _unhandled_input(event: InputEvent) -> void:
	if not _in_game or _cli or not event.is_action_pressed("menu") or event.is_echo():
		return
	if _world != null and _world.in_finale():
		return   # Esc skips the finale's parts
	if _menus.visible:
		menu_close_pause()
		get_viewport().set_input_as_handled()
		return
	var view = _world.view
	# In the Castellano's alley (his lesson, a weapon trial) the menu offers to walk out of it.
	var training := ""
	if view != null and _world.game != null and _world.game.in_match():
		training = str(view.castellano_after)
	# The squares and the loot / backpack screen use Esc themselves.
	if training.is_empty() and view != null and ((view.village != null and str(view.village.mode) != "") \
			or (view.loot_screen != null and view.loot_screen.visible)):
		return
	var host := multiplayer.is_server()
	var pause := host and _world.mode == "solo"
	get_tree().paused = pause
	var friends := host and _world.mode == "amici"
	_menus.show_pause(host, pause, friends, [] if SteamLink.on() or not friends else _addresses(), training)
	get_viewport().set_input_as_handled()


# --- Waiting room -----------------------------------------------------------------------

## The host opens the waiting room of a game with friends (saved: a game to carry on, or {}).
func _open_lobby(saved: Dictionary) -> void:
	_lobby_open = true
	_lobby_saved = saved
	_lobby_bots = 3
	_lobby_phase = "wait"
	_lobby_difficulty = str(Settings.get_value("difficolta"))
	if not saved.is_empty() and not str(saved["world"].get("difficulty", "")).is_empty():
		_lobby_difficulty = str(saved["world"]["difficulty"])   # a saved game keeps its own
	_lobby_password = str(saved["meta"].get("password", "")) if not saved.is_empty() else _random_password()
	_lobby = [{"id": 1, "name": _player_name(), "owner": Profile.id(), "home": -1}]
	if SteamLink.on():   # friends come in through Steam: the room shows once the lobby is there
		_menus.set_status("Apro la partita agli amici su Steam...")
		_steam.host_lobby()
		return
	if not _listen():
		_lobby_open = false
		return
	_lobby_changed()


## Four seats as the waiting room shows them: who is here, and the knights of a saved game.
func _lobby_rows() -> Array:
	var rows: Array = []
	var used := {}
	if not _lobby_saved.is_empty():
		for p: Dictionary in _lobby_saved["world"]["players"]:
			var owner := str(p.get("owner", ""))
			var who: Dictionary = {}
			for r: Dictionary in _lobby:
				if WorldSim.same_owner(owner, str(r["owner"])):
					who = r
			if not who.is_empty():
				used[str(who["owner"])] = true
			rows.append({"name": p["name"], "here": not who.is_empty(),
				"note": ("pronto" if not who.is_empty() else ("bot" if owner.is_empty() else "aspetta chi lo giocava"))})
		for r: Dictionary in _lobby:
			if not used.has(str(r["owner"])):
				rows.append({"name": r["name"], "here": true, "note": "nuovo: prende il posto di un bot"})
		return rows
	for r: Dictionary in _lobby:
		var home := int(r.get("home", -1))
		var note := "ospita" if int(r["id"]) == 1 else "pronto"
		if _lobby_phase == "choose":
			note = "ha scelto" if bool(r.get("chose", false)) else "sceglie la casata"
		rows.append({"name": r["name"], "here": true, "note": note, "id": int(r["id"]), "home": home})
	for i in _bots_in_lobby():
		rows.append({"name": "Bot", "here": false, "note": "sceglie per ultimo" if _lobby_phase == "choose" else "lo guida il computer"})
	while rows.size() < 4:
		rows.append({"name": "Posto libero", "here": false, "note": "resta libero: un amico può entrare dopo"})
	return rows


func _lobby_changed() -> void:
	var rows := _lobby_rows()
	var host_name := str(_lobby[0]["name"])
	var choosing := _lobby_phase == "choose"
	var lobby := {"players": _lobby.size(), "min": LOBBY_MIN_PLAYERS, "password": _lobby_password, "choosing": choosing,
		"difficulty": _lobby_difficulty, "difficulty_fixed": not _lobby_saved.is_empty(),
		"bots": _bots_in_lobby() if _lobby_saved.is_empty() else -1, "bots_max": 4 - _lobby.size()}
	_menus.show_lobby(true, rows, [] if SteamLink.on() else _addresses(), host_name, lobby)
	if choosing and _house_screen != null and is_instance_valid(_house_screen):
		_house_screen.set_taken(_lobby_taken(1))
	for r: Dictionary in _lobby:
		if int(r["id"]) != 1:
			lobby_state.rpc_id(int(r["id"]), rows, host_name, choosing, _lobby_difficulty, not _lobby_saved.is_empty())


static func _addresses() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a: String) -> bool:
		return a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."))


func _on_peer_left(id: int) -> void:
	if _lobby_open:
		_lobby = _lobby.filter(func(r: Dictionary) -> bool: return int(r["id"]) != id)
		_lobby_changed()
		_lobby_check_chosen()


## A friend says hello: into the game if it is running, into the waiting room if it is open.
@rpc("any_peer", "reliable")
func lobby_hello(p_name: String, owner: String, password: String = "") -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	# A game with a password: only who types it comes in (the Steam invite or the address is not enough).
	var wanted: String = _world.password if _world.sim != null else _lobby_password
	if not wanted.is_empty() and password != wanted:
		lobby_password.rpc_id(id, not password.is_empty())
		return
	if _world.sim != null:
		if _world.mode == "amici":
			lobby_go.rpc_id(id, _world.difficulty())
		else:
			lobby_refused.rpc_id(id, "Questa partita non è aperta agli amici.")
		return
	if not _lobby_open:
		lobby_refused.rpc_id(id, "Qui non si sta ospitando nessuna partita.")
		return
	if _lobby.size() >= 4:
		lobby_refused.rpc_id(id, "La sala d'attesa è piena.")
		return
	_lobby.append({"id": id, "name": p_name.strip_edges().left(16), "owner": owner.left(64), "home": -1, "chose": false})
	_lobby_changed()


## The waiting room as the host sees it. choosing: the host started, everyone chooses his house now.
@rpc("authority", "reliable")
func lobby_state(rows: Array, host_name: String, choosing: bool, difficulty: String, resumed: bool) -> void:
	_menus.show_lobby(false, rows, [], host_name, {"choosing": choosing, "difficulty": difficulty, "difficulty_fixed": resumed})
	var taken := {}
	for r: Dictionary in rows:
		if int(r.get("home", -1)) >= 0 and int(r.get("id", 0)) != multiplayer.get_unique_id():
			taken[int(r["home"])] = str(r["name"])
	var open := _house_screen != null and is_instance_valid(_house_screen)
	if not choosing:   # waiting, or the host went back to waiting
		_my_chosen = false
		if open:
			_close_house_screen()
			_menus.visible = true
		return
	if open:
		_house_screen.set_taken(taken)
	elif not _my_chosen:
		_open_house_screen(taken,
			func(h: int) -> void:
				if _networked():
					lobby_house.rpc_id(1, h, false),
			func(h: int) -> void:
				_my_chosen = true
				_menus.visible = true
				if _networked():
					lobby_house.rpc_id(1, h, true),
			func() -> void: menu_leave_lobby())


## A friend chose his house (done: the motto said, his choice is over).
@rpc("any_peer", "reliable")
func lobby_house(home: int, done: bool) -> void:
	if not multiplayer.is_server() or not _lobby_open:
		return
	var id := multiplayer.get_remote_sender_id()
	if not _lobby_claim(id, home, done) and _lobby_phase == "choose":
		lobby_house_taken.rpc_id(id)
		_lobby_changed()   # and the room again: his screen reopens without that house


## The house we chose was taken a moment before: the screen opens again, without it.
@rpc("authority", "reliable")
func lobby_house_taken() -> void:
	_my_chosen = false
	_close_house_screen()


## new_game: the game starts now, from the waiting room: the friend starts inside his castle too
## (not when he comes into a game already running, nor into a saved one).
@rpc("authority", "reliable")
func lobby_go(difficulty: String, new_game: bool = false) -> void:
	_game_difficulty = difficulty
	_world.intro = new_game
	_close_house_screen()
	_my_chosen = false
	_enter_game()


## The host's game wants a password (wrong: the one we sent is not it): back to the title, which asks it.
@rpc("authority", "reliable")
func lobby_password(wrong: bool) -> void:
	if _cli:
		push_error("password %s" % ("sbagliata" if wrong else "richiesta"))
		get_tree().quit(1)
		return
	_ask_password = 2 if wrong else 1
	_back_to_title()


@rpc("authority", "reliable")
func lobby_refused(msg: String) -> void:
	_refused = msg
	if _cli:
		push_error(msg)
	multiplayer.multiplayer_peer.close()


# --- Input map -------------------------------------------------------------------

func _setup_input_map() -> void:
	# The keys are the scheme's (Opzioni > Comandi, scripts/controls.gd): Settings.apply() puts them on.
	_add_action("move_left", [], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_add_action("move_right", [], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_add_action("move_up", [], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_add_action("move_down", [], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	# Held in a fight: left / right step back without turning the knight (without it they turn him).
	_add_action("retreat", [], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_action("attack", [], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("block", [], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("thrust", [], [JOY_BUTTON_X])   # pad: R1 + Square is the thrust (keyboard: forward + attack)
	_add_action("pack_use", [], [JOY_BUTTON_X])   # Square in the pack: drink, put on, take off
	_add_action("bash", [], [JOY_BUTTON_B])   # shoulder bash in one press (keyboard: guard held + attack)
	_add_action("dodge", [], [JOY_BUTTON_A])
	_add_action("interact", [], [JOY_BUTTON_A])
	_add_action("inventory", [], [JOY_BUTTON_Y])
	_add_action("diary", [], [JOY_BUTTON_BACK])   # the diary, in the pack
	_add_action("pack_sell", [], [JOY_BUTTON_LEFT_SHOULDER])   # sell, in the pack in a town
	_add_action("menu", [], [JOY_BUTTON_START])
	Controls.apply(Controls.hand)
	# Godot's own menu actions know only the keyboard: the pad confirms with A (Cross) and goes
	# back with B (Circle).
	_add_pad("ui_accept", JOY_BUTTON_A)
	_add_pad("ui_cancel", JOY_BUTTON_B)


func _add_pad(action: StringName, button: JoyButton) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == button:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = button
	InputMap.action_add_event(action, jb)


func _add_action(action: StringName, keys: Array[Key], buttons: Array[JoyButton],
		axis: JoyAxis = JOY_AXIS_INVALID, axis_value: float = 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if axis != JOY_AXIS_INVALID:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axis
		jm.axis_value = axis_value
		InputMap.action_add_event(action, jm)

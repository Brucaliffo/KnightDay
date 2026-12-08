extends Node
## Steam (GodotSteam GDExtension, addons/godotsteam): who the player is, and games with friends
## through a Steam lobby (invites from the overlay, "Join game" from the friends list) instead of
## an IP address. Everything is optional: with Steam closed, no plugin, headless runs or
## KNIGHT_STEAM=0, on() is false and the game plays over IP as before.
##
## Steam is looked up at run time (Engine.get_singleton), never named in the code, so a build
## where the plugin does not load still runs. No text here reaches the player (tools/testi.py skips
## this file): the messages are in main.gd.
##
## Flow of a game with friends:
##   host:   host_lobby() -> Steam lobby (friends only) -> lobby_ready(lobby_id) -> main makes a
##           SteamMultiplayerPeer host; invite() opens Steam's invite dialog.
##   friend: accepts an invite (or starts the game from one: "+connect_lobby <id>") ->
##           join_lobby() -> lobby_entered(owner) -> main makes a SteamMultiplayerPeer client.

## KnightDay's App ID. 480 is Valve's test app (Spacewar) until Valve gives KnightDay its own:
## change it here and nowhere else.
const APP_ID := 480
const LOBBY_FRIENDS_ONLY := 1          # Steam.LOBBY_TYPE_FRIENDS_ONLY
const ENTER_SUCCESS := 1               # Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS
const LOBBY_CREATED_OK := 1            # Steam.RESULT_OK in lobby_created
const MAX_MEMBERS := 4

signal lobby_ready(lobby_id: int)        # the host's lobby exists (or 0: it could not be made)
signal lobby_entered(owner_id: int)      # a friend is in the host's lobby: connect to owner_id
signal lobby_failed                      # a friend could not enter the lobby
signal join_asked(lobby_id: int)         # an invite was accepted while the game is running

## Initialised once per run (the scene reloads on every return to the title).
static var _tried := false
static var _on := false
static var steam: Object = null
## The lobby we are in (host or friend), 0 when none.
static var lobby_id := 0
## The lobby the game was started from ("+connect_lobby <id>"), taken once.
static var _launch_lobby := 0


static func on() -> bool:
	return _on


## Starts Steam once. False (and the game goes on without it) when there is no Steam to talk to.
static func start() -> bool:
	if _tried:
		return _on
	_tried = true
	if OS.get_environment("KNIGHT_STEAM") == "0" or DisplayServer.get_name() == "headless" \
			or not Engine.has_singleton("Steam"):
		return false
	steam = Engine.get_singleton("Steam")
	# A release build started outside Steam: Steam starts it again (only with KnightDay's own App ID).
	if APP_ID != 480 and OS.has_feature("template") and bool(steam.call("restartAppIfNecessary", APP_ID)):
		Engine.get_main_loop().quit()
		return false
	var r: Dictionary = steam.call("steamInitEx", APP_ID, true)   # true: Steam's callbacks run by themselves
	if int(r.get("status", 1)) != 0:
		print("Steam non disponibile: %s" % str(r.get("verbal", r)))
		steam = null
		return false
	_on = true
	print("Steam: %s (%d), app %d" % [persona_name(), steam_id(), APP_ID])
	_launch_lobby = _lobby_from_args(OS.get_cmdline_args()) if _lobby_from_args(OS.get_cmdline_args()) != 0 \
		else _lobby_from_args(str(steam.call("getLaunchCommandLine")).split(" ", false))
	return true


static func _lobby_from_args(args: PackedStringArray) -> int:
	for i in args.size() - 1:
		if args[i] == "+connect_lobby" and args[i + 1].is_valid_int():
			return int(args[i + 1])
	return 0


## The lobby the game was launched to join (from an invite), once; 0 otherwise.
static func take_launch_lobby() -> int:
	var l := _launch_lobby
	_launch_lobby = 0
	return l


static func steam_id() -> int:
	return int(steam.call("getSteamID")) if _on else 0


static func persona_name() -> String:
	return str(steam.call("getPersonaName")) if _on else ""


func _ready() -> void:
	if not _on:
		return
	steam.connect("lobby_created", _on_lobby_created)
	steam.connect("lobby_joined", _on_lobby_joined)
	steam.connect("join_requested", _on_join_requested)


func _exit_tree() -> void:
	if not _on:
		return
	for s: Array in [["lobby_created", _on_lobby_created], ["lobby_joined", _on_lobby_joined],
			["join_requested", _on_join_requested]]:
		if steam.is_connected(s[0], s[1]):
			steam.disconnect(s[0], s[1])


# --- Host ----------------------------------------------------------------------------------

## Opens a friends-only lobby; lobby_ready says when it is there.
func host_lobby() -> void:
	leave()
	steam.call("createLobby", LOBBY_FRIENDS_ONLY, MAX_MEMBERS)


func _on_lobby_created(result: int, id: int) -> void:
	if result != LOBBY_CREATED_OK or id == 0:
		lobby_ready.emit(0)
		return
	lobby_id = id
	steam.call("setLobbyJoinable", id, true)
	steam.call("setLobbyData", id, "game", "knightday")
	# Friends see "Join game" on this player in their friends list.
	steam.call("setRichPresence", "connect", "+connect_lobby %d" % id)
	lobby_ready.emit(id)


## Steam's invite dialog for the lobby (in the overlay: it may not show when run from the editor).
static func invite() -> void:
	if _on and lobby_id != 0:
		steam.call("activateGameOverlayInviteDialog", lobby_id)


## The game is full or over: no more friends through Steam.
static func set_joinable(joinable: bool) -> void:
	if _on and lobby_id != 0:
		steam.call("setLobbyJoinable", lobby_id, joinable)


# --- Friend --------------------------------------------------------------------------------

const FRIEND_FLAG_IMMEDIATE := 4      # Steam.FRIEND_FLAG_IMMEDIATE: real friends

## Friends in a KnightDay lobby right now (a game to join): [{"name", "lobby"}].
static func friend_games() -> Array:
	var out: Array = []
	if not _on:
		return out
	for i in int(steam.call("getFriendCount", FRIEND_FLAG_IMMEDIATE)):
		var f := int(steam.call("getFriendByIndex", i, FRIEND_FLAG_IMMEDIATE))
		var g: Dictionary = steam.call("getFriendGamePlayed", f)
		if int(g.get("id", 0)) == APP_ID and int(g.get("lobby", 0)) != 0:
			out.append({"name": str(steam.call("getFriendPersonaName", f)), "lobby": int(g["lobby"])})
	return out


func join_lobby(id: int) -> void:
	leave()
	steam.call("joinLobby", id)


func _on_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != ENTER_SUCCESS:
		lobby_failed.emit()
		return
	lobby_id = id
	var owner := int(steam.call("getLobbyOwner", id))
	if owner == steam_id():
		return   # our own lobby (the host enters it when making it)
	lobby_entered.emit(owner)


func _on_join_requested(id: int, _friend: int) -> void:
	join_asked.emit(id)


## Out of the lobby (back to the title, or before making / joining another).
static func leave() -> void:
	if not _on:
		return
	if lobby_id != 0:
		steam.call("leaveLobby", lobby_id)
		lobby_id = 0
	steam.call("setRichPresence", "connect", "")


## A SteamMultiplayerPeer, or null without Steam.
static func new_peer() -> MultiplayerPeer:
	if not _on or not ClassDB.class_exists("SteamMultiplayerPeer"):
		return null
	return ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer

extends RefCounted
## This computer's player: who they are (how a host recognises a friend coming back to a saved
## game) and the last name used. Kept in user://profilo.cfg.
##
## The id is a random code made on this computer; with Steam it is "steam:<account id>|<code>":
## the Steam account first (the same on any computer), the code after it so that games saved
## before Steam still know the player (WorldSim.same_owner matches either part).

const SteamLink = preload("res://scripts/steam_link.gd")
const PATH := "user://profilo.cfg"


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(PATH)
	return c


## The player's id (see above).
static func id() -> String:
	# KNIGHT_PROFILE: a different player on the same computer (for trying two clients).
	var forced := OS.get_environment("KNIGHT_PROFILE")
	if not forced.is_empty():
		return forced
	if SteamLink.on():
		return "steam:%d|%s" % [SteamLink.steam_id(), local_id()]
	return local_id()


## The code made on this computer the first time it is asked for.
static func local_id() -> String:
	var c := _cfg()
	var v := str(c.get_value("player", "id", ""))
	if v.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		v = "%08x%08x" % [rng.randi(), rng.randi()]
		c.set_value("player", "id", v)
		c.save(PATH)
	return v


## The last name used; the first time, the Steam name (if it fits in 16 letters).
static func player_name() -> String:
	var n := str(_cfg().get_value("player", "name", ""))
	if n.is_empty() and SteamLink.on():
		n = SteamLink.persona_name().strip_edges().left(16)
	return n


static func set_player_name(n: String) -> void:
	var c := _cfg()
	c.set_value("player", "name", n)
	c.save(PATH)

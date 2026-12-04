extends RefCounted
const ResFile = preload("res://scripts/res_file.gd")
## The interface's few sounds (ElevenLabs, tools/suoni_elevenlabs.py): assets/audio/ui/<name>.ogg.
## zaino (the backpack opens), pozione (a potion drunk), conferma (bought, a room taken, sold, put on),
## errore (the merchant or the backpack says no). Heard by this screen only, on the effects bus.
## Also menu_muovi / menu_scegli (menus.gd), prendi / posa / scrigno / pagina / indossa (the backpack and
## the loot). A full res:// path plays that file instead (a merchant's greeting, the shop door).
##   UiSound.play(any_node_in_the_tree, "conferma")

const DIR := "res://assets/audio/ui/"
const DB := -6.0
static var _streams: Dictionary = {}


## Returns the player (null when nothing plays), so a voice can be stopped when the shop closes.
static func play(from: Node, name: String, db := DB) -> AudioStreamPlayer:
	if name.is_empty() or from == null or not from.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	if not _streams.has(name):
		var path := name if name.begins_with("res://") else DIR + name + ".ogg"
		_streams[name] = ResFile.ogg(path) if ResFile.exists(path) else null
	if _streams[name] == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = _streams[name]
	p.volume_db = db
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	from.get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p

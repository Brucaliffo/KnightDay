extends RefCounted
## Saved games on the host: one file per game in user://partite/<id>.save, written as Godot
## text (var_to_str) through a temporary file, so a crash while saving never spoils it.
## A file: {"meta": {id, mode, names, seals, finished, saved_at}, "world": WorldSim.save_data()}.

const DIR := "user://partite/"


static func new_id() -> String:
	return Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_") \
		+ "_%04d" % (randi() % 10000)


static func write(id: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var tmp := DIR + id + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(data))
	f.close()
	return DirAccess.rename_absolute(tmp, DIR + id + ".save") == OK


static func read(id: String) -> Dictionary:
	var path := DIR + id + ".save"
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = str_to_var(FileAccess.get_file_as_string(path))
	return v if v is Dictionary and (v as Dictionary).has("world") else {}


static func remove(id: String) -> void:
	DirAccess.remove_absolute(DIR + id + ".save")


## Every saved game's meta, the most recent first.
static func list() -> Array:
	var out: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f: String in d.get_files():
		if not f.ends_with(".save"):
			continue
		var data := read(f.get_basename())
		if not data.is_empty():
			out.append(data["meta"])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["saved_at"]) > float(b["saved_at"]))
	return out


## The most recent game not finished yet ("" when there is none).
static func latest() -> String:
	for m: Dictionary in list():
		if not bool(m.get("finished", false)):
			return str(m["id"])
	return ""

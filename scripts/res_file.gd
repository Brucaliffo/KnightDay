extends RefCounted
## Art and sound files read by path (PNG/JPG pictures, OGG sounds, folders of frames), from the
## editor AND from an exported game.
##
## In the project folder the files are there as they are: they are read directly (so a picture
## dropped in while the editor was closed works at once). An export does not carry those files:
## only Godot's imported copy of each (the .import remap), so there they are loaded as resources.
## Always go through here instead of Image.load_from_file / FileAccess.file_exists /
## AudioStreamOggVorbis.load_from_file / DirAccess.get_files_at on res:// art, or the exported game
## silently loses its pictures and sounds.


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or ResourceLoader.exists(path)


## A font file (TTF/OTF) by path: its bytes in the project and in an export (*.ttf is in the export
## filters), Godot's imported copy otherwise. null if missing.
static func font(path: String) -> Font:
	if FileAccess.file_exists(path):
		var f := FontFile.new()
		f.data = FileAccess.get_file_as_bytes(path)
		return f
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Font
	return null


static func image(path: String) -> Image:
	if FileAccess.file_exists(path):
		return _decode(path)
	if ResourceLoader.exists(path):
		var t := ResourceLoader.load(path) as Texture2D
		if t != null:
			return t.get_image()
	push_error("ResFile: no picture at %s" % path)
	return null


## The picture decoded from the file's bytes: the same as Image.load_from_file, without Godot's
## "will not work on export" warning for every frame (here the export carries the files as they are).
static func _decode(path: String) -> Image:
	var img := Image.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	var err := ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"png": err = img.load_png_from_buffer(bytes)
		"jpg", "jpeg": err = img.load_jpg_from_buffer(bytes)
		"webp": err = img.load_webp_from_buffer(bytes)
	if err != OK:
		push_error("ResFile: cannot read the picture %s" % path)
		return null
	return img


static func ogg(path: String) -> AudioStreamOggVorbis:
	if FileAccess.file_exists(path):
		return AudioStreamOggVorbis.load_from_file(path)
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path) as AudioStreamOggVorbis
	return null


## The files of a folder by their own names (in an export the folder lists "x.png.import" and
## "x.gd.remap": those count as "x.png" and "x.gd"), sorted.
static func list(dir_path: String) -> PackedStringArray:
	var seen := {}
	if not DirAccess.dir_exists_absolute(dir_path):   # a place without that folder (the alley): nothing, no error
		return PackedStringArray()
	for f: String in DirAccess.get_files_at(dir_path):
		if f.ends_with(".import"):
			f = f.trim_suffix(".import")
		elif f.ends_with(".remap"):
			f = f.trim_suffix(".remap")
		seen[f] = true
	var out := PackedStringArray(seen.keys())
	out.sort()
	return out

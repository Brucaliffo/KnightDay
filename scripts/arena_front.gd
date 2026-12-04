extends Node2D
## Blurred things right in front of the camera, over the fighters: a branch hanging from above, tall
## grass, a fern or a rock along the bottom edge (assets/backgrounds/<place>/primo_piano/).
##   alto_*.png    hang from the top edge, in a top corner
##   basso_*.png   stand on the bottom edge, in the bottom corners
## They are drawn soft (the picture shrunk and shown large) and darker, and slide faster than the floor
## as the camera drifts (they are nearer). When a fighter goes behind one, it nearly fades out: they
## must never hide a blow. Which pieces and where is picked from the place's name, so a fight in the
## same painting always looks the same.

const SCROLL := 1.35           # as fast as the camera, plus a third: nearer than the floor
const SOFT := 5.0              # shown this many times larger than the shrunk picture: the blur
const SHADE := Color(0.7, 0.64, 0.6)   # in the shade, nearer than the light falls
const SEEN := 0.22             # its opacity while a fighter is behind it
const FIGHTER := Vector2(150, 300)       # the box of a fighter above its feet (field pixels)

var knights: Node2D = null     # game.gd: the fighters, to see who is behind a piece
var _pieces: Array[Sprite2D] = []


## Builds the pieces for a place ("foresta/2" uses foresta's). Returns how many there are.
func setup(location: String) -> int:
	var dir := "res://assets/backgrounds/%s/primo_piano/" % location.get_slice("/", 0)
	var top: Array[String] = []
	var bottom: Array[String] = []
	for f: String in _files(dir):
		if f.begins_with("alto_"):
			top.append(dir + f)
		elif f.begins_with("basso_"):
			bottom.append(dir + f)
	if top.is_empty() and bottom.is_empty():
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(location)
	var par := Parallax2D.new()
	par.scroll_scale = Vector2(SCROLL, 1.0)
	add_child(par)
	var side := 1.0 if rng.randf() < 0.5 else -1.0   # the branch's corner
	if not top.is_empty():
		var path: String = top[rng.randi() % top.size()]
		_add(par, path, Vector2(640.0 + side * rng.randf_range(470.0, 560.0), -30.0), rng.randf_range(300.0, 360.0), false, side > 0.0)   # its broken end toward the edge
	# Along the bottom: one in each corner, the bigger on the side away from the branch.
	if not bottom.is_empty():
		var picks := bottom.duplicate()
		for i in range(picks.size() - 1, 0, -1):   # shuffled by the place's own seed, not by chance
			var j := rng.randi_range(0, i)
			var tmp: String = picks[i]
			picks[i] = picks[j]
			picks[j] = tmp
		for i in mini(2, maxi(1, picks.size())):
			var s := -side if i == 0 else side
			var path: String = picks[i % picks.size()]
			var h := rng.randf_range(240.0, 290.0) if i == 0 else rng.randf_range(160.0, 200.0)
			_add(par, path, Vector2(640.0 + s * rng.randf_range(540.0, 610.0), 720.0 + h * 0.12), h, true, s > 0.0)
	return _pieces.size()


## A soft piece `height` px tall, its top (or, `on_ground`, its bottom) centre at `at`.
func _add(par: Node2D, path: String, at: Vector2, height: float, on_ground: bool, flip: bool) -> void:
	var img := ResFile.image(path)
	if img == null:
		return
	img.fix_alpha_edges()   # see-through pixels take the edge's colour: no pale rim once shrunk
	var k := height / img.get_height()
	var small := maxf(1.0, k * img.get_height() / SOFT)
	img.resize(maxi(2, int(img.get_width() * small / img.get_height())), maxi(2, int(small)), Image.INTERPOLATE_LANCZOS)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sc := height / img.get_height()
	s.scale = Vector2(sc * (-1.0 if flip else 1.0), sc)
	s.position = at + Vector2(0, -height * 0.5 if on_ground else height * 0.5)
	s.modulate = SHADE
	par.add_child(s)
	_pieces.append(s)


func _process(delta: float) -> void:
	if _pieces.is_empty():
		return
	var boxes: Array[Rect2] = []
	if knights != null:
		for v: Node in knights.get_children():
			if v is Node2D and (v as Node2D).visible and not v.is_in_group("arena_erba"):   # not the grass
				var t := (v as Node2D).get_global_transform_with_canvas()
				var size := FIGHTER * t.get_scale().abs()
				boxes.append(Rect2(t.origin - Vector2(size.x * 0.5, size.y), size))
	for s: Sprite2D in _pieces:
		var t := s.get_global_transform_with_canvas()
		var size := s.texture.get_size() * t.get_scale().abs()
		var box := Rect2(t.origin - size * 0.35, size * 0.7)   # its soft edge does not count
		var behind := boxes.any(func(b: Rect2) -> bool: return b.intersects(box))
		var want := SEEN if behind else 1.0
		s.modulate.a = move_toward(s.modulate.a, want, delta * 3.0)


static func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for n: String in ResFile.list(dir):   # not DirAccess: an export lists only Godot's copies
		if n.ends_with(".png"):
			out.append(n)
	return out


const ResFile = preload("res://scripts/res_file.gd")

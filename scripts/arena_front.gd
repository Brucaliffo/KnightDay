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
var _hanging: Array = []       # [Sprite2D, phase, how much, how fast]: what hangs from above sways a little
var _t := 0.0
var _drips: Array = []        # [drop Sprite2D, tip position, seconds until it next forms, age, falling speed]
const DRIP_FORM := 0.9         # seconds a drop swells at the tip before it lets go
const DRIP_FALL := 1500.0      # px/s² as it falls
const SWAY := 0.022            # radians: how far a hanging piece swings (a cobweb more)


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
	if not on_ground:   # hung by its top: it swings from there
		s.offset = Vector2(0.0, img.get_height() * 0.5)
		s.position = at
		if path.contains("stalattite") or path.contains("ghiaccio"):
			# stone and ice stay still: they drip instead, from their lowest tips
			_add_drips(par, img, at, sc * (-1.0 if flip else 1.0))
		else:
			# how much it swings, how fast: a cobweb more, a chain like a heavy pendulum (wide and slow)
			var how := 1.8 if path.contains("ragnatela") else (3.6 if path.contains("catena") else 1.0)
			_hanging.append([s, randf() * TAU, how, 0.55 if path.contains("catena") else 1.0])
	s.modulate = SHADE
	par.add_child(s)
	_pieces.append(s)


## Drops of water gathering at the lowest tips of an icicle or a stalactite and falling past the camera.
## `img` is the shrunk picture, hung by its top centre at `at`, shown `scale_x` (negative: flipped) wide.
func _add_drips(par: Node2D, img: Image, at: Vector2, scale_x: float) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var low: Array[int] = []   # for each column, the lowest pixel that is solid
	for x in w:
		var y := h - 1
		while y >= 0 and img.get_pixel(x, y).a < 0.5:
			y -= 1
		low.append(y)
	var tips: Array[int] = []
	var order := range(w)
	order.sort_custom(func(a: int, b: int) -> bool: return low[a] > low[b])
	for x: int in order:   # the deepest first, a fair way apart from one another
		if low[x] < h * 0.35 or tips.size() >= 3:
			break
		if tips.all(func(t: int) -> bool: return absi(t - x) > w / 6):
			tips.append(x)
	var sc := absf(scale_x)
	var drop := _drop_texture()
	for x: int in tips:
		var d := Sprite2D.new()
		d.texture = drop
		d.centered = true
		d.offset = Vector2(0.0, -drop.get_height() * 0.5)   # held by its top until it lets go
		d.modulate = Color(0.85, 0.93, 1.0, 0.0)
		par.add_child(d)
		var tip := at + Vector2((float(x) + 0.5 - w * 0.5) * scale_x, float(low[x]) * sc - 4.0)
		_drips.append([d, tip, randf_range(0.3, 3.0), -1.0, 0.0])


static func _drop_texture() -> ImageTexture:
	var img := Image.create(9, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 9:
			# a tear: narrow at the top, round at the bottom
			var r := 4.2 * sqrt(clampf(float(y) / 11.0, 0.0, 1.0)) if y < 12 else sqrt(maxf(0.0, 16.0 - pow(float(y) - 11.5, 2.0) * 3.5))
			var dx := absf(float(x) - 4.0)
			var a := clampf(r - dx, 0.0, 1.0)
			var lit := 1.0 if (x == 3 and y > 6 and y < 13) else 0.75
			img.set_pixel(x, y, Color(lit, lit, lit, a * 0.9))
	return ImageTexture.create_from_image(img)


func _step_drips(delta: float) -> void:
	for dr: Array in _drips:
		var d: Sprite2D = dr[0]
		if float(dr[3]) < 0.0:   # waiting for the next to gather
			dr[2] = float(dr[2]) - delta
			if float(dr[2]) <= 0.0:
				dr[3] = 0.0
				dr[4] = 0.0
				d.position = dr[1]
			continue
		dr[3] = float(dr[3]) + delta
		var age := float(dr[3])
		if age < DRIP_FORM:   # swelling at the tip
			var k := age / DRIP_FORM
			d.scale = Vector2(0.55 + 0.45 * k, 0.35 + 0.75 * k * k)
			d.modulate.a = 0.85 * minf(1.0, k * 2.0)
		else:   # falling, stretched a little by the speed
			dr[4] = float(dr[4]) + DRIP_FALL * delta
			d.position.y += float(dr[4]) * delta
			d.scale = Vector2(0.9, 1.1 + minf(0.9, float(dr[4]) / 900.0))
			if d.position.y > 800.0:
				d.modulate.a = 0.0
				dr[3] = -1.0
				dr[2] = randf_range(1.2, 4.0)


func _process(delta: float) -> void:
	if _pieces.is_empty():
		return
	_t += delta
	_step_drips(delta)
	for h: Array in _hanging:
		var ph := float(h[1])
		var t := _t * float(h[3])
		(h[0] as Sprite2D).rotation = (sin(t * 0.7 + ph) + 0.35 * sin(t * 1.9 + ph * 2.0)) * SWAY * float(h[2])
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
		var mid := t.origin + Vector2(0.0, size.y * 0.5 if s.offset.y > 0.0 else 0.0)   # a hanging one is held by its top
		var box := Rect2(mid - size * 0.35, size * 0.7)   # its soft edge does not count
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

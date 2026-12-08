extends Node2D
## Life on the walkable floor: painted tufts of grass, ferns, reeds or mushrooms
## (assets/backgrounds/<zone>/erba/, the lairs share _tane/erba/) that sway in the wind and bend
## away when a fighter's feet come through them, then wobble back; and now and then a dry leaf
## (foglia_*.png) tumbling across the floor.
##   ciuffo_*.png   a tuft that sways
##   fungo_*.png    stiff: it only trembles
##   foglia_*.png   a leaf blown across
## The tufts are children of the fighters' node (game.gd "Knights", sorted by y), so a fighter
## further back walks behind them and one further front over them. They are tinted to the
## painted floor under them. Where and which is picked from the place's name: the same painting
## always grows the same grass.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const ResFile = preload("res://scripts/res_file.gd")
const GROUP := "arena_erba"            # what is not a fighter among the fighters
const COUNT := Vector2i(16, 24)        # tufts per arena
const HEIGHT := Vector2(30.0, 62.0)    # px tall, at the back of the floor
const NEAR := Vector2(40.0, 9.0)       # how near (x, y) a foot bends a tuft: about the same depth
const TROD := 16.0                     # a foot this near (x) stands on it: pressed flat
const SOFT := 0.5                      # drawn from a picture this share of its size: soft like the floor
const SINK := 0.14                     # share of its height below the ground line, its foot fading in
const SHADOW := 0.32                   # how dark the soft shadow at its root
const BEND := 0.6                      # skew of a tuft pushed flat
const SPRING := 70.0                   # how hard it springs back
const DAMP := 7.0                      # how fast its wobble dies
const LEAF_EVERY := Vector2(3.0, 9.0)  # seconds between two leaves
const LEAVES_MOST := 3

var _tufts: Array[Dictionary] = []     # {s: Sprite2D, phase, stiff, bend, vel, sy}
var _leaves: Array[Dictionary] = []    # {s: Sprite2D, vel, spin, hop, base_y}
var _leaf_tex: Array[Texture2D] = []
var _knights: Node2D = null
var _floor: Node2D = null
var _rng := RandomNumberGenerator.new()
var _shadows: Node2D = null            # under the fighters: a soft dark patch at each tuft's root
var _spots: Array[Vector3] = []        # x, y, width of each patch
var _t := 0.0
var _next_leaf := 2.0
var _wind := 1.0                       # which way the wind blows (+1 to the right)


## Grows the grass of a place on the floor. `knights` is the y-sorted node of the fighters,
## `floor_node` the one under them (for the leaves), `paint(x, y)` the painted floor's colour there.
## Returns how many tufts grew.
func setup(location: String, knights: Node2D, floor_node: Node2D, paint: Callable) -> int:
	_knights = knights
	_floor = floor_node
	var base := location.get_slice("/", 0)
	var dir := "res://assets/backgrounds/%s/erba/" % ("_tane" if base.begins_with("tana_") else base)
	var tufts: Array[String] = []
	for n: String in ResFile.list(dir):
		if not n.ends_with(".png"):
			continue
		if n.begins_with("foglia_"):
			var lt := _texture(dir + n, 22.0)
			if lt != null:
				_leaf_tex.append(lt)
		else:
			tufts.append(n)
	if tufts.is_empty():
		return 0
	tufts.sort()
	_rng.seed = hash(location) + 17
	_wind = 1.0 if _rng.randf() < 0.5 else -1.0
	# Where each one grows: from the painting's own list (erba.json beside its full.png, placed by
	# hand in its cracks, along its walls, in its corners), else scattered by the place's seed.
	var plan := _planned(location)
	if plan.is_empty():
		for i in _rng.randi_range(COUNT.x, COUNT.y):
			var near := pow(_rng.randf(), 0.8)   # 0 back of the floor .. 1 front edge, a bit more at the front
			plan.append({"pezzo": tufts[_rng.randi() % tufts.size()],
				"x": _rng.randf_range(20.0, 1260.0), "y": lerpf(ArenaSim.FLOOR_TOP_Y - 6.0, ArenaSim.FLOOR_BOTTOM_Y + 50.0, near),
				"h": _rng.randf_range(HEIGHT.x, HEIGHT.y) * lerpf(0.8, 1.2, near), "flip": _rng.randf() < 0.5})
	elif not bool(_plan_opts.get("foglie", true)):
		_leaf_tex.clear()
	for p: Dictionary in plan:
		var name := str(p.get("pezzo", "")) + ".png"
		if not tufts.has(name):
			push_warning("erba: no %s in %s" % [name, dir])
			continue
		var at := Vector2(float(p.get("x", 640.0)), float(p.get("y", 560.0)))
		var h := float(p.get("h", 40.0))
		var tex := _texture(dir + name, h)
		if tex == null:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.centered = true
		s.offset = Vector2(0.0, -tex.get_height() * (0.5 - SINK))   # its root in the floor: it bends from there
		var k := h / tex.get_height()
		s.scale = Vector2(k * (-1.0 if bool(p.get("flip", false)) else 1.0), k)
		s.position = at
		s.modulate = _tint(paint, at, tex)
		s.add_to_group(GROUP)
		knights.add_child(s)
		_spots.append(Vector3(at.x, at.y, tex.get_width() * k * 0.75))
		_tufts.append({"s": s, "phase": _rng.randf() * TAU, "stiff": name.begins_with("fungo_"),
			"bend": 0.0, "vel": 0.0, "sy": k})
	_next_leaf = _rng.randf_range(1.0, LEAF_EVERY.y)
	_shadows = Node2D.new()
	_shadows.name = "GrassShadows"
	floor_node.add_child(_shadows)
	_shadows.draw.connect(_draw_shadows)
	_shadows.queue_redraw()
	return _tufts.size()


func _draw_shadows() -> void:
	for p: Vector3 in _spots:
		for i in 3:   # three soft rings: a blurred patch
			var w := p.z * (1.0 - i * 0.22)
			_shadows.draw_set_transform(Vector2(p.x, p.y), 0.0, Vector2(1.0, 0.28))
			_shadows.draw_circle(Vector2.ZERO, w * 0.5, Color(0.05, 0.04, 0.03, SHADOW / 3.0 * (1.0 + float(_plan_opts.get("fondi", 0.0)))))
	_shadows.draw_set_transform(Vector2.ZERO)


func _process(delta: float) -> void:
	_t += delta
	var feet: Array[Vector2] = []
	if _knights != null:
		for v: Node in _knights.get_children():
			if v is Node2D and (v as Node2D).visible and not v.is_in_group(GROUP):
				feet.append((v as Node2D).position)
	for t: Dictionary in _tufts:
		var s: Sprite2D = t["s"]
		if not is_instance_valid(s):
			continue
		var stiff: bool = t["stiff"]
		var push := 0.0
		var trod := 0.0
		for f: Vector2 in feet:
			var d := s.position - f
			if absf(d.y) < NEAR.y and absf(d.x) < NEAR.x:
				var depth := 1.0 - absf(d.y) / NEAR.y
				var p := signf(d.x if d.x != 0.0 else 1.0) * (1.0 - absf(d.x) / NEAR.x) * depth
				push = p if absf(p) > absf(push) else push
				if absf(d.x) < TROD:
					trod = maxf(trod, depth * (1.0 - absf(d.x) / TROD))
		var target := push * BEND * (0.25 if stiff else 1.0)
		var vel: float = t["vel"]
		var bend: float = t["bend"]
		vel += ((target - bend) * SPRING - vel * DAMP) * delta
		bend += vel * delta
		t["vel"] = vel
		t["bend"] = bend
		var flat: float = move_toward(float(t.get("flat", 0.0)), trod, delta * (6.0 if trod > float(t.get("flat", 0.0)) else 1.5))
		t["flat"] = flat   # under a boot it lies down, and slowly gets up again
		# The wind: a slow sway that travels across the floor, and a quicker flutter on top.
		var ph: float = t["phase"]
		var wind := sin(_t * 1.4 - s.position.x * 0.006 * _wind + ph * 0.3) * 0.07 + sin(_t * 3.1 + ph) * 0.025
		wind *= 0.15 if stiff else 1.0
		s.skew = (wind + 0.03 * _wind) + bend
		s.scale.y = float(t["sy"]) * (1.0 - absf(bend) * 0.25) * (1.0 - flat * (0.2 if stiff else 0.6))   # pressed down
	_step_leaves(delta)


## A dry leaf now and then, blown across the floor: it skips, turns over, rests a moment.
func _step_leaves(delta: float) -> void:
	if _leaf_tex.is_empty() or _floor == null:
		return
	_next_leaf -= delta
	if _next_leaf <= 0.0 and _leaves.size() < LEAVES_MOST:
		_next_leaf = _rng.randf_range(LEAF_EVERY.x, LEAF_EVERY.y)
		var s := Sprite2D.new()
		s.texture = _leaf_tex[_rng.randi() % _leaf_tex.size()]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var k := _rng.randf_range(18.0, 26.0) / s.texture.get_height()
		s.scale = Vector2(k, k)
		var y := _rng.randf_range(ArenaSim.FLOOR_TOP_Y, ArenaSim.FLOOR_BOTTOM_Y + 30.0)
		s.position = Vector2(-30.0 if _wind > 0.0 else 1310.0, y)
		s.modulate = Color(0.85, 0.8, 0.75)
		_floor.add_child(s)
		_leaves.append({"s": s, "vel": _rng.randf_range(70.0, 140.0) * _wind, "spin": _rng.randf_range(2.0, 6.0) * _wind,
			"hop": _rng.randf() * TAU, "base_y": y, "rest": 0.0})
	for i in range(_leaves.size() - 1, -1, -1):
		var l: Dictionary = _leaves[i]
		var s: Sprite2D = l["s"]
		if not is_instance_valid(s):
			_leaves.remove_at(i)
			continue
		var rest: float = l["rest"]
		if rest > 0.0:   # lying still until the next gust
			l["rest"] = rest - delta
			continue
		if _rng.randf() < delta * 0.25:
			l["rest"] = _rng.randf_range(0.4, 1.5)
		l["hop"] = float(l["hop"]) + delta * 7.0
		s.position.x += float(l["vel"]) * delta
		s.position.y = float(l["base_y"]) - absf(sin(float(l["hop"]))) * 9.0
		s.rotation += float(l["spin"]) * delta
		if s.position.x < -60.0 or s.position.x > 1340.0:
			s.queue_free()
			_leaves.remove_at(i)


var _plan_opts := {}   # the painting's erba.json, without its list


## The tufts placed by hand for this painting (assets/backgrounds/<place>/erba.json):
##   {"foglie": false, "ciuffi": [{"pezzo": "fungo_bianchi", "x": 290, "y": 468, "h": 26, "flip": true}, ...]}
## x, y: its root, in screen pixels with the camera in the middle (the painted floor runs from
## y 480, the back of where the fighters walk, to the bottom edge); h: its height in px.
func _planned(location: String) -> Array:
	var path := "res://assets/backgrounds/%s/erba.json" % location
	if not ResFile.exists(path):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary) or not ((data as Dictionary).get("ciuffi") is Array):
		push_warning("erba: %s is not {\"ciuffi\": [...]}" % path)
		return []
	_plan_opts = data
	return (data as Dictionary)["ciuffi"]


var _cache := {}   # path:height bucket -> texture


## A tuft's picture shrunk near the size it is drawn (a little smaller: soft like the painting).
func _texture(path: String, height: float) -> Texture2D:
	var key := "%s:%d" % [path, int(height / 8.0)]
	if _cache.has(key):
		return _cache[key]
	var img := ResFile.image(path)
	if img == null:
		return null
	img.fix_alpha_edges()   # no pale rim once shrunk
	var h := maxi(8, int(height * SOFT))
	img.resize(maxi(4, int(img.get_width() * float(h) / img.get_height())), h, Image.INTERPOLATE_LANCZOS)
	# Its foot fades into the floor and goes dark there (the grass shades its own root); the whole
	# a little greyer and flatter, like the painted floor's brushwork.
	var fade := maxi(2, int(h * (SINK + 0.16)))
	for y in h:
		var u := clampf(float(h - 1 - y) / fade, 0.0, 1.0)   # 0 at the very bottom .. 1 above the fade
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var grey := c.get_luminance()
			var col := Color(grey, grey, grey).lerp(c, 0.75)
			col = col.lerp(Color(0.5, 0.5, 0.5), 0.12) * lerpf(0.45, 1.0, u)
			col.a = c.a * smoothstep(0.0, 0.6, u)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## The tuft's colour under the painting's light: as bright as the floor around its root, and a
## little of its hue.
func _tint(paint: Callable, at: Vector2, tex: Texture2D) -> Color:
	if not paint.is_valid():
		return Color(0.85, 0.85, 0.85)
	var g := Color(0, 0, 0)
	for dx: float in [-24.0, 0.0, 24.0]:
		var c: Color = paint.call(at.x + dx, at.y - 4.0)
		g += Color(c.r, c.g, c.b)
	g = Color(g.r / 3.0, g.g / 3.0, g.b / 3.0)
	var own := _mean(tex)
	var ratio := clampf(g.get_luminance() * 1.35 / maxf(own, 0.05), 0.3, 1.1)
	var lum := maxf(g.get_luminance(), 0.04)
	var hue := Color(minf(g.r / lum, 1.6), minf(g.g / lum, 1.6), minf(g.b / lum, 1.6))
	# erba.json "fondi" (0..1): one with the floor, not laid on it: more of the floor's hue, a little
	# darker, and further back a little see-through, so its own haze shows through as on the floor.
	var f := float(_plan_opts.get("fondi", 0.0))
	var m := Color(1, 1, 1).lerp(hue, 0.3 + 0.45 * f) * ratio * (1.0 - 0.12 * f)
	var back := clampf((ArenaSim.FLOOR_BOTTOM_Y - at.y) / (ArenaSim.FLOOR_BOTTOM_Y - ArenaSim.FLOOR_TOP_Y), 0.0, 1.0)
	m.a = 1.0 - 0.35 * f * back
	return m


var _means := {}


func _mean(tex: Texture2D) -> float:
	if _means.has(tex):
		return _means[tex]
	var img := tex.get_image()
	var sum := 0.0
	var n := 0.0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				sum += c.get_luminance()
				n += 1.0
	var m := sum / maxf(n, 1.0)
	_means[tex] = m
	return m

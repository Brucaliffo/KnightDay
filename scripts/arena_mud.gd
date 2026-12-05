extends Node2D
## The slime's clod (FighterSim "zolla"), drawn from the arena's events (game.gd hands each one to
## on_event): where it will land, shown on the ground while it is drawn back and in the air
## ("mud_aim"); the clod flying there in an arc ("mud_throw"); the puddle it leaves, MUD_LIFE seconds
## ("mud_land"), as big as where it lands and where a knight slips (ArenaSim.in_splash). This node
## draws on the floor, under the knights; the clod in the air is drawn by its child, over them.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const ResFile = preload("res://scripts/res_file.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")

const DARK := Color("26140d")
const MUD := Color("4e2c20")
const LIGHT := Color("6e4231")
const WET := Color("c9b08a")
const THROW_UP := 120.0   # the clod leaves its hand this high above the floor (screen px, at the front)
const ARC := 150.0        # ...and rises this much more at the top of its flight
const GOBS := 18          # lumps in one throw
const LUMP_TINT := Color(0.72, 0.6, 0.55)   # its lumps darker than its lit body: wet mud in the shade
const LUMPS := "res://assets/characters/monsters/melmoide/grumi/%d.png"   # tools/melmoide_grumi.py
const POOLS := "res://assets/characters/monsters/melmoide/chiazze/%d.png"   # tools/art_manifest.json "chiazze_melma"
const POOL_TINT := Color(0.66, 0.6, 0.64)   # with no painted floor to read: as in the swamp
const POOL_DARK := 0.8       # wet mud: this much darker than the floor it lies on
const POOL_HUE := 0.5        # ...and taking this much of the floor's colour (the rest, the mud's own)
const POOL_LIGHT := Vector2(0.25, 1.2)   # how far the floor's light can darken or brighten the picture
const POOL_GRID := Vector2i(6, 3)        # the picture drawn in this many pieces, each corner lit by the floor under it
const POOL_MID := 0.6     # the mud's middle is this far down its picture (bones and helmets stick up above it)
const SPLASH := 0.18      # the puddle spreads out this long when it lands
const DRY := 2.5          # ...and fades this long before it is gone
const SINK_SPREAD := 0.8  # the puddle the slime leaves as it melts down spreads out this slowly
const DRAIN := 0.35       # the puddle it rises from is gone this fast (it takes its mud back)

var _time := 0.0
var _aims: Array = []      # {x, z, t, life}
var _clods: Array = []     # {x0, z0, x, z, t, flight, spin}
var _puddles: Array = []   # {x, z, t, life, seed}
var _drops: Array = []     # flying spatter: {p, v, t, life, r}
var _boils: Array = []     # the puddle the slime will rise from, bubbling ("pool_warn"): {x, z, t, life}
var _air: Node2D
var _lumps: Array[Texture2D] = []
var _pools: Array[Texture2D] = []   # painted puddles, with what is left of its past victims sunk in them
var _ground: Callable           # (x, y) -> the painted floor's colour there (ArenaView.ground_paint)
var _mud_mean := Color(0.4, 0.27, 0.22)   # the pictures' mean colour, where they are not clear


func _ready() -> void:
	for i in 16:   # read as files, as every sprite (scripts/res_file.gd)
		if not ResFile.exists(LUMPS % i):
			break
		var img := ResFile.image(LUMPS % i)
		if img != null:
			_lumps.append(ImageTexture.create_from_image(img))
	for i in 8:
		if not ResFile.exists(POOLS % i):
			break
		var img := ResFile.image(POOLS % i)
		if img != null:
			_pools.append(ImageTexture.create_from_image(img))
	if not _pools.is_empty():
		_mud_mean = _mean_colour(ResFile.image(POOLS % 0))
	_air = Node2D.new()
	_air.name = "MudAir"
	_air.z_index = 30
	add_child(_air)
	_air.draw.connect(_draw_air)


## The arena's painting, so the puddles take the light that falls on the floor where they lie: brighter
## in a lit patch or by a painted fire, darker in the shadows, coloured like the light there.
func set_light(ground: Callable, _light: Dictionary) -> void:
	_ground = ground


## What the puddle's picture is multiplied by at p, so its mud comes out a little darker than the
## painted floor there and of its colour: lit where the floor is lit, in shadow where it is dark.
func _light_at(p: Vector2) -> Color:
	if not _ground.is_valid():
		return POOL_TINT
	var sum := Color(0, 0, 0)
	for o: Vector2 in [Vector2.ZERO, Vector2(-12, 0), Vector2(12, 0), Vector2(0, -6), Vector2(0, 6)]:
		sum += _ground.call(p.x + o.x, p.y + o.y)
	var k := Color(sum.r / 5.0 / _mud_mean.r, sum.g / 5.0 / _mud_mean.g, sum.b / 5.0 / _mud_mean.b) * POOL_DARK
	var l := (sum.r + sum.g + sum.b) / ((_mud_mean.r + _mud_mean.g + _mud_mean.b) * 5.0) * POOL_DARK
	k = Color(l, l, l).lerp(k, POOL_HUE)
	return Color(clampf(k.r, POOL_LIGHT.x, POOL_LIGHT.y), clampf(k.g, POOL_LIGHT.x, POOL_LIGHT.y), clampf(k.b, POOL_LIGHT.x, POOL_LIGHT.y))


func on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"mud_aim":
			_aims.append({"x": float(e["x"]), "z": float(e["z"]), "t": 0.0, "life": float(e.get("flight", 1.0))})
		"mud_throw":
			_clods.append({"x0": float(e["x"]), "z0": float(e["z"]), "x": float(e["to_x"]), "z": float(e["to_z"]),
				"t": 0.0, "flight": float(e.get("flight", FighterSim.MUD_FLIGHT)), "gobs": _spray()})
		"mud_land":
			var x := float(e["x"])
			var z := float(e["z"])
			var sink := bool(e.get("sink", false))   # the slime melting down where it stands: no splash
			_puddles.append({"x": x, "z": z, "t": 0.0, "life": float(e.get("life", FighterSim.MUD_LIFE)), "seed": randi(),
				"spread": SINK_SPREAD if sink else SPLASH})
			_aims = _aims.filter(func(a: Dictionary) -> bool: return Vector2(a["x"], a["z"]).distance_to(Vector2(x, z)) > 4.0)
			if not sink:
				_splatter(Vector2(x, ArenaSim.floor_y(z)), 22, 1.0)
		"pool_warn":
			_boils.append({"x": float(e["x"]), "z": float(e["z"]), "t": 0.0, "life": float(e.get("flight", 0.6))})
		"pool_rise":
			var px := float(e.get("pool_x", e["x"]))
			var pz := float(e.get("pool_z", e["z"]))
			for p: Dictionary in _puddles:
				if absf(float(p["x"]) - px) < 4.0 and absf(float(p["z"]) - pz) < 4.0 and not p.has("drain"):
					p["drain"] = float(p["t"])
			_boils = _boils.filter(func(b: Dictionary) -> bool: return absf(float(b["x"]) - px) > 4.0 or absf(float(b["z"]) - pz) > 4.0)
			_splatter(Vector2(float(e["x"]), ArenaSim.floor_y(float(e["z"])) - 20.0), 34, 1.3)
		"mudded", "slipped":
			var ground := ArenaSim.floor_y(float(e["z"]))
			_splatter(Vector2(float(e["x"]), ground - 10.0), 12 if e["type"] == "slipped" else 18, 0.7)
		"round_start":
			_aims.clear()
			_clods.clear()
			_puddles.clear()
			_boils.clear()


func _process(delta: float) -> void:
	_time += delta
	for a: Dictionary in _aims:
		a["t"] = float(a["t"]) + delta
	_aims = _aims.filter(func(a: Dictionary) -> bool: return float(a["t"]) < float(a["life"]) + 0.3)
	for c: Dictionary in _clods:
		c["t"] = float(c["t"]) + delta
	_clods = _clods.filter(func(c: Dictionary) -> bool: return float(c["t"]) < float(c["flight"]))
	for p: Dictionary in _puddles:
		p["t"] = float(p["t"]) + delta
	_puddles = _puddles.filter(func(p: Dictionary) -> bool: return float(p["t"]) < float(p["life"]) \
		and (not p.has("drain") or float(p["t"]) - float(p["drain"]) < DRAIN))
	for b: Dictionary in _boils:
		b["t"] = float(b["t"]) + delta
		if randf() < delta * 18.0:   # gobs of mud jumping out of it
			var s := _spot(float(b["x"]), float(b["z"]))
			var at: Vector2 = (s[0] as Vector2) + Vector2(randf_range(-0.7, 0.7) * float(s[1]), randf_range(-0.5, 0.5) * float(s[2]))
			_splatter(at, 2, 0.45)
	_boils = _boils.filter(func(b: Dictionary) -> bool: return float(b["t"]) < float(b["life"]) + 0.2)
	for d: Dictionary in _drops:
		d["t"] = float(d["t"]) + delta
		d["v"] = (d["v"] as Vector2) + Vector2(0.0, 900.0 * delta)
		d["p"] = (d["p"] as Vector2) + (d["v"] as Vector2) * delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return float(d["t"]) < float(d["life"]))
	queue_redraw()
	_air.queue_redraw()


## Spatter flying off where mud lands.
func _splatter(at: Vector2, n: int, power: float) -> void:
	for i in n:
		var ang := randf_range(PI * 1.05, PI * 1.95)
		var v := Vector2.from_angle(ang) * randf_range(120.0, 420.0) * power
		_drops.append({"p": at, "v": v, "t": 0.0, "life": randf_range(0.3, 0.6), "r": randf_range(2.0, 5.5)})


## The ground where a clod or a puddle is: its centre and half-sizes on screen.
static func _spot(x: float, z: float) -> Array:
	var y := ArenaSim.floor_y(z)
	var ry := (ArenaSim.floor_y(z + FighterSim.MUD_RZ) - ArenaSim.floor_y(z - FighterSim.MUD_RZ)) * 0.5
	return [Vector2(x, y), FighterSim.MUD_RX, maxf(ry, 8.0)]


func _draw() -> void:
	for a: Dictionary in _aims:
		_draw_aim(a)
	for p: Dictionary in _puddles:
		_draw_puddle(p)
	for b: Dictionary in _boils:
		_draw_boil(b)


## Where it will land: a dark wet stain spreading on the ground, its edge drawn, until it lands.
func _draw_aim(a: Dictionary) -> void:
	var s := _spot(float(a["x"]), float(a["z"]))
	var u := clampf(float(a["t"]) / maxf(float(a["life"]), 0.05), 0.0, 1.0)
	var c: Vector2 = s[0]
	var rx: float = s[1]
	var ry: float = s[2]
	var pulse := 0.5 + 0.5 * sin(_time * 14.0)
	_ellipse(c, rx * (0.45 + 0.55 * u), ry * (0.45 + 0.55 * u), Color(DARK, 0.18 + 0.25 * u))
	_ring(c, rx, ry, Color(DARK, 0.35 + 0.35 * pulse * u), 2.5)


func _draw_puddle(p: Dictionary) -> void:
	var s := _spot(float(p["x"]), float(p["z"]))
	var t := float(p["t"])
	var grow := 0.35 + 0.65 * smoothstep(0.0, float(p.get("spread", SPLASH)), t)
	var fade := clampf((float(p["life"]) - t) / DRY, 0.0, 1.0)
	if p.has("drain"):   # the slime rose out of it: its mud goes with it
		var u := clampf((t - float(p["drain"])) / DRAIN, 0.0, 1.0)
		fade *= 1.0 - u
		grow *= 1.0 - 0.4 * u
	var c: Vector2 = s[0]
	var rx: float = float(s[1]) * grow * (0.85 + 0.15 * fade)
	var ry: float = float(s[2]) * grow * (0.85 + 0.15 * fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p["seed"])
	if not _pools.is_empty():
		_draw_pool(p, c, rx, ry, fade, rng)
		return
	# Its edge goes in and out smoothly (a few waves round it, its own for each puddle).
	var waves := []
	for i in 3:
		waves.append([rng.randi_range(2, 6), rng.randf() * TAU, rng.randf_range(0.04, 0.1)])
	var shape := PackedFloat32Array()
	for i in 40:
		var a := TAU * i / 40.0
		var f := 1.0
		for w: Array in waves:
			f += float(w[2]) * sin(a * float(w[0]) + float(w[1]))
		shape.append(f)
	# Soft: wet dark ground round it, then the mud, darker at its rim, lit and shining on top.
	_blob(c, rx * 1.25, ry * 1.3, shape, Color(DARK, 0.25 * fade))
	_blob(c, rx * 1.1, ry * 1.12, shape, Color(DARK, 0.6 * fade))
	_blob(c, rx, ry, shape, Color(MUD.lerp(DARK, 0.45), 0.92 * fade))
	_blob(c + Vector2(-rx * 0.06, -ry * 0.1), rx * 0.78, ry * 0.7, shape, Color(MUD, 0.45 * fade))
	# The lumps that landed, sunk in it, flattened by the view.
	if not _lumps.is_empty():
		for i in 3:
			var tex := _lumps[(int(p["seed"]) + i) % _lumps.size()]
			var at := c + Vector2(rng.randf_range(-0.6, 0.6) * rx, rng.randf_range(-0.45, 0.45) * ry)
			var k := rng.randf_range(0.35, 0.6) * ArenaSim.depth_scale(float(p["z"]))
			draw_set_transform(at, rng.randf_range(-0.4, 0.4), Vector2(k, k * 0.55))
			draw_texture(tex, -tex.get_size() * 0.5, Color(LUMP_TINT * 0.8, 0.85 * fade))
		draw_set_transform(Vector2.ZERO)
	for i in 3:
		var at := c + Vector2(rng.randf_range(-0.55, 0.25) * rx, rng.randf_range(-0.5, -0.15) * ry)
		var len := rng.randf_range(12.0, 26.0)
		draw_line(at, at + Vector2(len, -len * 0.08), Color(WET, 0.3 * fade), 2.0, true)
	# Bubbles swelling slowly and popping.
	for i in 3:
		var phase := fmod(_time * rng.randf_range(0.3, 0.5) + rng.randf(), 1.0)
		var at := c + Vector2(rng.randf_range(-0.55, 0.55) * rx, rng.randf_range(-0.4, 0.4) * ry)
		var r := 2.0 + phase * 4.5
		draw_circle(at, r, Color(DARK, 0.35 * fade * (1.0 - phase)))
		draw_arc(at, r, PI * 1.1, PI * 1.6, 6, Color(WET, (1.0 - phase) * 0.45 * fade), 1.2, true)


## The painted puddle: as wide as the splash (and its wet rim), each puddle one of the pictures, either
## way round, lit by the floor under it (set_light); a few bubbles swelling and popping in it.
func _draw_pool(p: Dictionary, c: Vector2, rx: float, ry: float, fade: float, rng: RandomNumberGenerator) -> void:
	var tex := _pools[int(p["seed"]) % _pools.size()]
	var size := tex.get_size()
	var w := rx * 2.5
	var h := w * size.y / size.x
	var flip := rng.randf() < 0.5
	var top := c.y - h * POOL_MID
	if not p.has("lit"):   # the light on each corner of its pieces, read once, as big as it will be
		var spot := _spot(float(p["x"]), float(p["z"]))
		var w0 := float(spot[1]) * 2.5
		var h0 := w0 * size.y / size.x
		var lit := []
		for j in POOL_GRID.y + 1:
			for i in POOL_GRID.x + 1:
				var at := Vector2(c.x - w0 * 0.5 + w0 * i / POOL_GRID.x, c.y - h0 * POOL_MID + h0 * j / POOL_GRID.y)
				at.y = clampf(at.y, c.y - float(spot[2]), c.y + float(spot[2]))   # what sticks up is lit as the floor it stands on
				lit.append(_light_at(at))
		p["lit"] = lit
	var lit: Array = p["lit"]
	for j in POOL_GRID.y:
		for i in POOL_GRID.x:
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var cols := PackedColorArray()
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var gi := i + corner.x
				var gj := j + corner.y
				var u := float(gi) / POOL_GRID.x
				pts.append(Vector2(c.x - w * 0.5 + w * u, top + h * gj / POOL_GRID.y))
				uvs.append(Vector2(1.0 - u if flip else u, float(gj) / POOL_GRID.y))
				var l: Color = lit[gj * (POOL_GRID.x + 1) + gi]
				cols.append(Color(l, fade))
			draw_polygon(pts, cols, uvs, tex)
	for i in 3:
		var phase := fmod(_time * rng.randf_range(0.3, 0.5) + rng.randf(), 1.0)
		var at := c + Vector2(rng.randf_range(-0.5, 0.5) * rx, rng.randf_range(-0.2, 0.35) * ry)
		var r := 1.5 + phase * 3.5
		draw_circle(at, r, Color(DARK, 0.3 * fade * (1.0 - phase)))
		draw_arc(at, r, PI * 1.1, PI * 1.6, 6, Color(WET, (1.0 - phase) * 0.35 * fade), 1.0, true)


static func _mean_colour(img: Image) -> Color:
	var sum := Color(0, 0, 0)
	var n := 0.0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y)
			sum += Color(c.r, c.g, c.b) * c.a
			n += c.a
	if n < 1.0:
		return Color(0.4, 0.27, 0.22)
	return Color(maxf(sum.r / n, 0.05), maxf(sum.g / n, 0.05), maxf(sum.b / n, 0.05))


## The puddle the slime is coming up from: the mud heaves, bubbles swell and pop all over it faster and
## faster, rings of it spread from the middle, the rim darkens and pulses: the cue to get out of it.
func _draw_boil(b: Dictionary) -> void:
	var s := _spot(float(b["x"]), float(b["z"]))
	var c: Vector2 = s[0]
	var rx: float = s[1]
	var ry: float = s[2]
	var t := float(b["t"])
	var u := clampf(t / maxf(float(b["life"]), 0.05), 0.0, 1.0)
	var on := clampf(t / 0.15, 0.0, 1.0) * (1.0 - clampf((t - float(b["life"])) / 0.2, 0.0, 1.0))
	var pulse := 0.5 + 0.5 * sin(_time * (10.0 + 14.0 * u))
	_ring(c, rx * 1.05, ry * 1.05, Color(DARK, (0.35 + 0.4 * pulse) * on), 3.0)
	for i in 3:   # rings of mud spreading out from the middle
		var k := fmod(t * (1.2 + 1.5 * u) + i / 3.0, 1.0)
		_ring(c, rx * 0.9 * k, ry * 0.9 * k, Color(WET, (1.0 - k) * 0.35 * on), 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b["x"] * 13.0 + b["z"] * 7.0)
	for i in 6 + int(10.0 * u):
		var phase := fmod(_time * rng.randf_range(1.2, 2.4) * (1.0 + 1.5 * u) + rng.randf(), 1.0)
		var at := c + Vector2(rng.randf_range(-0.75, 0.75) * rx, rng.randf_range(-0.6, 0.6) * ry)
		var r := (2.5 + phase * (5.0 + 5.0 * u)) * ArenaSim.depth_scale(float(b["z"]))
		draw_circle(at, r, Color(LIGHT, 0.85 * on * (1.0 - phase * 0.4)))
		draw_circle(at + Vector2(0.0, r * 0.25), r * 0.7, Color(MUD, 0.7 * on))
		draw_arc(at, r, PI * 1.05, PI * 1.75, 8, Color(WET, (1.0 - phase) * 0.8 * on), 1.6, true)


func _draw_air() -> void:
	for c: Dictionary in _clods:
		_draw_clod(c)
	for d: Dictionary in _drops:
		var k := 1.0 - float(d["t"]) / float(d["life"])
		_air.draw_circle(d["p"], float(d["r"]) * (0.5 + 0.5 * k), Color(MUD, k))


## A spray of gobs (the clod): each leaves its hand a little after the first, flies its own arc and
## lands somewhere on the spot it aimed at (MUD_RX, MUD_RZ round it), a few big ones and many small.
func _spray() -> Array:
	var gobs := []
	for i in GOBS:
		var big := i < 4
		var shape := PackedFloat32Array()
		for k in 7:
			shape.append(randf_range(0.75, 1.15))
		gobs.append({"dx": randf_range(-0.85, 0.85) * FighterSim.MUD_RX * (0.6 if big else 1.0),
			"dz": randf_range(-0.85, 0.85) * FighterSim.MUD_RZ, "delay": randf_range(0.0, 0.2) if not big else randf_range(0.0, 0.06),
			"arc": ARC * randf_range(0.55, 1.25), "r": randf_range(15.0, 22.0) if big else randf_range(5.0, 11.0),
			"spin": randf() * TAU, "turn": randf_range(-8.0, 8.0), "up": randf_range(-25.0, 25.0), "shape": shape,
			"lump": randi()})
	return gobs


## Where a gob is at u (0..1 of its flight): on screen, and its height above the floor.
func _gob_at(c: Dictionary, g: Dictionary, u: float) -> Array:
	var x := lerpf(float(c["x0"]), float(c["x"]) + float(g["dx"]), u)
	var z := lerpf(float(c["z0"]), float(c["z"]) + float(g["dz"]), u)
	var up := lerpf(THROW_UP + float(g["up"]), 0.0, u) + float(g["arc"]) * 4.0 * u * (1.0 - u)
	return [Vector2(x, ArenaSim.floor_y(z) - up * ArenaSim.depth_scale(z)), z, up]


## The spray in the air: lumps of mud stretched the way they fly, turning, dark-rimmed and lit on top;
## their shadows on the floor under them.
func _draw_clod(c: Dictionary) -> void:
	var t := float(c["t"]) / maxf(float(c["flight"]), 0.05)
	for g: Dictionary in c["gobs"]:
		var d := float(g["delay"])
		var u := clampf((t - d) / (1.0 - d), 0.0, 1.0)
		if t < d:
			continue
		var now := _gob_at(c, g, u)
		var ahead := _gob_at(c, g, minf(u + 0.04, 1.0))
		var at: Vector2 = now[0]
		var z: float = now[1]
		var ds := ArenaSim.depth_scale(z)
		var r := float(g["r"]) * ds
		var fly := (ahead[0] as Vector2) - at
		var ang := fly.angle() if fly.length() > 0.5 else 0.0
		var stretch := 1.0 + clampf(fly.length() / 18.0, 0.0, 0.9)
		var shadow := Vector2(at.x, ArenaSim.floor_y(z))
		_air.draw_set_transform(shadow, 0.0, Vector2(1.0, 0.35))
		_air.draw_circle(Vector2.ZERO, r * 0.9, Color(0, 0, 0, 0.18))
		var shape: PackedFloat32Array = g["shape"]
		var spin := float(g["spin"]) + float(c["t"]) * float(g["turn"])
		if not _lumps.is_empty():   # a lump of its own mud, turning as it flies
			var tex := _lumps[int(g["lump"]) % _lumps.size()]
			_air.draw_set_transform(at, spin, Vector2(1.0 + (stretch - 1.0) * 0.3, 1.0) * r / 24.0)
			_air.draw_texture(tex, -tex.get_size() * 0.5, LUMP_TINT)
			continue
		_air.draw_set_transform(at, ang, Vector2(stretch, 1.0 / sqrt(stretch)))
		_gob(Vector2.ZERO, r * 1.1, shape, spin, Color(DARK, 0.85))
		_gob(Vector2.ZERO, r, shape, spin, MUD)
		_air.draw_set_transform(Vector2.ZERO)


## One lump: a round with its edge going in and out (shape), turned.
func _gob(c: Vector2, r: float, shape: PackedFloat32Array, spin: float, col: Color) -> void:
	var n := shape.size()
	var pts := PackedVector2Array()
	for i in n:
		var a := spin + TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r * shape[i])
	_air.draw_colored_polygon(pts, col)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _ring(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)


## An uneven round splash: an ellipse whose edge goes in and out (shape: one factor per point).
func _blob(c: Vector2, rx: float, ry: float, shape: PackedFloat32Array, col: Color) -> void:
	var n := shape.size()
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * shape[i])
	draw_colored_polygon(pts, col)

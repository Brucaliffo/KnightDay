extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
## Arena backdrop.
##
## Painted art: put PNGs in  assets/backgrounds/<location>/  (see docs/art/style-guide.md).
##   full.png                     one complete painting, floor included (no parallax), and/or
##   sky.png far.png [far2.png] mid.png floor.png   layers on the same canvas, back to front, with parallax
##                                (far2: an optional plane between the far and the middle distance)
##                                (tools/strati_sfondo.py cuts them out of full.png; with both, the
##                                layers are drawn and full.png only gives the light)
##   front.png                    optional foreground drawn OVER the knights
## All files of a location share one canvas size (recommended 3072x1440). The walkable floor
## is the bottom third of the canvas. Missing files fall back to a code-drawn placeholder.

const ArenaSim = preload("res://scripts/arena_sim.gd")
const Ink = preload("res://scripts/ink.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const SceneLight = preload("res://scripts/scene_light.gd")
const ArenaFront = preload("res://scripts/arena_front.gd")
const ArenaFauna = preload("res://scripts/arena_fauna.gd")
const ArenaFlash = preload("res://scripts/arena_flash.gd")
const ArenaDrift = preload("res://scripts/arena_drift.gd")
const ArenaAir = preload("res://scripts/arena_air.gd")
const DARK := 0.23      # a painting darker than this (mean light) is a dark place: eyes in the dark
const HORIZON := 0.62   # where the painted floor begins, as a share of the canvas (tools/strati_sfondo.py)

const VIEW := Vector2(1280, 720)
const CAM_DRIFT := 80.0            # how far the camera follows the fight sideways
const SHAKE_MARGIN := 30.0
const LAYERS := [["sky", 0.1], ["clouds", 0.16], ["far", 0.3], ["far2", 0.45], ["mid", 0.6], ["floor", 1.0]]
const FRONT_LAYER := ["front", 1.25]
const WIND_SHADER := preload("res://scripts/vento_fondo.gdshader")
const SKY_SHADER := preload("res://scripts/cielo.gdshader")
const BANNER_SHADER := preload("res://scripts/bandiera.gdshader")
const SMOKE_SHADER := preload("res://scripts/fumo.gdshader")
const MOSS_SHADER := preload("res://scripts/alghe.gdshader")
const SHADOW_SHADER := preload("res://scripts/ombre_nuvole.gdshader")
const FLOW_SHADER := preload("res://scripts/nuvole_flusso.gdshader")
const WATER_SHADER := preload("res://scripts/acqua.gdshader")
const FIRE_SHADER := preload("res://scripts/fuoco.gdshader")
const FireGlow = preload("res://scripts/fire_glow.gd")
const ScenaDipinta = preload("res://scripts/scena_dipinta.gd")
const Appeso = preload("res://scripts/appeso.gd")
## Wind in the far and middle layers (vento_fondo.gdshader) by painted place, 0..1: the crowns sway
## and now and then a gust crosses the wood. Places not listed stay still (the lairs, the cave).
## The big trees are in the middle layer: they sway a little less than the far wood.
const WIND := {"foresta": 0.5}
const WIND_LAYER := {"far": 1.0, "far2": 0.85, "mid": 0.75}

var location: String = "foresta"
var has_art: bool = false
var light: Dictionary = SceneLight.NEUTRAL   # read from the painting, for the fighters
var _ink: Ink
var front_props: ArenaFront = null   # the blurred pieces over the fighters (game.gd tells it who they are)
var front_drift: ArenaDrift = null  # small things passing right in front of the camera (game.gd: who the fighters are)
var ground_paint: Callable          # (x, y) on the stage -> the painted floor's colour there (arena_ground.gd)


## Builds the layers for a location. Returns a node for the foreground layer,
## which the caller adds above the knights.
func setup(p_location: String) -> Node2D:
	location = p_location
	_ink = Ink.new(self, 7)
	_ink.boil = false
	var dir := "res://assets/backgrounds/%s/" % location
	# Read once: its light and its fires come from the whole painting (read ahead, if prefetch was
	# told where the fight would be). With its parallax layers beside it (tools/strati_sfondo.py)
	# those are drawn instead, each sliding at its own speed as the camera drifts.
	var img := _take(dir + "full.png")
	if img != null:
		light = SceneLight.analyse(dir + "full.png", Vector2(0.5, 0.78), img)
	var lit: Sprite2D = null   # the layer that carries the painting's fires
	if ResFile.exists(dir + "floor.png"):
		var layers := {}   # name -> [Parallax2D, Image]
		for entry: Array in LAYERS:
			var limg := _take(dir + str(entry[0]) + ".png")
			if limg != null:
				add_child(_make_layer(ImageTexture.create_from_image(limg), float(entry[1])))
				lit = (get_child(get_child_count() - 1) as Node).get_child(0) as Sprite2D
				layers[entry[0]] = [get_child(get_child_count() - 1), limg]
				_add_life(get_child(get_child_count() - 1), lit, str(entry[0]))
		_add_fauna(layers, lit, location.begins_with("tana_") or (img != null and _mean_light(img) < DARK))
		_add_banners(layers, dir)
		_add_fire_glow(layers)
		_add_scenes(layers, dir)
		_add_smoke(layers, dir)
		_add_hanging(layers, dir)
		_add_cloud_shadows(layers)
		_add_lightning(layers)
		_add_loops()
	elif img != null:
		add_child(_make_layer(ImageTexture.create_from_image(img), 1.0))
		lit = (get_child(get_child_count() - 1) as Node).get_child(0) as Sprite2D
	else:
		for entry: Array in LAYERS:
			var tex := _load_texture(dir + str(entry[0]) + ".png")
			if tex != null:
				add_child(_make_layer(tex, float(entry[1])))
				has_art = true
	if lit != null:
		has_art = true
		if img != null:
			SceneLight.add_lights(lit, dir + "full.png", lit.texture.get_size(), light, img)
			var size := lit.texture.get_size()
			var k := lit.scale.x
			var top_left := lit.position - size * k * 0.5
			ground_paint = func(x: float, y: float) -> Color:
				var q := (Vector2(x, y) - top_left) / k
				return img.get_pixel(clampi(int(q.x), 0, int(size.x) - 1), clampi(int(q.y), 0, int(size.y) - 1))
			light = light.duplicate()   # (analyse may hand out a shared one)
			light["floor"] = _floor_colour(img)
	var front := Node2D.new()
	front.name = "Foreground"
	var ftex := _load_texture(dir + str(FRONT_LAYER[0]) + ".png")
	if ftex != null:
		front.add_child(_make_layer(ftex, float(FRONT_LAYER[1])))
	front_props = ArenaFront.new()
	front_props.name = "Props"
	front.add_child(front_props)
	front_props.setup(location)
	front_drift = ArenaDrift.new()
	front_drift.name = "Drift"
	front.add_child(front_drift)
	front_drift.setup(location)
	print("arena '%s': %s" % [location, "painted art" if has_art else "placeholder"])
	queue_redraw()
	return front


## The life of one layer: the sky's clouds drifting (cielo.gdshader), the wind in the trees
## (vento_fondo.gdshader), and what moves inside that layer (arena_air.gd layer_air: leaves, mist,
## birds, shafts of sun), so the nearer layers pass in front of it.
func _add_life(layer: Node, sprite: Sprite2D, kind: String) -> void:
	var w := float(WIND.get(location.get_slice("/", 0), 0.0)) * float(WIND_LAYER.get(kind, 0.0))
	if kind == "far" and ResFile.exists("res://assets/backgrounds/%s/far2.png" % location):
		w = 0.0   # with a far2 the far layer is hills and sky: the wind starts at the far wood
	if kind == "sky" or kind == "clouds":
		var sky := ShaderMaterial.new()
		sky.shader = SKY_SHADER
		var c: Dictionary = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("nuvole", {})
		if kind == "clouds":   # the low clouds: drifting on, faster than the sky, rolling over
			sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			sky.set_shader_parameter("pan_px", 0.0)
			sky.set_shader_parameter("scroll", float(c.get("scroll", 14.0)))
			sky.set_shader_parameter("boil_px", float(c.get("boil", 26.0)))
			sky.set_shader_parameter("warp_px", 10.0)
		else:
			sky.set_shader_parameter("boil_px", float(c.get("boil_sky", 0.0)))
			# In a lair the "sky" is the far depth of the cave (or the land outside its mouth): it stays put.
			if location.begins_with("tana_") or c.has("pan"):
				sky.set_shader_parameter("pan_px", float(c.get("pan", 0.0)))
		sprite.material = sky
	elif _layer_cfg("fuoco", kind) != null:
		# The painted fires of this layer licking and flickering (fuoco.gdshader), PAINTING "fuoco":
		# {"strato", "forza": how far the tongues waver}; the mask beside the layer.
		var fc: Dictionary = _layer_cfg("fuoco", kind)
		var fmask := _load_texture("res://assets/backgrounds/%s/%s_fuoco.png" % [location, kind])
		if fmask != null:
			var fmat := ShaderMaterial.new()
			fmat.shader = FIRE_SHADER
			fmat.set_shader_parameter("mask", fmask)
			fmat.set_shader_parameter("lick_px", 5.0 * float(fc.get("forza", 1.0)))
			sprite.material = fmat
	elif _layer_cfg("alghe", kind) != null:
		# The moss hanging from the branches swinging (alghe.gdshader), PAINTING "alghe": {"strato":
		# [layers], "forza": how far a tip swings}; the mask beside the layer.
		var mc: Dictionary = _layer_cfg("alghe", kind)
		var amask := _load_texture("res://assets/backgrounds/%s/%s_alghe.png" % [location, kind])
		if amask != null:
			var amat := ShaderMaterial.new()
			amat.shader = MOSS_SHADER
			amat.set_shader_parameter("mask", amask)
			amat.set_shader_parameter("sway_px", float(mc.get("forza", 7.0)) * (0.6 if kind == "far2" else 1.0))
			sprite.material = amat
	elif _water_cfg(kind) != null:
		# The still water of this layer rippling (acqua.gdshader), PAINTING "acqua": {"strato",
		# "onda": how far the reflections waver, canvas px}; the mask beside the layer.
		var wc: Dictionary = _water_cfg(kind)
		var wmask := _load_texture("res://assets/backgrounds/%s/%s_acqua.png" % [location, kind])
		if wmask != null:
			var wmat := ShaderMaterial.new()
			wmat.shader = WATER_SHADER
			wmat.set_shader_parameter("mask", wmask)
			wmat.set_shader_parameter("wave_px", float(wc.get("onda", 3.0)))
			sprite.material = wmat
	elif _flow_cfg(kind) != null:
		# Clouds streaming between the mountains of this layer (nuvole_flusso.gdshader), PAINTING
		# "flusso": {"strato", "vel": canvas px per second, "dir": Vector2}; the mask beside the layer.
		var f: Dictionary = _flow_cfg(kind)
		var mask := _load_texture("res://assets/backgrounds/%s/%s_flusso.png" % [location, kind])
		if mask != null:
			var mat := ShaderMaterial.new()
			mat.shader = FLOW_SHADER
			mat.set_shader_parameter("mask", mask)
			mat.set_shader_parameter("flow_px", float(f.get("vel", 8.0)) * 9.0)
			mat.set_shader_parameter("dir", f.get("dir", Vector2(1.0, 0.06)))
			mat.set_shader_parameter("period", float(f.get("periodo", 9.0)))   # a waterfall: short
			sprite.material = mat
	elif kind == "floor" and (ArenaAir.PAINTING.get(location, {}) as Dictionary).has("volta"):
		# The boughs overhead, in the nearest layer, swaying in the wind (vento_fondo.gdshader) and
		# the floor under them still: PAINTING "volta": {"basso": share of the height where the sway
		# ends, "pieno": above this it is full, "forza"}.
		var vc: Dictionary = ArenaAir.PAINTING[location]["volta"]
		var vmat := ShaderMaterial.new()
		vmat.shader = WIND_SHADER
		vmat.set_shader_parameter("strength", float(vc.get("forza", 0.6)))
		vmat.set_shader_parameter("ground", float(vc.get("basso", 0.3)))
		vmat.set_shader_parameter("top_full", float(vc.get("pieno", 0.04)))
		sprite.material = vmat
	elif w > 0.0:
		var mat := ShaderMaterial.new()
		mat.shader = WIND_SHADER
		mat.set_shader_parameter("strength", w)
		mat.set_shader_parameter("ground", HORIZON - 0.02)
		sprite.material = mat
	for p: Node in ArenaAir.layer_air(location, kind):
		layer.add_child(p)


## A heavy blow in the fight (game.gd): the birds on the ruins take fright (arena_fauna.gd).
func startle() -> void:
	for layer: Node in get_children():
		for c: Node in layer.get_children():
			if c is ArenaFauna:
				(c as ArenaFauna).startle()


## The banners of a painting waving (bandiera.gdshader): cut out of their layers beforehand, each its
## own picture, listed in bandiere.json beside the layers ([{"layer", "file", "x", "y"}], x/y its
## top-left in the painting's pixels); placed back exactly where it was, inside its own layer.
## PAINTING "bandiere": {"vento": how hard the wind blows them, 1 a breeze}.
func _add_banners(layers: Dictionary, dir: String) -> void:
	var path := dir + "bandiere.json"
	if not ResFile.exists(path):
		return
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (list is Array):
		return
	var cfg: Dictionary = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("bandiere", {})
	var i := 0
	for b: Dictionary in list:
		if not layers.has(str(b["layer"])):
			continue
		var tex := _load_texture(dir + "bandiere/" + str(b["file"]))
		if tex == null:
			continue
		var layer: Node = layers[str(b["layer"])][0]
		var under: Sprite2D = layer.get_child(0)
		var k := under.scale.x
		var top_left := under.position - under.texture.get_size() * k * 0.5
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(k, k)
		s.position = top_left + Vector2(float(b["x"]), float(b["y"])) * k
		var mat := ShaderMaterial.new()
		mat.shader = BANNER_SHADER
		mat.set_shader_parameter("wind", float(cfg.get("vento", 1.0)))
		mat.set_shader_parameter("phase", float(i) * 2.3)
		s.material = mat
		layer.add_child(s)
		layer.move_child(s, 1)   # right over its layer, under that layer's air
		i += 1


## Short painted scenes (tools/clip_dipinta.py) playing now and then over their spot of a layer:
## PAINTING "scena": [{"nome": the scene's folder and json, "ogni": [min, max] seconds between,
## "prima": seconds before the first}].
## The smoke of a painted fire rising (fumo.gdshader): cut out of its layer beforehand into fumo/,
## PAINTING "fumo": [{"strato", "file", "x", "y"}] (x/y its top-left in the painting's pixels).
func _add_smoke(layers: Dictionary, dir: String) -> void:
	var list: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("fumo")
	if not (list is Array):
		return
	var i := 0
	for e: Dictionary in list:
		var kind := str(e["strato"])
		var tex := _load_texture(dir + "fumo/" + str(e["file"]))
		if tex == null or not layers.has(kind):
			continue
		var layer: Node = layers[kind][0]
		var under: Sprite2D = layer.get_child(0)
		var k := under.scale.x
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(k, k)
		s.position = under.position - under.texture.get_size() * k * 0.5 + Vector2(float(e["x"]), float(e["y"])) * k
		var mat := ShaderMaterial.new()
		mat.shader = SMOKE_SHADER
		mat.set_shader_parameter("phase", float(i) * 3.7)
		s.material = mat
		layer.add_child(s)
		layer.move_child(s, 1)
		i += 1


## Things hanging from a painting's beam swinging (appeso.gd): cut out beforehand into appesi/, listed
## in appesi.json beside the layers: [{"layer", "file", "x", "y", "px", "py"}] (x/y its top-left in the
## painting's pixels, px/py the knot it hangs from, inside the picture).
func _add_hanging(layers: Dictionary, dir: String) -> void:
	var path := dir + "appesi.json"
	if not ResFile.exists(path):
		return
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (list is Array):
		return
	for e: Dictionary in list:
		var kind := str(e["layer"])
		var tex := _load_texture(dir + "appesi/" + str(e["file"]))
		if tex == null or not layers.has(kind):
			continue
		var layer: Node = layers[kind][0]
		var under: Sprite2D = layer.get_child(0)
		var k := under.scale.x
		var knot := Vector2(float(e["px"]), float(e["py"]))
		var s: Sprite2D = Appeso.new()
		s.texture = tex
		s.centered = false
		s.offset = -knot
		s.scale = Vector2(k, k)
		s.position = under.position - under.texture.get_size() * k * 0.5 + (Vector2(float(e["x"]), float(e["y"])) + knot) * k
		layer.add_child(s)
		layer.move_child(s, 1)


func _add_scenes(layers: Dictionary, dir: String) -> void:
	var list: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("scena")
	if not (list is Array):
		return
	for cfg: Dictionary in list:
		var name := str(cfg["nome"])
		if not ResFile.exists(dir + name + ".json"):
			continue
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + name + ".json"))
		if not (info is Dictionary) or not layers.has(str(info["layer"])):
			continue
		var frames: Array[Texture2D] = []
		for f: String in info["frames"]:
			var tex := _load_texture(dir + name + "/" + f)
			if tex != null:
				frames.append(tex)
		if frames.is_empty():
			continue
		var layer: Node = layers[str(info["layer"])][0]
		var under: Sprite2D = layer.get_child(0)
		var k := under.scale.x
		var top_left := under.position - under.texture.get_size() * k * 0.5
		var s: Sprite2D = ScenaDipinta.new()
		s.centered = false
		s.scale = Vector2(k, k)
		s.position = top_left + Vector2(float(info["x"]), float(info["y"])) * k
		var every: Array = cfg.get("ogni", [25.0, 50.0])
		s.setup(frames, float(info["fps"]), Vector2(float(every[0]), float(every[1])), float(cfg.get("prima", 8.0)))
		layer.add_child(s)
		layer.move_child(s, 1)   # right over its layer, under that layer's air


## Shadows of clouds sliding over the floor (ombre_nuvole.gdshader), in the paintings that have them:
## PAINTING "ombre": {"da": the stage y of the floor's horizon, "scuro", "copre", "vel"}.
func _add_cloud_shadows(layers: Dictionary) -> void:
	var cfg: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("ombre")
	if not (cfg is Dictionary) or not layers.has("floor"):
		return
	var top := float(cfg.get("da", 450.0))
	var r := ColorRect.new()
	r.position = Vector2(-300.0, top)
	r.size = Vector2(1900.0, VIEW.y + SHAKE_MARGIN - top + 40.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADOW_SHADER
	mat.set_shader_parameter("origin", r.position)
	mat.set_shader_parameter("size", r.size)
	mat.set_shader_parameter("dark", float(cfg.get("scuro", 0.32)))
	mat.set_shader_parameter("cover", float(cfg.get("copre", 0.45)))
	mat.set_shader_parameter("speed", float(cfg.get("vel", 22.0)))
	r.material = mat
	var layer: Node = layers["floor"][0]
	layer.add_child(r)
	layer.move_child(r, 1)


## The painted fires lighting the room, wavering (fire_glow.gd): PAINTING "fuoco" {"luce": [the
## flames: [canvas px, layer, reach], or stage points over the floor layer], "raggio": how far their
## light reaches, "luce_forza"}. The painted flames of that layer flicker in time with their light.
func _add_fire_glow(layers: Dictionary) -> void:
	var f: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("fuoco")
	if not (f is Dictionary) or not (f as Dictionary).has("luce") or not layers.has("floor"):
		return
	# Each light in its flame's own layer, so it slides with it: [canvas px, layer, reach] or, the
	# old way, a stage point over the floor layer.
	var by_layer := {}
	for e: Variant in (f as Dictionary)["luce"]:
		var kind := "floor"
		var p: Vector2
		var reach := 1.0
		if e is Array:
			kind = str(e[1])
			if not layers.has(kind):
				continue
			var under: Sprite2D = (layers[kind][0] as Node).get_child(0)
			var k := under.scale.x
			p = under.position - under.texture.get_size() * k * 0.5 + (e[0] as Vector2) * k
			reach = float(e[2]) if (e as Array).size() > 2 else 1.0
		else:
			p = e
		if not by_layer.has(kind):
			by_layer[kind] = []
		(by_layer[kind] as Array).append([p, reach])
	for kind: String in by_layer:
		var g := FireGlow.new()
		g.name = "FireGlow"
		var under: Sprite2D = (layers[kind][0] as Node).get_child(0)
		g.setup(by_layer[kind], float(f.get("raggio", 420.0)), float(f.get("luce_forza", 0.2)), Color(1.0, 0.55, 0.22),
				under.material as ShaderMaterial if under.material is ShaderMaterial and (under.material as ShaderMaterial).shader == FIRE_SHADER else null)
		(layers[kind][0] as Node).add_child(g)


func _layer_cfg(key: String, kind: String) -> Variant:
	var f: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get(key)
	if not (f is Dictionary):
		return null
	var st: Variant = (f as Dictionary).get("strato", "")
	return f if (st is Array and kind in (st as Array)) or str(st) == kind else null


func _water_cfg(kind: String) -> Variant:
	var f: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("acqua")
	return f if f is Dictionary and str((f as Dictionary).get("strato", "")) == kind else null


func _flow_cfg(kind: String) -> Variant:
	var f: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("flusso")
	return f if f is Dictionary and str((f as Dictionary).get("strato", "")) == kind else null


## Lightning far off, in the paintings that have it (arena_air.gd PAINTING, "lampi").
const FLASH_LAYER := {"sky": 1.0, "clouds": 1.0, "far": 0.9, "far2": 0.7, "mid": 0.35, "floor": 0.12}
func _add_lightning(layers: Dictionary) -> void:
	var cfg: Variant = (ArenaAir.PAINTING.get(location, {}) as Dictionary).get("lampi")
	if not (cfg is Dictionary):
		return
	var lit: Array = []
	for kind: String in FLASH_LAYER:
		if layers.has(kind):
			lit.append([(layers[kind][0] as Node).get_child(0), FLASH_LAYER[kind], kind in ["sky", "clouds"]])
	var f := ArenaFlash.new()
	f.name = "Lightning"
	add_child(f)
	f.setup(lit, cfg, hash(location))


## What is heard all the time in a painting: its own ambience (assets/audio/arene/<painting>.ogg, foresta/2
## -> foresta_2, made with tools/suoni_elevenlabs.py) and whatever arena_air.gd PAINTING adds ("suoni":
## [[ogg, dB], ...]), as the rain of one where it always rains: looped, on the effects bus, faded in.
const AMBIENCE_DIR := "res://assets/audio/arene/"
const AMBIENCE_DB := -6.0   # the ambiences are normalised to -24 LUFS; the fight's music plays over them


func _add_loops() -> void:
	var loops: Array = [[AMBIENCE_DIR + location.replace("/", "_") + ".ogg", AMBIENCE_DB]]
	loops.append_array((ArenaAir.PAINTING.get(location, {}) as Dictionary).get("suoni", []))
	for l: Array in loops:
		var path := str(l[0])
		var stream: AudioStreamOggVorbis = ResFile.ogg(path) if ResFile.exists(path) else null
		if stream == null:
			continue
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
		p.volume_db = -60.0
		var db := float(l[1])
		p.ready.connect(func() -> void:   # (the arena may be built before it is in the tree)
			p.play(randf() * stream.get_length())   # not always from the same drop
			p.create_tween().tween_property(p, "volume_db", db, 2.0).set_trans(Tween.TRANS_SINE))
		add_child(p)


## Animals and insects in the painting (arena_fauna.gd), each inside the layer it lives in.
func _add_fauna(layers: Dictionary, any: Sprite2D, dark: bool) -> void:
	if any == null or not layers.has("far") or not layers.has("mid"):
		return
	var size := any.texture.get_size()
	var k := any.scale.x
	var top_left := any.position - size * k * 0.5
	var px := func(x: float, y: float) -> Vector2i:   # stage point -> canvas pixel
		var q := (Vector2(x, y) - top_left) / k
		return Vector2i(clampi(int(q.x), 0, int(size.x) - 1), clampi(int(q.y), 0, int(size.y) - 1))
	var alpha := func(name: String, x: float, y: float) -> float:
		if not layers.has(name):
			return 0.0
		var p: Vector2i = px.call(x, y)
		return (layers[name][1] as Image).get_pixelv(p).a
	var haze := func(x: float, y: float) -> Color:
		var img: Image = layers["far"][1]
		var c := Color(0, 0, 0, 0)
		for dx in range(-40, 41, 20):
			for dy in range(-40, 41, 20):
				c += img.get_pixelv(px.call(x + dx, y + dy))
		return Color(c.r / 25.0, c.g / 25.0, c.b / 25.0)
	# (a repainted arena says where its own floor begins: PAINTING "orizzonte")
	var hz := float((ArenaAir.PAINTING.get(location, {}) as Dictionary).get("orizzonte", HORIZON))
	var ground := top_left.y + size.y * k * hz - 2.0
	var far_look := func(x: float, y: float) -> float:
		return (1.0 - float(alpha.call("mid", x, y))) * (1.0 - float(alpha.call("floor", x, y)))
	var mid_look := func(x: float, y: float) -> float:
		return 1.0 - float(alpha.call("floor", x, y))
	for kind: String in ["far", "far2", "mid", "floor"]:
		if not layers.has(kind):
			continue
		# (the far wood only for eyes placed there by hand, in the gaps between nearer roots)
		# (or animals a painting puts there itself: bats in front of the far cliffs)
		if kind == "far2" and not ((ArenaFauna.EYE_SPOTS.get(location, {}) as Dictionary).has("far2")) \
				and not ((ArenaFauna.PAINTING_ZONES.get(location, {}) as Dictionary).has("far2")):
			continue
		var f := ArenaFauna.new()
		f.name = "Fauna"
		f.stones = func(x: float, y: float) -> float: return float(alpha.call("mid", x, y))
		var img: Image = layers[kind][1]
		var paint := func(x: float, y: float) -> Color:
			return img.get_pixelv(px.call(x, y))
		var look: Callable = far_look if kind == "far" or kind == "far2" else mid_look if kind == "mid" else func(_x: float, _y: float) -> float: return 1.0
		if f.setup(location, kind, ground, look, paint, haze, dark):
			(layers[kind][0] as Node).add_child(f)
			# Its own mist drifts in front of its animals (PAINTING "animali_nella_nebbia": false, they in front:
			# small ones, the mice in the ruins, went ghostly behind it).
			if ArenaAir.PAINTING.has(location) and bool((ArenaAir.PAINTING[location] as Dictionary).get("animali_nella_nebbia", true)):
				(layers[kind][0] as Node).move_child(f, 1)
		else:
			f.free()


## How bright a painting is overall (0..1): below DARK, eyes shine in its darkest corners.
## The painted floor's colour where the fighters stand (the earth of a finisher film takes it).
static func _floor_colour(img: Image) -> Color:
	var sum := Color(0, 0, 0)
	var n := 0
	for fy in [0.80, 0.84, 0.88, 0.92]:
		for i in 12:
			var x := int(img.get_width() * (0.15 + 0.7 * float(i) / 11.0))
			sum += img.get_pixel(x, int(img.get_height() * fy))
			n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n)


static func _mean_light(img: Image) -> float:
	var small := img.duplicate() as Image
	small.resize(32, 15, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for y in 15:
		for x in 32:
			sum += small.get_pixel(x, y).get_luminance()
	return sum / (32.0 * 15.0)


## Paintings being read ahead on another thread: path -> [task id, [Image]].
static var _ahead := {}


## Starts reading a location's painting in the background (world.gd, while the knights draw their
## swords on the map): a 2560 px PNG takes ~35 ms, a stutter as the fight opened.
static func prefetch(p_location: String) -> void:
	for p: String in _ahead.keys():   # read for a fight that never opened: let go
		if WorkerThreadPool.is_task_completed(int(_ahead[p][0])):
			WorkerThreadPool.wait_for_task_completion(int(_ahead[p][0]))
			_ahead.erase(p)
	var dir := "res://assets/backgrounds/%s/" % p_location
	var names := ["full"]
	if ResFile.exists(dir + "floor.png"):
		for entry: Array in LAYERS:
			names.append(str(entry[0]))
	for n: String in names:
		var path := dir + n + ".png"
		if _ahead.has(path) or not ResFile.exists(path):
			continue
		var out := [null]
		var task := WorkerThreadPool.add_task(func() -> void:
			var img := ResFile.image(path)
			if img != null and img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)   # as the card takes it: no conversion as it is drawn
			out[0] = img, false, "sfondo " + p_location)
		_ahead[path] = [task, out]


## Waits for every painting still being read in the background, and lets them go (main.gd, as the
## game closes: a thread still decoding as the engine shuts down crashed it on quit).
static func drain() -> void:
	for p: String in _ahead.keys():
		WorkerThreadPool.wait_for_task_completion(int(_ahead[p][0]))
	_ahead.clear()


## The painting at `path`: the one read ahead (waited for if not done yet), or read now.
static func _take(path: String) -> Image:
	if _ahead.has(path):
		var job: Array = _ahead[path]
		_ahead.erase(path)
		WorkerThreadPool.wait_for_task_completion(int(job[0]))
		var img: Image = job[1][0]
		if img != null:
			return img
	return ResFile.image(path) if ResFile.exists(path) else null


## Read as a file (scripts/res_file.gd): with the pictures kept as they are (tools/esporta_demo.sh)
## load() returns nothing, and the arena fell back to the placeholder.
static func _load_texture(path: String) -> Texture2D:
	if not ResFile.exists(path):
		return null
	var img := ResFile.image(path)
	return ImageTexture.create_from_image(img) if img != null else null


static func _make_layer(tex: Texture2D, scroll: float) -> Parallax2D:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1.0)
	var s := Sprite2D.new()
	s.texture = tex
	var size := tex.get_size()
	var need := Vector2(VIEW.x + 2.0 * CAM_DRIFT * maxf(scroll, 1.0) + SHAKE_MARGIN, VIEW.y + SHAKE_MARGIN)
	var k := need.y / size.y
	if size.x * k < need.x:
		push_warning("background %s is too narrow (%dx%d): use about 32:15, e.g. 3072x1440. The floor will not line up."
			% [tex.resource_path, size.x, size.y])
		k = need.x / size.x
	s.scale = Vector2(k, k)
	# Bottom-anchored: the painted floor (bottom third) stays under the knights' feet.
	s.position = Vector2(VIEW.x * 0.5, VIEW.y + SHAKE_MARGIN * 0.5 - size.y * k * 0.5)
	p.add_child(s)
	return p


# --- Placeholder (no painted art yet) ------------------------------------------

func _draw() -> void:
	if has_art or _ink == null:
		return
	_ink.begin()
	var top := ArenaSim.FLOOR_TOP_Y
	# Sky as horizontal bands (fake gradient, warm at the horizon).
	var sky := [Color("e9d3a8"), Color("ecd9b2"), Color("efdfbd"), Color("f2e5c8"), Color("f3e1bc")]
	for i in sky.size():
		draw_rect(Rect2(-120, -80 + i * 120, 1520, 121), sky[i])
	_ink.ellipse(Vector2(1040, 150), 42, 42, Color("f8f0da"), 2.4, 28)

	var far := PackedVector2Array([Vector2(-120, top - 150)])
	for i in 9:
		far.append(Vector2(-120 + i * 180.0, top - 170.0 - 40.0 * sin(i * 1.3)))
	far.append_array([Vector2(1400, top - 160), Vector2(1400, top), Vector2(-120, top)])
	_ink.poly(far, Color("c3c9a4"), 1.6)
	_draw_castle(Vector2(900, top - 205))
	var mid := PackedVector2Array([Vector2(-120, top - 70)])
	for i in 8:
		mid.append(Vector2(-120 + i * 200.0, top - 80.0 - 30.0 * sin(i * 2.1 + 1.0)))
	mid.append_array([Vector2(1400, top - 60), Vector2(1400, top), Vector2(-120, top)])
	_ink.poly(mid, Color("a9bf8e"), 2.0)

	# Floor in perspective, so depth reads: rows get wider toward the viewer.
	_ink.poly(PackedVector2Array([Vector2(-120, top), Vector2(1400, top), Vector2(1400, 800),
		Vector2(-120, 800)]), Color("8fa874"), 2.4)
	var vanish := Vector2(640, top - 260)
	for i in range(-8, 9):
		var bottom := Vector2(640 + i * 190.0, 760)
		var t := (top - vanish.y) / (bottom.y - vanish.y)
		draw_line(vanish.lerp(bottom, t), bottom, Color("7d9763"), 1.5, true)
	var row_y := top
	var gap := 12.0
	while row_y < 760:
		draw_line(Vector2(-120, row_y), Vector2(1400, row_y), Color("7d9763"), 1.5, true)
		row_y += gap
		gap *= 1.35
	_draw_post(ArenaSim.ARENA_MIN - 50, KnightView.PALETTE[0])
	_draw_post(ArenaSim.ARENA_MAX + 50, KnightView.PALETTE[1])


func _draw_castle(base: Vector2) -> void:
	var stone := Color("a6b28e")
	_ink.poly(PackedVector2Array([base, base + Vector2(140, 0), base + Vector2(140, -40),
		base + Vector2(0, -40)]), stone, 2.0)
	for tx: float in [-10.0, 120.0]:
		_ink.poly(PackedVector2Array([base + Vector2(tx, 0), base + Vector2(tx + 30, 0),
			base + Vector2(tx + 30, -75), base + Vector2(tx, -75)]), stone, 2.0)
		_ink.poly(PackedVector2Array([base + Vector2(tx - 4, -75), base + Vector2(tx + 34, -75),
			base + Vector2(tx + 15, -100)]), Color("8e3b3e"), 2.0)


func _draw_post(x: float, banner: Color) -> void:
	var g := ArenaSim.FLOOR_TOP_Y + 6.0
	_ink.poly(PackedVector2Array([Vector2(x - 6, g), Vector2(x + 6, g), Vector2(x + 5, g - 190),
		Vector2(x, g - 200), Vector2(x - 5, g - 190)]), Color("8a5a2b"))
	_ink.poly(PackedVector2Array([Vector2(x + 5, g - 185), Vector2(x + 50, g - 180), Vector2(x + 41, g - 160),
		Vector2(x + 52, g - 140), Vector2(x + 5, g - 144)]), banner)

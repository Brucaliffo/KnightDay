extends Node2D
## Air of the arena: mist on the floor, dust in the light, fireflies, falling leaves or snow,
## embers and bats, chosen by the zone the fight is in. Client-only decoration, drawn behind the
## knights (game.gd puts it between the painting and the fighters), so it never hides them.
## Same idea as the floating bits on the map (world_view.gd AIR_BITS), at arena scale.

## Where each kind of bit lives on the 1280x720 stage.
const SKY := Rect2(-120, 40, 1520, 340)        # the vault or the sky, above the fighters' heads
const AIR := Rect2(-120, 100, 1520, 520)       # the whole room
const FLOOR := Rect2(-160, 450, 1600, 200)     # the walkable floor, back to front
const LOW := Rect2(-60, 360, 1400, 260)        # just above the floor, where fireflies hover

## A layer: shape (texture), where it is born, how many, how long they live, colour, size in px
## [min, max], drift (px/s), fall (gravity, px/s²), spin (deg/s), curl (tangential pull, px/s²),
## add (glowing, additive), blink (flicker while alive).
const LAYERS := {
	"foresta": [
		{"shape": "mist", "area": FLOOR, "amount": 15, "life": 16.0, "color": Color(0.92, 0.86, 0.72, 0.38), "size": [240.0, 420.0], "drift": Vector2(9, 0)},
		{"shape": "glow", "area": AIR, "amount": 44, "life": 8.0, "color": Color(1.0, 0.86, 0.55, 1.00), "size": [6.0, 12.0], "drift": Vector2(5, -4), "curl": 6.0, "add": true},
		{"shape": "leaf", "area": SKY, "amount": 14, "life": 11.0, "color": Color(0.62, 0.38, 0.16, 1.00), "size": [11.0, 17.0], "drift": Vector2(16, 0), "fall": 9.0, "spin": 110.0},
		{"shape": "glow", "area": LOW, "amount": 16, "life": 6.0, "color": Color(0.95, 1.0, 0.5, 1.00), "size": [13.5, 22.5], "drift": Vector2(4, -2), "curl": 22.0, "add": true, "blink": true},
	],
	"palude": [
		{"shape": "mist", "area": FLOOR, "amount": 22, "life": 18.0, "color": Color(0.72, 0.84, 0.7, 0.46), "size": [280.0, 480.0], "drift": Vector2(7, 0)},
		{"shape": "dot", "area": AIR, "amount": 26, "life": 9.0, "color": Color(0.78, 0.92, 0.6, 0.75), "size": [4.5, 9.0], "drift": Vector2(3, -6), "curl": 5.0},
		{"shape": "glow", "area": LOW, "amount": 28, "life": 6.0, "color": Color(0.7, 1.0, 0.45, 1.00), "size": [13.5, 22.5], "drift": Vector2(3, -2), "curl": 26.0, "add": true, "blink": true},
		{"shape": "bat", "area": SKY, "amount": 5, "life": 7.0, "color": Color(0.08, 0.07, 0.09, 1.00), "size": [26.0, 36.0], "drift": Vector2(150, -10)},
	],
	"rovine": [
		{"shape": "mist", "area": FLOOR, "amount": 13, "life": 16.0, "color": Color(0.85, 0.75, 0.62, 0.28), "size": [240.0, 400.0], "drift": Vector2(6, 0)},
		{"shape": "glow", "area": AIR, "amount": 54, "life": 9.0, "color": Color(1.0, 0.82, 0.55, 0.94), "size": [5.2, 10.5], "drift": Vector2(4, -3), "curl": 5.0, "add": true},
		{"shape": "glow", "area": LOW, "amount": 20, "life": 4.0, "color": Color(1.0, 0.55, 0.2, 1.00), "size": [7.5, 13.5], "drift": Vector2(6, -38), "fall": -6.0, "curl": 14.0, "add": true, "blink": true},
		{"shape": "bat", "area": SKY, "amount": 7, "life": 7.0, "color": Color(0.07, 0.06, 0.08, 1.00), "size": [24.0, 34.0], "drift": Vector2(170, -8)},
	],
	"monti": [
		{"shape": "mist", "area": FLOOR, "amount": 18, "life": 16.0, "color": Color(0.82, 0.9, 1.0, 0.42), "size": [260.0, 440.0], "drift": Vector2(14, 0)},
		{"shape": "dot", "area": Rect2(-200, -60, 1600, 600), "amount": 80, "life": 9.0, "color": Color(0.96, 0.98, 1.0, 1.00), "size": [4.5, 10.5], "drift": Vector2(28, 0), "fall": 22.0, "spin": 0.0},
		{"shape": "glow", "area": AIR, "amount": 22, "life": 5.0, "color": Color(0.7, 0.88, 1.0, 1.00), "size": [7.5, 13.5], "drift": Vector2(2, -1), "add": true, "blink": true},
	],
}

## Fog in the forest lies on the ground: a bank behind the fighters' feet and a thinner one in
## front of them (game.gd adds the front one over the knights).
const GROUND_MIST_BACK := {"shape": "mist", "area": Rect2(-200, 440, 1700, 190), "amount": 34, "life": 18.0, "color": Color(0.88, 0.9, 0.88, 0.55), "size": [320.0, 620.0], "drift": Vector2(9, 0), "spread": 8.0}
const GROUND_MIST_FRONT := {"shape": "mist", "area": Rect2(-200, 610, 1700, 110), "amount": 18, "life": 18.0, "color": Color(0.88, 0.9, 0.88, 0.32), "size": [360.0, 660.0], "drift": Vector2(-7, 0), "spread": 8.0}
## Inside a lair nothing falls from the sky: only what hangs in the air.
const WEATHER_INDOOR := {"foresta": [GROUND_MIST_BACK]}
const WEATHER_FRONT := {"foresta": [GROUND_MIST_FRONT]}

## Foul weather (docs/design/clima.md) over a duel fought outdoors in its land: more of the same
## keys, plus "spread" (degrees) and "align" (turned along their flight, like rain).
const WEATHER := {
	"palude": [
		{"shape": "streak", "area": Rect2(-260, -120, 1800, 640), "amount": 300, "life": 0.9, "color": Color(0.8, 0.86, 0.95, 0.5), "size": [24.0, 38.0], "drift": Vector2(-90, 760), "fall": 900.0, "spread": 4.0, "align": true},
		{"shape": "mist", "area": FLOOR, "amount": 14, "life": 12.0, "color": Color(0.55, 0.6, 0.66, 0.4), "size": [300.0, 520.0], "drift": Vector2(-10, 0)},
	],
	"rovine": [
		{"shape": "dot", "area": Rect2(-700, 60, 1400, 620), "amount": 320, "life": 2.6, "color": Color(0.86, 0.7, 0.46, 0.75), "size": [3.0, 7.5], "drift": Vector2(640, 30), "spread": 8.0},
		{"shape": "mist", "area": Rect2(-500, 160, 1900, 520), "amount": 26, "life": 6.0, "color": Color(0.82, 0.64, 0.42, 0.42), "size": [320.0, 560.0], "drift": Vector2(260, 0), "spread": 6.0},
	],
	"foresta": [GROUND_MIST_BACK],
	"monti": [
		{"shape": "dot", "area": Rect2(-400, -80, 1800, 640), "amount": 300, "life": 6.0, "color": Color(0.97, 0.98, 1.0, 1.0), "size": [5.0, 12.0], "drift": Vector2(150, 40), "fall": 60.0, "spread": 20.0},
	],
}

var zone: String = "foresta"


## Painted place ("tana_palude/2", "rovine", "caverna"...) -> the zone whose air it gets.
static func zone_of(location: String) -> String:
	var loc := location.get_slice("/", 0).trim_prefix("tana_")
	match loc:
		"palude", "rovine", "foresta", "monti":
			return loc
		"caverna":
			return "rovine"
		"osservatorio":
			return "monti"
	return "foresta"


## foul: the land under foul weather now ("" if none). Its weather blows here too if this place
## is in that land: all of it under the open sky, inside a lair only what hangs in the air.
## front: this one goes over the knights (game.gd), with only the weather's front layers.
func setup(location: String, foul: String = "", front := false) -> void:
	zone = zone_of(location)
	var where := weather_here(location, foul)
	var sets: Array = [] if front else [LAYERS[zone]]
	if where == "out":
		sets.append((WEATHER_FRONT if front else WEATHER).get(zone, []))
	elif where == "in":
		sets.append(WEATHER_FRONT.get(zone, []) if front else WEATHER_INDOOR.get(zone, []))
	for layers: Array in sets:
		for cfg: Dictionary in layers:
			add_child(_make_layer(cfg))


## Is this painted place under the foul weather of `foul`: "out" (its open sky), "in" (one of its
## lairs) or "" (another land, the Observatory, a clear sky).
static func weather_here(location: String, foul: String) -> String:
	if foul.is_empty():
		return ""
	var base := location.get_slice("/", 0)
	if base == foul:
		return "out"
	return "in" if base == "tana_" + foul else ""


static func _make_layer(cfg: Dictionary) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var area: Rect2 = cfg["area"]
	var shape := str(cfg["shape"])
	var tex := _texture(shape)
	var tex_w := float(tex.get_width()) / (2.0 if shape == "bat" else 1.0)
	p.position = area.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size * 0.5
	p.amount = int(cfg["amount"])
	p.lifetime = float(cfg["life"])
	p.preprocess = float(cfg["life"])   # already full when the fight opens
	p.randomness = 0.5
	p.texture = tex
	var drift: Vector2 = cfg["drift"]
	p.direction = drift.normalized() if drift.length() > 0.0 else Vector2.RIGHT
	p.spread = float(cfg.get("spread", 12.0 if shape == "bat" else 40.0))
	if bool(cfg.get("align", false)):
		p.particle_flag_align_y = true
	p.initial_velocity_min = drift.length() * 0.5
	p.initial_velocity_max = drift.length() * 1.3
	p.gravity = Vector2(0, float(cfg.get("fall", 0.0)))
	var curl := float(cfg.get("curl", 0.0))
	p.tangential_accel_min = -curl
	p.tangential_accel_max = curl
	var spin := float(cfg.get("spin", 0.0))
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	if spin > 0.0:
		p.angle_max = 360.0
	var sz: Array = cfg["size"]
	p.scale_amount_min = float(sz[0]) / tex_w
	p.scale_amount_max = float(sz[1]) / tex_w
	p.color_ramp = _ramp(cfg["color"], bool(cfg.get("blink", false)))
	var mat := CanvasItemMaterial.new()
	if bool(cfg.get("add", false)):
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if shape == "bat":
		# Two frames, wings up and down, flapping several times a second.
		mat.particles_animation = true
		mat.particles_anim_h_frames = 2
		mat.particles_anim_v_frames = 1
		mat.particles_anim_loop = true
		p.anim_speed_min = float(cfg["life"]) * 5.0
		p.anim_speed_max = float(cfg["life"]) * 7.0
		p.anim_offset_max = 1.0
	p.material = mat
	return p


## Fades in and out over a particle's life; a blinking one flickers on and off in between.
static func _ramp(col: Color, blink: bool) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	if blink:
		for pt: Array in [[0.12, 1.0], [0.28, 0.15], [0.42, 1.0], [0.6, 0.3], [0.74, 1.0], [0.88, 0.1]]:
			g.add_point(float(pt[0]), Color(col, col.a * float(pt[1])))
	else:
		g.add_point(0.18, col)
		g.add_point(0.8, col)
	return g


static var _textures: Dictionary = {}


## Small pictures drawn in code: a soft dot, a glowing dot, a leaf, a wide soft puff of mist,
## and a bat in two frames (wings up | wings down).
static func _texture(shape: String) -> Texture2D:
	if _textures.has(shape):
		return _textures[shape]
	var img: Image
	match shape:
		"mist":
			img = Image.create(64, 24, false, Image.FORMAT_RGBA8)
			for y in 24:
				for x in 64:
					var d := Vector2((x - 31.5) / 31.5, (y - 11.5) / 11.5).length()
					img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0.0, 1.0 - d), 1.6)))
		"bat":
			img = Image.create(64, 16, false, Image.FORMAT_RGBA8)
			for frame in 2:
				var ox := frame * 32
				for y in 16:
					for x in 32:
						var px := float(x) - 15.5
						var py := float(y) - 8.0
						var a := 0.0
						if Vector2(px / 3.0, (py - 1.0) / 3.5).length() < 1.0:
							a = 1.0   # body
						var ax := absf(px)
						if ax > 2.0 and ax < 15.0:
							# Wing: a curved edge from the body out to the tip, scalloped below.
							var t := (ax - 2.0) / 13.0
							var top := (-6.0 * t + 1.0) if frame == 0 else (4.0 * t - 1.0)
							var thick := 4.0 * (1.0 - t) + 1.0 - 1.2 * absf(sin(t * PI * 3.0))
							if py >= top and py <= top + thick:
								a = 1.0
						img.set_pixel(ox + x, y, Color(1, 1, 1, a))
		_:
			img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
			for y in 16:
				for x in 16:
					var d := Vector2(x - 7.5, y - 7.5)
					var a := 0.0
					match shape:
						"leaf":
							a = 1.0 - smoothstep(0.75, 1.0, Vector2(d.x / 7.5, d.y / 3.6).length())
						"glow":
							a = pow(maxf(0.0, 1.0 - d.length() / 7.5), 2.2)
						"streak":   # a raindrop: a thin line, along y
							a = (1.0 - smoothstep(0.3, 1.0, absf(d.x) / 1.6)) * (1.0 - smoothstep(0.6, 1.0, absf(d.y) / 7.5))
						_:
							a = 1.0 - smoothstep(0.5, 1.0, d.length() / 7.5)
					img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_textures[shape] = tex
	return tex

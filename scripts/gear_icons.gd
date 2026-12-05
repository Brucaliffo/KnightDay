extends RefCounted
const ResFile = preload("res://scripts/res_file.gd")
## Pictures of the things a knight carries, shared by the shops and the backpack.
## Uses assets/ui/negozio/<item>.png (or arma_<item>.png for weapons) when there is one, and
## draws a plain stand-in otherwise.
## upright: weapons drawn standing (tip up), to fill a 1×3 / 1×4 place in the backpack.

const Ink = preload("res://scripts/ink.gd")
const WEAPONS := ["spada", "ascia", "mazza", "spadone"]
## How wide a weapon picture is across its blade, as a share of its diagonal (to fit it standing).
const WIDE := {"spada": 0.2, "spadone": 0.2, "ascia": 0.5, "mazza": 0.34}
## Turn that stands a weapon picture tip up: most have the handle at the bottom left, the
## greatsword's picture has it at the top right.
const TURN := {"spadone": PI * 0.75}
const UI_ICONS := {"oro": 0, "pozione": 1, "scrigno": 2, "borsa": 3, "palude": 4, "rovine": 5, "foresta": 6, "monti": 7}

static var _cache: Dictionary = {}


static func tex(item: String) -> Texture2D:
	if _cache.has(item):
		return _cache[item]
	var t: Texture2D = null
	var paths := ["res://assets/ui/negozio/%s.png" % item, "res://assets/ui/negozio/arma_%s.png" % item]
	if item == "cura":
		paths = ["res://assets/ui/icona_1.png"]
	if item == "cavallo":
		paths = ["res://assets/ui/negozio/cavallo.png"]
	if UI_ICONS.has(item):
		paths = ["res://assets/ui/icona_%d.png" % UI_ICONS[item]]
	for p: String in paths:
		if ResFile.exists(p):
			t = ImageTexture.create_from_image(ResFile.image(p))
			break
	_cache[item] = t
	return t


## Epic gear ("<piece>_<land>", world_sim.gd EPICS) has its own icon (assets/ui/negozio/<id>.png);
## until it has one it is drawn as the plain piece with an ember glow round it. Rings without an icon
## (world_sim.gd RINGS) are drawn: a gold band, a stone of their colour (an epic one glows too).
const LANDS := ["palude", "rovine", "foresta", "monti"]
const EPIC_RINGS := ["anello_cuore", "anello_fiato", "anello_furia", "anello_drago", "anello_quercia", "anello_lupo"]
const EMBER := Color(1.0, 0.42, 0.12)
const RING_STONE := {"anello_vita": Color("c8343c"), "anello_vigore": Color("3c9a4a"),
	"anello_forza": Color("7a3cc8"), "anello_brace": Color("ff6a1a"),
	"anello_cuore": Color("e0204a"), "anello_fiato": Color("3fd0c0"), "anello_furia": Color("f0c020"),
	"anello_drago": Color("ff3a10"), "anello_quercia": Color("6fae3a"), "anello_lupo": Color("9aa8c0")}


static func _plain_epic(item: String) -> bool:
	return (EPIC_RINGS.has(item) or LANDS.has(item.get_slice("_", 1))) and tex(item) == null


static func draw(c: CanvasItem, item: String, r: Rect2, mod := Color.WHITE, upright := false) -> void:
	if _plain_epic(item):
		var m := r.get_center()
		var u := minf(r.size.x, r.size.y)
		for i in 4:   # the glow behind it
			c.draw_circle(m, u * (0.5 - i * 0.08), Color(EMBER, 0.13 * mod.a))
		if EPIC_RINGS.has(item):
			_ring(c, item, r, mod)
		else:
			draw(c, item.get_slice("_", 0), r, mod, upright)
		c.draw_circle(r.position + Vector2(r.size.x - 9, 9), 5.0, Color(EMBER, mod.a))   # its mark
		c.draw_arc(r.position + Vector2(r.size.x - 9, 9), 6.5, 0.0, TAU, 16, Color(1, 0.85, 0.5, mod.a), 1.5)
		return
	if RING_STONE.has(item) and tex(item) == null:
		_ring(c, item, r, mod)
		return
	var t := tex(item)
	if t != null:
		var kind := item.get_slice("_", 0)   # an epic weapon ("spada_palude") lies like its plain piece
		if upright and WEAPONS.has(kind):
			# The pictures lie on the diagonal (handle bottom left): turn them tip up.
			var diag := Vector2(t.get_size()).length()
			var k := minf(r.size.y * 1.02 / diag, r.size.x * 1.15 / (diag * float(WIDE.get(item, WIDE[kind]))))
			var sz := Vector2(t.get_size()) * k
			c.draw_set_transform(r.get_center(), float(TURN.get(item, TURN.get(kind, -PI * 0.25))), Vector2.ONE)
			c.draw_texture_rect(t, Rect2(-sz * 0.5, sz), false, mod)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var kk := minf(r.size.x / t.get_width(), r.size.y / t.get_height())
		var s := Vector2(t.get_size()) * kk
		c.draw_texture_rect(t, Rect2(r.position + (r.size - s) * 0.5, s), false, mod)
		return
	_stand_in(c, item, r, mod, upright)


static func _stand_in(c: CanvasItem, item: String, r: Rect2, mod: Color, upright: bool) -> void:
	var m := r.get_center()
	var u := minf(r.size.x, r.size.y)
	match item:
		"spada", "spadone":
			var h := (r.size.y if upright else u) * 0.9
			var ang := 0.0 if upright else PI * 0.25
			c.draw_set_transform(m, ang, Vector2.ONE)
			var blade := Color("d6dbe0") * mod
			c.draw_colored_polygon(PackedVector2Array([Vector2(-u * 0.06, -h * 0.1), Vector2(u * 0.06, -h * 0.1),
				Vector2(u * 0.06, -h * 0.42), Vector2(0, -h * 0.5), Vector2(-u * 0.06, -h * 0.42)]), blade)
			c.draw_rect(Rect2(-u * 0.06, -h * 0.1, u * 0.12, h * 0.25), blade.darkened(0.1))
			c.draw_rect(Rect2(-u * 0.26, h * 0.12, u * 0.52, u * 0.07), Color("8a6a3a") * mod)
			c.draw_rect(Rect2(-u * 0.045, h * 0.17, u * 0.09, h * 0.24), Color("5a3a22") * mod)
			c.draw_circle(Vector2(0, h * 0.44), u * 0.07, Color("8a6a3a") * mod)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"scudo", "scudo_ferro":
			var face := (Color("8a5a32") if item == "scudo" else Color("9aa3ab")) * mod
			var rim := (Color("4a4a4e") if item == "scudo" else Color("5c636b")) * mod
			var w := u * 0.4
			var pts := PackedVector2Array([m + Vector2(-w, -w * 1.05), m + Vector2(w, -w * 1.05), m + Vector2(w, w * 0.2),
				m + Vector2(0, w * 1.15), m + Vector2(-w, w * 0.2)])
			c.draw_colored_polygon(pts, rim)
			var inner := PackedVector2Array()
			for p in pts:
				inner.append(m + (p - m) * 0.84)
			c.draw_colored_polygon(inner, face)
			if item == "scudo":
				for x in [-0.4, 0.0, 0.4]:
					c.draw_line(m + Vector2(x * w, -w * 0.9), m + Vector2(x * w, w * 0.5), Color(0, 0, 0, 0.25), 2.0)
			else:
				c.draw_circle(m + Vector2(0, -w * 0.1), w * 0.22, rim.lightened(0.2))
		_:
			c.draw_circle(m, u * 0.3, Color(Ink.PARCHMENT, 0.5 * mod.a))


static func _ring(c: CanvasItem, item: String, r: Rect2, mod: Color) -> void:
	var m := r.get_center()
	var u := minf(r.size.x, r.size.y)
	var band := m + Vector2(0, u * 0.08)
	var w := maxf(2.0, u * 0.09)
	c.draw_arc(band, u * 0.28, 0.0, TAU, 32, Color("5a4214") * mod, w + 3.0)   # the band's dark edge
	c.draw_arc(band, u * 0.28, 0.0, TAU, 32, Color("c99a3a") * mod, w)
	c.draw_arc(band, u * 0.28, PI * 1.05, PI * 1.45, 10, Color("f4dc8a") * mod, w * 0.35)   # a glint
	var gem := m - Vector2(0, u * 0.22)
	c.draw_circle(gem, u * 0.15, Color("3a2a10") * mod)   # the setting
	c.draw_circle(gem, u * 0.12, RING_STONE[item] * mod)
	c.draw_circle(gem - Vector2(u * 0.04, u * 0.04), u * 0.035, Color(1, 1, 1, 0.7 * mod.a))

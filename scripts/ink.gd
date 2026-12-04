extends RefCounted
const ResFile = preload("res://scripts/res_file.gd")
## Hand-drawn drawing helpers: filled shapes with an ink outline and "line boil"
## (vertices jitter slightly a few times per second, like redrawn animation frames).

const INK := Color("3a2f2a")
const PARCHMENT := Color("efe1c2")
const BOIL_FPS := 8.0
const BOIL_PX := 1.7

var canvas: CanvasItem
var seed_offset: int = 0
var boil := true
var _frame: int = 0
var _i: int = 0


func _init(p_canvas: CanvasItem, p_seed: int = 0) -> void:
	canvas = p_canvas
	seed_offset = p_seed


## Call once at the start of each _draw().
func begin() -> void:
	_frame = int(Time.get_ticks_msec() / (1000.0 / BOIL_FPS)) if boil else 0
	_i = 0


func jitter(p: Vector2) -> Vector2:
	_i += 1
	if not boil:
		return p
	var h := hash(Vector3i(_frame, _i, seed_offset))
	return p + Vector2(float(h & 0xff) / 255.0 - 0.5, float((h >> 8) & 0xff) / 255.0 - 0.5) * BOIL_PX


func poly(points: PackedVector2Array, fill: Color, width: float = 2.6) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(jitter(p))
	canvas.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	canvas.draw_polyline(pts, INK, width, true)


func ellipse(center: Vector2, rx: float, ry: float, fill: Color, width: float = 2.6, segments: int = 20) -> void:
	poly(ellipse_points(center, rx, ry, segments), fill, width)


func line(a: Vector2, b: Vector2, color: Color = INK, width: float = 2.6) -> void:
	canvas.draw_line(jitter(a), jitter(b), color, width, true)


func strip(points: PackedVector2Array, color: Color = INK, width: float = 2.6) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(jitter(p))
	canvas.draw_polyline(pts, color, width, true)


static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## A dark fade over the bottom of the screen, from clear at `top` to `alpha` black at `bottom`
## (eased, so it has no hard upper edge). The arena's key hints and the shop's strip sit on it.
static func shade_bottom(c: CanvasItem, top: float, bottom: float, alpha: float, width := 1280.0) -> void:
	var steps := 6
	for i in steps:
		var y0 := lerpf(top, bottom, float(i) / steps)
		var y1 := lerpf(top, bottom, float(i + 1) / steps)
		var a0 := alpha * smoothstep(0.0, 1.0, float(i) / steps)
		var a1 := alpha * smoothstep(0.0, 1.0, float(i + 1) / steps)
		c.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(width, y0), Vector2(width, y1), Vector2(0, y1)]),
			PackedColorArray([Color(0, 0, 0, a0), Color(0, 0, 0, a0), Color(0, 0, 0, a1), Color(0, 0, 0, a1)]))


## Names and labels over the world (the map's places, lairs and knights, the fighters in the arena):
## one look for all of them, the game's font with a dark rim thick enough to read on any ground.
const LABEL_MIN := 17.0   # px on screen: smaller than this a name is no longer read at a glance

static func label(c: CanvasItem, center: Vector2, text: String, size: float, col := PARCHMENT) -> void:
	if text.strip_edges().is_empty() or not is_finite(size) or not center.is_finite():
		return   # nothing to write, or nowhere to write it: the text server refuses both
	var font := ThemeDB.fallback_font
	var s := int(round(maxf(size, LABEL_MIN)))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var p := center - Vector2(w * 0.5, 0)
	c.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(5, s / 3), Color(0.05, 0.04, 0.03, 0.85))
	c.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


## A painted interface picture (assets/ui/) as a nine-patch: scaled to width px, its border
## (left, top, right, bottom, in those px) kept as painted and the middle stretched. null if missing.
static func patch(path: String, width: int, margin: Vector4) -> StyleBoxTexture:
	if not ResFile.exists(path):
		return null
	var img := ResFile.image(path)
	img.resize(width, maxi(1, roundi(img.get_height() * float(width) / img.get_width())), Image.INTERPOLATE_LANCZOS)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	return sb


## The game's second font, for titles and the title screen's entries: Cinzel (assets/fonts/cinzel,
## SIL OFL), Roman capitals as cut in stone. Everything else keeps the default font, easier to read
## small. Falls back to the default font if the file is missing.
const TITLE_FONT := "res://assets/fonts/cinzel/Cinzel.ttf"
static var _title_fonts := {}

static func title_font(weight := 600) -> Font:
	return _font(TITLE_FONT, weight)


## The game's text font: Alegreya (assets/fonts/alegreya, SIL OFL), a book serif with a pen's
## stroke that stays readable small. main.gd makes it the default (ThemeDB.fallback_font) at start,
## so every label, HUD figure and button that does not ask for a font gets it.
const TEXT_FONT := "res://assets/fonts/alegreya/Alegreya.ttf"

static func text_font(weight := 600) -> Font:
	return _font(TEXT_FONT, weight)


static func _font(path: String, weight: int) -> Font:
	var key := "%s:%d" % [path, weight]
	if not _title_fonts.has(key):
		var base := ResFile.font(path)
		if base == null:
			_title_fonts[key] = ThemeDB.fallback_font
		else:
			var v := FontVariation.new()
			v.base_font = base
			var ts := TextServerManager.get_primary_interface()
			v.variation_opentype = {ts.name_to_tag("wght"): weight}
			v.opentype_features = {ts.name_to_tag("lnum"): 1}   # lining figures: a 1 that is not an l
			_title_fonts[key] = v
	return _title_fonts[key]

extends RefCounted
## The cloth ribbon of the HUDs: the end of a fight and the cry after the countdown in the arena
## (hud.gd), the name of the place on a castle or village square (village.gd).

const Ink = preload("res://scripts/ink.gd")
const Lingua = preload("res://scripts/lingua.gd")

## Cloth, trim, lettering.
const CRIMSON := [Color("7a1f1c"), Color("d9b45a"), Color("f3e6c4")]
const CHARCOAL := [Color("2b292d"), Color("8d8780"), Color("cfc7bb")]
const FOREST := [Color("2f4529"), Color("d9b45a"), Color("f3e6c4")]


## A cloth banner hung across the top of the screen: a band with gold (or steel) trim, its ends
## folded back into swallowtails, a title in spaced capitals and an optional line under it.
## open 0..1 unfurls it from the middle; alpha fades it all.
static func draw(ci: CanvasItem, font: Font, at: Vector2, title: String, sub: String, cloth: Array,
		open: float = 1.0, alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	title = Lingua.t(title)   # an Italian key (a place, a hint) in the player's language
	sub = Lingua.t(sub)
	var cloth_c: Color = cloth[0]
	var trim: Color = cloth[1]
	var ink: Color = cloth[2]
	var shade := cloth_c.darkened(0.45)
	var spaced := " ".join(title.split(""))  if title.length() <= 12 else title
	var tsize := 40 if title.length() <= 12 else 34
	var tw := font.get_string_size(spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
	var half := maxf(tw * 0.5 + 70.0, 240.0) * lerpf(0.12, 1.0, open)
	var y := at.y - 12.0 * (1.0 - open)
	var h := 34.0
	var cx := at.x
	var a := alpha * minf(open * 3.0, 1.0)
	# Tails behind the band, with a notch, and the dark fold where they turn under.
	for side: float in [-1.0, 1.0]:
		var x0 := cx + side * (half - 18.0)
		var x1 := cx + side * (half + 46.0)
		var tail := PackedVector2Array([Vector2(x0, y - h + 12), Vector2(x1, y - h + 12),
			Vector2(x1 - side * 20.0, y + 6), Vector2(x1, y + h), Vector2(x0, y + h)])
		ci.draw_colored_polygon(tail, Color(cloth_c.darkened(0.25), a))
		ci.draw_polyline(tail + PackedVector2Array([tail[0]]), Color(trim, a * 0.8), 1.5, true)
		var fold := PackedVector2Array([Vector2(cx + side * half, y + h - 12), Vector2(x0, y + h),
			Vector2(cx + side * half, y + h)])
		ci.draw_colored_polygon(fold, Color(shade, a))
	# The band, a soft shadow under it, the trim and two thin gold lines.
	ci.draw_rect(Rect2(cx - half, y - h + 6, half * 2.0, h * 2.0), Color(0, 0, 0, 0.25 * a))
	var band := Rect2(cx - half, y - h, half * 2.0, h * 2.0)
	ci.draw_rect(band, Color(cloth_c, a))
	ci.draw_rect(Rect2(band.position, Vector2(band.size.x, 10)), Color(cloth_c.lightened(0.12), a))
	ci.draw_rect(band, Color(trim, a), false, 3.0)
	ci.draw_line(band.position + Vector2(8, 7), band.position + Vector2(band.size.x - 8, 7), Color(trim, a * 0.7), 1.2)
	ci.draw_line(band.end - Vector2(band.size.x - 8, 7), band.end - Vector2(8, 7), Color(trim, a * 0.7), 1.2)
	if open < 0.6:
		return
	var ta := a * smoothstep(0.6, 1.0, open)
	var base := y + tsize * 0.34
	ci.draw_string(font, Vector2(cx - tw * 0.5 + 2, base + 2), spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Color(0, 0, 0, 0.5 * ta))
	ci.draw_string(font, Vector2(cx - tw * 0.5, base), spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Color(ink, ta))
	# A small gold lozenge on each side of the title.
	for side: float in [-1.0, 1.0]:
		var d := Vector2(cx + side * (tw * 0.5 + 26.0), y)
		ci.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -7), d + Vector2(7, 0), d + Vector2(0, 7), d + Vector2(-7, 0)]), Color(trim, ta))
	if not sub.is_empty():
		var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var strip := Rect2(cx - sw * 0.5 - 24, y + h + 4, sw + 48, 30)
		ci.draw_rect(strip, Color(Ink.PARCHMENT, 0.9 * ta))
		ci.draw_rect(strip, Color(Ink.INK, ta), false, 1.5)
		ci.draw_string(font, Vector2(strip.position.x, strip.position.y + 22), sub, HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, 20, Color(Ink.INK, ta))

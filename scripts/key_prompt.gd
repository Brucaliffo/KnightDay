extends RefCounted
## What E does here, written under the knight's feet (on the map and in the squares): a medal with
## the key, the action in gold, a line under it, on a soft smoky shade so it reads on any ground.
const Controls = preload("res://scripts/controls.gd")

const GOLD := Color("f2d27a")


## feet: where the knight stands, in the canvas' pixels (1280x720); a: fade-in, 0..1.
## nokey: nothing to press (a notice), so no medal.
static func draw(c: CanvasItem, font: Font, title: String, sub: String, nokey: bool, feet: Vector2, a: float) -> void:
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var r := 0.0 if nokey else 17.0
	var gap := 0.0 if nokey else 10.0
	var w := maxf(r * 2.0 + gap + tw, sw)
	var h := 40.0 if sub.is_empty() else 64.0
	var cx := clampf(feet.x, w * 0.5 + 16.0, 1264.0 - w * 0.5)
	var top := clampf(feet.y + 6.0 * (1.0 - a), 60.0, 690.0 - h)   # rises a little as it appears
	# Smoke behind the words: stacked soft ellipses, darkest in the middle.
	for i in 6:
		var k := 1.0 - i / 6.0
		var e := Vector2(w * 0.5 + 34.0 * k + 10.0, h * 0.5 + 16.0 * k + 4.0)
		c.draw_set_transform(Vector2(cx, top + h * 0.5), 0.0, e / e.y)
		c.draw_circle(Vector2.ZERO, e.y, Color(0, 0, 0, 0.13 * a))
	c.draw_set_transform(Vector2.ZERO)
	var x := cx - (r * 2.0 + gap + tw) * 0.5
	if not nokey:
		medal(c, font, Vector2(x + r, top + 18.0), r, a)
	var tx := x + r * 2.0 + gap
	c.draw_string_outline(font, Vector2(tx, top + 28.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.8 * a))
	c.draw_string(font, Vector2(tx, top + 28.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(GOLD, a))
	if not sub.is_empty():
		c.draw_string_outline(font, Vector2(cx - sw * 0.5, top + 56.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8 * a))
		c.draw_string(font, Vector2(cx - sw * 0.5, top + 56.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.92, 0.82, a))


## The key to press, in a round bronze medal: the keyboard's key, or the pad's button when the pad
## was used last (PlayStation: its drawn symbol; Xbox: its letter).
static func medal(c: CanvasItem, font: Font, at: Vector2, r: float, a: float, action := "interact") -> void:
	c.draw_circle(at, r + 3.0, Color(0.16, 0.11, 0.05, a))
	c.draw_circle(at, r, Color(0.72, 0.57, 0.28, a))
	c.draw_circle(at, r - 4.0, Color(0.18, 0.125, 0.08, a))
	var col := Color(GOLD, a)
	if Controls.pad and Controls.PAD_BUTTONS.has(action):
		var b: int = Controls.PAD_BUTTONS[action]
		if Controls.pad_kind == "ps":
			var s := r * 0.42
			var w := maxf(2.0, r * 0.13)
			match b:
				JOY_BUTTON_A:   # Cross
					c.draw_line(at + Vector2(-s, -s), at + Vector2(s, s), col, w, true)
					c.draw_line(at + Vector2(-s, s), at + Vector2(s, -s), col, w, true)
				JOY_BUTTON_B:   # Circle
					c.draw_arc(at, s, 0.0, TAU, 24, col, w, true)
				JOY_BUTTON_X:   # Square
					c.draw_rect(Rect2(at - Vector2(s, s) * 0.85, Vector2(s, s) * 1.7), col, false, w)
				_:              # Triangle
					var t := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.95, s * 0.7), at + Vector2(-s * 0.95, s * 0.7), at + Vector2(0, -s)])
					c.draw_polyline(t, col, w, true)
			return
		var letter: String = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"}.get(b, "A")
		_centred(c, font, at, letter, int(r * 1.15), col)
		return
	_centred(c, font, at, Controls.key(action), int(r * 1.15), col)


static func _centred(c: CanvasItem, font: Font, at: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(font, at + Vector2(-w * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

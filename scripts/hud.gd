extends Control
const ResFile = preload("res://scripts/res_file.gd")
## HUD drawn by hand: the health and stamina plates (mine left, the other side's right), the "get ready" countdown, a cloth ribbon for the
## round and the end of the fight (high up, above the heads, never over a finisher), control hints.

const Lingua = preload("res://scripts/lingua.gd")
const Controls = preload("res://scripts/controls.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const KnightView = preload("res://scripts/knight_view.gd")
const Ink = preload("res://scripts/ink.gd")
const Ribbon = preload("res://scripts/ribbon.gd")

var frame: Dictionary = {}    # id -> fields Dictionary
var roster: Dictionary = {}   # id -> name
var my_id: int = 0
var banner: String = ""
var lag_ms: int = 0
## Health and stamina bars; off on "difficile", the host's choice (game.gd match_begin).
var bars := true
var pad := false                   # the help line shows the pad's buttons (game.gd sets it)
## Seconds left of the "get ready" countdown; below zero it shows go_text for a moment,
## -INF when there is none.
var countdown: float = -INF
var ready_text: String = "Preparati al tuo destino"
const SCROLL_FILE := "res://assets/ui/cartiglio.png"   # the countdown's parchment
var _scroll: StyleBoxTexture = null
var go_text: String = "Dimostra il tuo valore!"
const GO_TIME := 1.3
## End of the fight: {"win", "title", "sub"}; empty while it goes on.
var _result: Dictionary = {}
var _result_t: float = 0.0

## The bars: a painted iron plate (assets/ui/barra_vita.png, tools/gen_images.py barra_vita), mine
## at the top left, the other side's at the top right, mirrored, one under the other.
## Places in the plate's own pixels.
const PLATE_FILE := "res://assets/ui/barra_vita.png"
const PLATE_W := 310.0            # on screen
const PLATE_HP := Rect2(197, 58, 748, 62)
const PLATE_ST := Rect2(196, 130, 749, 21)
const PLATE_MEDAL := Vector2(96, 100)
const PLATE_MEDAL_R := 66.0
const PLATE_MARGIN := Vector2(16, 10)
const PLATE_ROW := 86.0           # from one plate to the one under it (with its name)
const HP_COLOR := Color("b3302c")
const ST_COLOR := Color("d4a24c")
const TRAIL_HOLD := 0.45          # seconds before the trail starts to drain
const TRAIL_SPEED := 0.6          # of a full bar per second
static var _plate: Texture2D = null
const PORTRAITS := "res://assets/ui/ritratti/"
static var _portraits: Dictionary = {}   # id -> Texture2D, or null when there is none
var _trail: Dictionary = {}       # id -> [ratio shown by the trail, seconds since the blow]

const RIBBON_Y := 150.0           # below the knights' panels, above the tallest monster's head
const UNFURL := 0.45              # seconds for a ribbon to open
## Cloth, gold or steel trim, lettering.
const CLOTH_WIN := Ribbon.CRIMSON
const CLOTH_LOSS := Ribbon.CHARCOAL


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the plates, drawn small


func _process(delta: float) -> void:
	if not _result.is_empty():
		_result_t += delta
	# The pale trail behind a health bar: it waits a moment after a blow, then drains away.
	for id: int in frame:
		var r := _hp_ratio(frame[id])
		var t: Array = _trail.get(id, [r, 0.0])
		if r >= float(t[0]):
			t = [r, 0.0]
		elif float(t[1]) < TRAIL_HOLD:
			t[1] = float(t[1]) + delta
		else:
			t[0] = move_toward(float(t[0]), r, TRAIL_SPEED * delta)
		_trail[id] = t
	queue_redraw()


func show_result(r: Dictionary) -> void:
	_result = r
	_result_t = 0.0


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ids: Array = frame.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(frame[a]["color"]) < int(frame[b]["color"]))

	if bars:
		_draw_plates(font, ids)

	if not banner.is_empty() and _result.is_empty():
		_ribbon(font, tr(banner), "", CLOTH_WIN, 1.0, 1.0)
	_draw_countdown(font)
	if not _result.is_empty():
		var open := smoothstep(0.0, 1.0, _result_t / UNFURL)
		_ribbon(font, str(_result["title"]).to_upper(), str(_result["sub"]),
			CLOTH_WIN if bool(_result["win"]) else CLOTH_LOSS, open, 1.0)

	# No key hints in the arena (the controls are in Options); only a simulated lag is told.
	if lag_ms > 0:
		var lag := tr("Lag simulato: %d ms") % lag_ms
		draw_string_outline(font, Vector2(0, 706), lag, HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, 5, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(0, 706), lag, HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, Color(Ink.PARCHMENT, 0.92))


static func _hp_ratio(f: Dictionary) -> float:
	return clampf(float(f["hp"]) / float(f.get("max_hp", FighterSim.MAX_HP)), 0.0, 1.0)


## Who stands with me (left, me first) and who against (right). Watching without fighting,
## the knights are on the left and the monsters on the right (two knights: the first on the left).
func _sides(ids: Array) -> Array:
	if frame.has(my_id) and str((frame[my_id] as Dictionary).get("kind", "")).is_empty():
		return [[my_id], ids.filter(func(id: int) -> bool: return id != my_id)]
	var knights := ids.filter(func(id: int) -> bool: return str((frame[id] as Dictionary).get("kind", "")).is_empty())
	var monsters := ids.filter(func(id: int) -> bool: return not knights.has(id))
	if monsters.is_empty() and knights.size() > 1:
		return [knights.slice(0, 1), knights.slice(1)]
	return [knights, monsters]


func _draw_plates(font: Font, ids: Array) -> void:
	if _plate == null and ResFile.exists(PLATE_FILE):
		var img := ResFile.image(PLATE_FILE)
		img.generate_mipmaps()   # drawn at about a third of its size
		_plate = ImageTexture.create_from_image(img)
	var sides := _sides(ids)
	for s in 2:
		var row := 0
		for id: int in sides[s]:
			_draw_plate(font, id, s == 1, PLATE_MARGIN.y + row * PLATE_ROW)
			row += 1


## One plate: x mirrored on the right side, so its bars empty toward the middle of the screen.
func _draw_plate(font: Font, id: int, mirror: bool, y: float) -> void:
	var f: Dictionary = frame[id]
	var k := PLATE_W / (float(_plate.get_width()) if _plate != null else 1024.0)
	var origin := Vector2(1280.0 - PLATE_MARGIN.x if mirror else PLATE_MARGIN.x, y)
	var sx := -k if mirror else k
	draw_set_transform(origin, 0.0, Vector2(sx, k))
	var hp := _hp_ratio(f)
	var st := clampf(float(f["stamina"]) / float(f.get("max_stamina", FighterSim.MAX_STAMINA)), 0.0, 1.0)
	var trail := float((_trail.get(id, [hp, 0.0]) as Array)[0])
	if _plate == null:   # not generated yet: a plain dark plate
		draw_rect(Rect2(0, 20, 1000, 170), Color("1d1a18", 0.9))
		draw_circle(PLATE_MEDAL, PLATE_MEDAL_R + 12.0, Color("1d1a18", 0.9))
	else:
		draw_texture(_plate, Vector2.ZERO)
	_fill(PLATE_HP, trail, Color("e8d6b0", 0.55))
	_fill(PLATE_HP, hp, HP_COLOR)
	_fill(PLATE_ST, st, ST_COLOR)
	# The medallion: a knight's colour, a monster's dark blood.
	var monster := not str(f.get("kind", "")).is_empty()
	var col: Color = Color("5a1712") if monster else KnightView.PALETTE[int(f["color"]) % KnightView.PALETTE.size()].darkened(0.25)
	draw_circle(PLATE_MEDAL, PLATE_MEDAL_R, col)
	# The fighter's head (tools/ritratti.py), facing the middle of the screen like its plate.
	var face := _portrait(str(f.get("kind", "")) if monster else "cavaliere")
	if face != null:
		draw_texture_rect(face, Rect2(PLATE_MEDAL - Vector2.ONE * PLATE_MEDAL_R, Vector2.ONE * PLATE_MEDAL_R * 2.0), false)
	draw_circle(PLATE_MEDAL + Vector2(-14, -18), PLATE_MEDAL_R * 0.55, Color(1, 1, 1, 0.06))
	draw_arc(PLATE_MEDAL, PLATE_MEDAL_R, 0.0, TAU, 48, Color("1d1a18"), 5.0, true)
	draw_set_transform(Vector2.ZERO)
	var n := str(roster.get(id, "?"))
	var who := Lingua.fighter(n)
	if id == my_id:
		who += tr(" (tu)")
	var nx := origin.x + sx * PLATE_HP.position.x
	var w := PLATE_HP.size.x * k
	var at := Vector2(nx - w if mirror else nx, y + 202.0 * k + 15.0)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if mirror else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, at, who, align, w, 16, 5, Color("1d1a18", 0.85))
	draw_string(font, at, who, align, w, 16, Ink.PARCHMENT)


static func _portrait(fid: String) -> Texture2D:
	if not _portraits.has(fid):
		var path := PORTRAITS + fid + ".png"
		var tex: Texture2D = null
		if ResFile.exists(path):
			var img := ResFile.image(path)
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
		_portraits[fid] = tex
	return _portraits[fid]


## A bar inside one of the plate's channels (plate pixels): the colour, a lighter top, a dark foot.
func _fill(r: Rect2, ratio: float, color: Color) -> void:
	if ratio <= 0.0:
		return
	var w := r.size.x * ratio
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), color)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y * 0.3)), Color(color.lightened(0.35), 0.55))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.78), Vector2(w, r.size.y * 0.22)), Color(color.darkened(0.4), 0.6))
	draw_rect(Rect2(r.position + Vector2(w - 3.0, 0), Vector2(3.0, r.size.y)), Color(color.lightened(0.5), 0.8))


## The countdown's words with the seconds left in a ring that empties, then the cry on a ribbon.
## Kept above the fighters' heads, so they stay in sight while it counts.
func _draw_countdown(font: Font) -> void:
	if countdown <= -GO_TIME:
		return
	var c := Vector2(640, 178)
	if countdown > 0.0:
		var secs := ceili(countdown)
		var frac := countdown - floorf(countdown)   # 1 -> 0 within each second
		if frac == 0.0:
			frac = 1.0
		var box := Rect2(c.x - 310, c.y - 78, 620, 150)   # clear of the plates at the sides
		if _scroll == null:
			_scroll = Ink.patch(SCROLL_FILE, 900, Vector4(52, 30, 52, 30))
		if _scroll != null:   # a parchment scroll, its rolled ends a little out past the words
			draw_style_box(_scroll, box.grow_individual(12, 30, 12, 4))
		else:
			draw_rect(box, Color(Ink.PARCHMENT, 0.9))
			draw_rect(box, Ink.INK, false, 2.0)
			draw_rect(box.grow(-6), Color(Ink.INK, 0.5), false, 1.0)
		# Words and ring centred in the parchment's ruled frame (which sits a little above the
		# middle of the picture: its bottom curl is deeper than its top).
		draw_string(font, Vector2(box.position.x, c.y - 42), tr(ready_text), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 27, Ink.INK)
		var ring := c + Vector2(0, 1)
		draw_circle(ring, 32.0, Color("3a2f2a", 0.12))
		draw_arc(ring, 32.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color("b3302c"), 5.0, true)
		draw_arc(ring, 32.0, 0.0, TAU, 48, Ink.INK, 1.6, true)
		# Each new second pops in a little bigger, then settles.
		var size := int(36.0 + 10.0 * smoothstep(0.75, 1.0, frac))
		draw_string(font, Vector2(ring.x - 60, ring.y + size * 0.36), str(secs), HORIZONTAL_ALIGNMENT_CENTER, 120, size, Ink.INK)
	else:
		var t := -countdown / GO_TIME          # 0 -> 1
		_ribbon(font, tr(go_text), "", CLOTH_WIN, smoothstep(0.0, 1.0, t * GO_TIME / UNFURL), 1.0 - smoothstep(0.7, 1.0, t))


func _ribbon(font: Font, title: String, sub: String, cloth: Array, open: float, alpha: float) -> void:
	Ribbon.draw(self, font, Vector2(640, RIBBON_Y), title, sub, cloth, open, alpha)

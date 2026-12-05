extends RefCounted
## The board left of the backpack (loot_screen.gd, pack mode): the knight of your house, then how
## he would fight right now (WorldSim.knight_stats: gear, potions drunk, blood bond, weather), one
## medallion per stat with the pictures of what moves it. Hovering a medallion or a picture shows
## a card (draw_card) with the details.

const WorldSim = preload("res://scripts/world_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")
const GearIcons = preload("res://scripts/gear_icons.gd")
const Ink = preload("res://scripts/ink.gd")
const Lingua = preload("res://scripts/lingua.gd")
const ResFile = preload("res://scripts/res_file.gd")

const GOOD := Color("2f6a22")
const BAD := Color("9a2a1a")
const GOOD_LIGHT := Color("9fe08a")   # the same on the dark card
const BAD_LIGHT := Color("ff8f7a")
const GOLD := Color("f2d27a")
const MEDAL := Color(0.09, 0.07, 0.06)
const HOUSE_DIRS := ["malaspina", "de_ferrai", "valdieri", "roccabruna"]   # assets/casate/<dir>/
## Where the knight stands in assets/casate/<dir>/posa.jpg (1920×1080): the part the portrait shows.
const POSE_CROP := Rect2(560, 120, 800, 560)
const PORTRAIT_H := 210.0
const ROW_STEP := 44.0       # one stat; under the portrait 5 fit, more scroll

## The stats, top to bottom: [key in knight_stats, label, value with nothing on, lower is better,
## always shown, how it reads]. The others show only when something moves them.
## "pct": as a share of the normal (151%); "int": a number; "add": a bonus (+25).
const ROWS := [
	["max_hp", "Vita", 100.0, false, true, "int"],
	["power", "Danni", 1.0, false, true, "pct"],
	["cost_mult", "Fatica dei colpi", 1.0, true, false, "pct"],
	["slow", "Tempo dei colpi", 1.0, true, false, "pct"],
	["reach_bonus", "Portata", 0.0, false, false, "add"],
	["max_stamina", "Stamina", 100.0, false, false, "int"],
	["regen", "Ricarica della stamina", 1.0, false, false, "pct"],
	["guard_mult", "Parando perdi stamina", 1.0, true, false, "pct"],
	["guard_break", "Sfondi le parate", 1.0, false, false, "pct"],
	["fire", "Fuoco del drago", 1.0, true, false, "pct"],
]
## Short names of the same things, for the cards ("+10% danni"); "speed" is the pace on the map.
const SHORT := {"hp": "vita", "power": "danni", "cost": "fatica", "slow": "tempo dei colpi",
	"stamina": "stamina", "regen": "ricarica", "guard": "stamina persa parando", "guard_break": "sfonda parate",
	"fire": "fuoco del drago", "speed": "passo", "reach": "portata"}
## Which stat (ROWS) each effect moves.
const STAT_OF := {"hp": "max_hp", "power": "power", "cost": "cost_mult", "slow": "slow", "stamina": "max_stamina",
	"regen": "regen", "guard": "guard_mult", "guard_break": "guard_break", "fire": "fire", "reach": "reach_bonus"}
const LOW_GOOD := ["cost", "slow", "guard", "fire"]

static var _pics: Dictionary = {}   # path -> Texture2D (or null)


## state: {"inv", "buffs", "bond": bool, "home": int, "weather": zone hitting the knight or ""}.
## Draws the portrait; the stats go under it in rows_area(r) (draw_rows, which can scroll).
static func draw(c: Control, font: Font, r: Rect2, state: Dictionary) -> void:
	var x0 := r.position.x + 30.0
	_portrait(c, font, Rect2(x0, r.position.y + 36.0, r.size.x - 60.0, PORTRAIT_H), int(state.get("home", -1)))


## Where the stats go: under the portrait, to the foot of the board.
static func rows_area(r: Rect2) -> Rect2:
	var top := r.position.y + 36.0 + PORTRAIT_H + 10.0
	return Rect2(r.position.x + 24.0, top, r.size.x - 48.0, r.end.y - 40.0 - top)


## The stats shown (ROWS that something moves, and those always shown): [[row, value]].
static func shown_rows(state: Dictionary) -> Array:
	var st := WorldSim.knight_stats(state["inv"], state["buffs"], bool(state["bond"]), WorldSim.WEATHERS.get(state["weather"], {}))
	var rows: Array = []
	for row: Array in ROWS:
		var v := float(st.get(row[0], Monsters.KNIGHT_STAMINA if row[0] == "max_stamina" else row[2]))
		if bool(row[4]) or not is_equal_approx(snappedf(v, 0.01), float(row[2])):
			rows.append([row, v])
	return rows


## How tall the stats are, all of them (more than the area: they scroll).
static func rows_height(state: Dictionary) -> float:
	return shown_rows(state).size() * ROW_STEP


## The stats, one medallion each, from area's top less scroll (c clips to the area). Returns what
## can be hovered, in screen space and only where it shows: [{"rect", "card"}] (cards for draw_card).
static func draw_rows(c: Control, font: Font, area: Rect2, state: Dictionary, scroll: float) -> Array:
	var hot: Array = []
	var sources := _sources(state["inv"], state["buffs"], bool(state["bond"]), int(state.get("home", -1)), state["weather"])
	var x0 := area.position.x + 6.0
	var x1 := area.end.x - 10.0   # room on the right for the scroll bar
	var y := area.position.y + 4.0 - scroll
	var step := ROW_STEP
	for rv: Array in shown_rows(state):
		var row: Array = rv[0]
		var v: float = rv[1]
		var base := float(row[2])
		var col := Ink.INK
		var changed := not is_equal_approx(snappedf(v, 0.01), base)
		if changed:
			col = GOOD if (v < base) == bool(row[3]) else BAD
		var mid := y + step * 0.5
		var rad := 17.0
		var m := Vector2(x0 + rad, mid)
		c.draw_circle(m, rad + 3.0, Color(GOLD, 0.12))
		c.draw_circle(m, rad, MEDAL)
		c.draw_arc(m, rad, 0.0, TAU, 32, GOLD, 2.0, true)
		c.draw_arc(m, rad - 3.5, 0.0, TAU, 32, Color(GOLD, 0.3), 1.0, true)
		_glyph(c, row[0], m, rad - 1.0, GOLD)
		var tx := x0 + rad * 2.0 + 10.0
		var value := _value(v, row)
		var label_t := Lingua.t(row[1])
		c.draw_string(font, Vector2(tx, mid + 2.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, col)
		c.draw_string(font, Vector2(tx, mid + 16.0), label_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Ink.INK, 0.75))
		var text_end := tx + maxf(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x,
			font.get_string_size(label_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 8.0
		# The pictures of what moves it, from the right; fanned (overlapping) where they do not fit.
		var mine: Array = sources.filter(func(s: Dictionary) -> bool: return (s["stats"] as Dictionary).has(row[0]))
		var gap := 27.0
		if mine.size() > 1:
			gap = clampf((x1 - 24.0 - text_end) / float(mine.size() - 1), 10.0, 27.0)
		var lines: Array = []
		var icons: Array = []
		for k in mine.size():
			var s: Dictionary = mine[k]
			lines.append([s["name"] + ": " + str(s["stats"][row[0]][0]), bool(s["stats"][row[0]][1])])
			icons.append([s, Rect2(x1 - 24.0 - gap * (mine.size() - 1 - k), mid - 12.0, 24.0, 24.0)])
		for ic: Array in icons:   # left to right: each over the one before
			var ir: Rect2 = ic[1]
			c.draw_circle(ir.get_center(), 13.0, Color("d9bf8c") if gap < 27.0 else Color(Ink.INK, 0.10))
			if gap < 27.0:
				c.draw_arc(ir.get_center(), 13.0, 0.0, TAU, 24, Color(Ink.INK, 0.35), 1.0, true)
			_icon(c, ic[0], ir)
		var row_rect := Rect2(x0, y, x1 - x0, step)
		var seen := row_rect.intersection(area)
		if seen.size.y > 4.0:
			var left: float = (icons[0][1] as Rect2).position.x if not icons.is_empty() else x1
			var card := {"title": label_t + "  " + value, "lines": lines}
			if lines.is_empty():
				card["text"] = "Normale."
			hot.append({"rect": Rect2(x0, y, left - x0, step).intersection(area), "card": card})
			for k in icons.size():   # the hovered picture: the one on top (to the right) wins
				var ir: Rect2 = icons[k][1]
				var right := (icons[k + 1][1] as Rect2).position.x if k + 1 < icons.size() else ir.end.x
				var s: Dictionary = icons[k][0]
				hot.append({"rect": Rect2(ir.position, Vector2(right - ir.position.x, ir.size.y)).intersection(area),
					"card": {"title": s["name"], "lines": s["chips"]}})
		y += step
	return hot


## The scroll bar on the right of the stats, when they do not all fit.
static func draw_scrollbar(c: Control, area: Rect2, total: float, scroll: float) -> void:
	if total <= area.size.y + 0.5:
		return
	var track := Rect2(area.end.x - 3.0, area.position.y + 4.0, 3.0, area.size.y - 8.0)
	c.draw_rect(track, Color(Ink.INK, 0.15))
	var h := maxf(18.0, track.size.y * area.size.y / total)
	var y := track.position.y + (track.size.y - h) * scroll / (total - area.size.y)
	c.draw_rect(Rect2(track.position.x - 1.0, y, 5.0, h), Color("8a6a3a"))
	c.draw_rect(Rect2(track.position.x - 1.0, y, 5.0, h), Color(GOLD, 0.6), false, 1.0)


## The knight of your house (assets/casate/<house>/posa.jpg), framed, his house's name and crest on it.
static func _portrait(c: Control, font: Font, r: Rect2, home: int) -> void:
	c.draw_rect(r.grow(3.0), Color("2a1f16"))
	var dir: String = HOUSE_DIRS[home] if home >= 0 and home < HOUSE_DIRS.size() else ""
	var pose := _pic("res://assets/casate/%s/posa.jpg" % dir) if dir != "" else null
	if pose != null:
		var crop := POSE_CROP
		var h := crop.size.x * r.size.y / r.size.x   # the crop keeps the portrait's shape, centred on the knight
		crop = Rect2(crop.position.x, crop.get_center().y - h * 0.5, crop.size.x, h)
		c.draw_texture_rect_region(pose, r, crop)
	else:
		c.draw_rect(r, Color("3a2c20"))
	for i in 12:   # darker at the foot, for the name
		var k := float(i) / 12.0
		c.draw_rect(Rect2(r.position.x, r.end.y - 44.0 + k * 44.0, r.size.x, 44.0 / 12.0 + 0.5), Color(0, 0, 0, 0.05 + k * 0.5))
	c.draw_rect(r, Color("8a6a3a"), false, 2.0)
	c.draw_rect(r.grow(-4.0), Color(GOLD, 0.35), false, 1.0)
	if dir == "":
		return
	var title := Lingua.t("Casata %s") % WorldSim.HOUSES[home]
	var at := Vector2(r.position.x + 12.0, r.end.y - 12.0)
	c.draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.8))
	c.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD)
	var crest := _pic("res://assets/casate/%s/stemma.png" % dir)
	if crest != null:
		var ch := 50.0
		var cw := ch * crest.get_width() / crest.get_height()
		c.draw_texture_rect(crest, Rect2(r.end.x - cw - 8.0, r.end.y - ch - 6.0, cw, ch), false)


static func _icon(c: Control, s: Dictionary, r: Rect2) -> void:
	if s.has("crest"):
		var t: Texture2D = s["crest"]
		var w := r.size.y * t.get_width() / t.get_height()
		c.draw_texture_rect(t, Rect2(r.get_center().x - w * 0.5, r.position.y, w, r.size.y), false)
	else:   # what you lack (no shield...) is its picture, faded
		GearIcons.draw(c, s["icon"], r, Color(1, 1, 1, 0.4) if bool(s.get("faded", false)) else Color.WHITE)


static func _value(v: float, row: Array) -> String:
	match row[5]:
		"int": return str(roundi(v))
		"add": return "%+d" % roundi(v)
	return "%d%%" % roundi(v / float(row[2]) * 100.0)


## The gold emblem of each stat inside its medallion (radius R): assets/ui/statistiche/<key>.png
## (tools/gen_images.py icone_statistiche), or a plain drawn one if the picture is missing.
static func _glyph(c: Control, key: String, m: Vector2, R: float, col: Color) -> void:
	var t := _pic("res://assets/ui/statistiche/%s.png" % key)
	if t != null:
		var side := R * 1.35
		var k := side / maxf(t.get_width(), t.get_height())
		var sz := Vector2(t.get_size()) * k
		c.draw_texture_rect(t, Rect2(m - sz * 0.5, sz), false)
		return
	var u := R / 15.0
	match key:
		"max_hp":   # a heart
			c.draw_circle(m + Vector2(-3.4, -2.2) * u, 3.9 * u, col)
			c.draw_circle(m + Vector2(3.4, -2.2) * u, 3.9 * u, col)
			c.draw_colored_polygon(_pts(m, u, [[-7.1, -0.9], [7.1, -0.9], [0, 7.5]]), col)
		"power":   # a sword, tip up
			c.draw_colored_polygon(_pts(m, u, [[-1.4, 3], [1.4, 3], [1.4, -6], [0, -8.5], [-1.4, -6]]), col)
			c.draw_rect(Rect2(m + Vector2(-5, 3) * u, Vector2(10, 1.8) * u), col)
			c.draw_rect(Rect2(m + Vector2(-0.9, 4.8) * u, Vector2(1.8, 3.2) * u), col)
			c.draw_circle(m + Vector2(0, 8.6) * u, 1.4 * u, col)
		"cost_mult":   # a drop of sweat
			c.draw_circle(m + Vector2(0, 2.5) * u, 4.6 * u, col)
			c.draw_colored_polygon(_pts(m, u, [[-4.1, 0.6], [4.1, 0.6], [0, -8]]), col)
		"slow":   # an hourglass
			c.draw_colored_polygon(_pts(m, u, [[-5, -7], [5, -7], [0.8, 0], [5, 7], [-5, 7], [-0.8, 0]]), col)
			c.draw_rect(Rect2(m + Vector2(-6, -8.2) * u, Vector2(12, 1.6) * u), col)
			c.draw_rect(Rect2(m + Vector2(-6, 6.6) * u, Vector2(12, 1.6) * u), col)
		"reach_bonus":   # a spear's head, pointing right
			c.draw_line(m + Vector2(-8, 0) * u, m + Vector2(2, 0) * u, col, 1.8 * u)
			c.draw_colored_polygon(_pts(m, u, [[1, -3.5], [8.5, 0], [1, 3.5]]), col)
		"max_stamina":   # a lightning bolt
			c.draw_colored_polygon(_pts(m, u, [[1.5, -8.5], [-5, 1], [-0.5, 1], [-2, 8.5], [5, -1.5], [0.5, -1.5]]), col)
		"regen":   # an arrow going round
			c.draw_arc(m, 6.0 * u, -PI * 0.15, PI * 1.45, 18, col, 2.0 * u)
			var tip := m + Vector2.from_angle(-PI * 0.15) * 6.0 * u
			c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-3.5, -2.0) * u, tip + Vector2(3.5, -2.0) * u, tip + Vector2(0, 3.5) * u]), col)
		"guard_mult", "guard_break":   # a shield (cracked: breaking guards)
			c.draw_colored_polygon(_pts(m, u, [[-6.5, -7], [6.5, -7], [6.5, 0.5], [0, 8], [-6.5, 0.5]]), col)
			if key == "guard_break":
				c.draw_polyline(_pts(m, u, [[-1, -7], [1.5, -2.5], [-1.5, 1], [1, 7]]), MEDAL, 1.8 * u)
		"fire":   # a flame
			c.draw_colored_polygon(_pts(m, u, [[0, -8.5], [3, -3.5], [5.5, 0], [5, 4.5], [2, 7.5], [-2, 7.5], [-5, 4.5],
				[-5.5, 0], [-2.5, -2], [-1.5, -5]]), col)
			c.draw_colored_polygon(_pts(m, u, [[0.5, -1.5], [2.5, 2.5], [2, 5.5], [-1.5, 5.5], [-2.5, 3]]), MEDAL)


static func _pts(m: Vector2, u: float, xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in xy:
		out.append(m + Vector2(float(p[0]), float(p[1])) * u)
	return out


# --- Cards ---------------------------------------------------------------------------------

## A card by the mouse (or the pad's cursor): a dark leaf with a gold rim; its title, its lines
## ([text, good], green or red), then a plain text and a hint. at: the point it hangs from; it
## goes below and right of it, or the other way where the screen ends.
static func draw_card(c: Control, font: Font, at: Vector2, card: Dictionary, screen: Vector2) -> void:
	var w := 290.0
	var pad := 12.0
	var inner := w - pad * 2.0
	var title := Lingua.t(str(card.get("title", "")))
	var text := Lingua.t(str(card.get("text", "")))
	var hint := Lingua.t(str(card.get("hint", "")))
	var lines: Array = card.get("lines", [])
	var text_h := 0.0
	if text != "":
		text_h = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, inner, 13).y
	var h := pad + (20.0 if title != "" else -4.0) + lines.size() * 18.0
	if text != "":
		h += text_h + 8.0
	if hint != "":
		h += 22.0
	h += pad - 4.0
	var p := at + Vector2(18, 20)
	if p.x + w > screen.x - 8.0:
		p.x = at.x - w - 12.0
	if p.y + h > screen.y - 8.0:
		p.y = at.y - h - 12.0
	p = p.clamp(Vector2(8, 8), screen - Vector2(w + 8.0, h + 8.0))
	var box := Rect2(p, Vector2(w, h))
	c.draw_rect(Rect2(box.position + Vector2(4, 5), box.size), Color(0, 0, 0, 0.35))   # its shadow
	c.draw_rect(box, Color(0.11, 0.085, 0.065, 0.97))
	c.draw_rect(box, Color("8a6a3a"), false, 2.0)
	c.draw_rect(box.grow(-4.0), Color(GOLD, 0.3), false, 1.0)
	var y := p.y + pad - 10.0
	if title != "":
		y += 24.0
		c.draw_string(font, Vector2(p.x + pad, y), title, HORIZONTAL_ALIGNMENT_LEFT, inner, 16, GOLD)
		y += 4.0
	for l: Array in lines:
		y += 18.0
		c.draw_string(font, Vector2(p.x + pad, y), str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, inner, 14, GOOD_LIGHT if bool(l[1]) else BAD_LIGHT)
	if text != "":
		y += 8.0
		c.draw_multiline_string(font, Vector2(p.x + pad, y + 12.0), text, HORIZONTAL_ALIGNMENT_LEFT, inner, 13, -1, Color("d8ccb0"))
		y += text_h
	if hint != "":
		c.draw_string(font, Vector2(p.x + pad, y + 20.0), hint, HORIZONTAL_ALIGNMENT_LEFT, inner, 12, Color("a89c84"))


## What a piece of gear or a potion does, as card lines ([text, good]); [] if it changes nothing.
static func effects_of(item: String) -> Array:
	var out: Array = []
	if item in ["cura", "forza", "vigore"]:
		_add_potions(out, {item: true})
	else:
		_add_gear(out, item)
	return out[0]["chips"] if not out.is_empty() else []


# --- Sources -------------------------------------------------------------------------------

## What moves the stats, in order: what you wear, the potions drunk, the blood bond, the weather.
## Each {"icon" or "crest", "name", "chips": [[text, good]], "stats": {stat: [text, good]}};
## sources that change nothing are left out.
static func _sources(inv: Dictionary, buffs: Dictionary, bond: bool, home: int, wz: String) -> Array:
	var out: Array = []
	for slot: String in ["weapon", "armour", "shield"] + WorldSim.RING_SLOTS:
		_add_gear(out, str(inv.get(slot, "")))
	# What is missing weighs too: no weapon, no shield (WorldSim.BARE_HANDS, NO_SHIELD).
	if not WorldSim.WEAPONS.has(str(inv.get("weapon", ""))):
		var bh: Dictionary = WorldSim.BARE_HANDS
		_add(out, "spada", "A mani nude", {"power": bh["power"], "cost": bh["cost"], "slow": bh["slow"],
			"guard_break": bh["guard_break"]}, {"reach": bh["reach"]})
		out[-1]["faded"] = true
	if not WorldSim.SHIELDS.has(str(inv.get("shield", ""))):
		_add(out, "scudo", "Senza scudo", {"guard": WorldSim.NO_SHIELD["guard"]}, {})
		out[-1]["faded"] = true
	_add_potions(out, buffs)
	if bond:
		_add(out, "", "Legame di Sangue", {"power": WorldSim.BOND_POWER, "hp": WorldSim.BOND_HP,
			"speed": WorldSim.BOND_SPEED}, {})
		var dir: String = HOUSE_DIRS[home] if home >= 0 and home < HOUSE_DIRS.size() else ""
		var t := _pic("res://assets/casate/%s/stemma.png" % dir) if dir != "" else null
		if t != null:
			out[-1]["crest"] = t
		else:
			out[-1]["icon"] = WorldSim.ZONES[home] if home >= 0 and home < WorldSim.ZONES.size() else "scrigno"
	if WorldSim.WEATHERS.has(wz):
		var w: Dictionary = WorldSim.WEATHERS[wz]
		_add(out, wz, str(w["name"]), {"power": w.get("power", 1.0), "slow": w.get("slow", 1.0),
			"regen": w.get("regen", 1.0), "stamina": w.get("stamina", 1.0), "speed": w.get("speed", 1.0)}, {})
	return out


static func _add_gear(out: Array, item: String) -> void:
	if WorldSim.WEAPONS.has(item):
		var wp: Dictionary = WorldSim.WEAPONS[item]
		_add(out, item, _name(item), {"power": wp["power"], "cost": wp["cost"], "slow": wp["slow"],
			"guard_break": wp["guard_break"]}, {"reach": wp["reach"]})
	elif WorldSim.SHIELDS.has(item):
		_add(out, item, _name(item), {"guard": WorldSim.SHIELDS[item]["guard"]}, {})
	elif WorldSim.RINGS.has(item):
		var rg: Dictionary = WorldSim.RINGS[item]
		_add(out, item, _name(item), {"power": rg.get("power", 1.0), "regen": rg.get("regen", 1.0),
			"fire": rg.get("fire", 1.0)}, {"hp": rg.get("hp", 0.0)})
	elif WorldSim.GOODS.has(item) and WorldSim.GOODS[item].has("hp"):   # armour
		var a: Dictionary = WorldSim.GOODS[item]
		_add(out, item, _name(item), {"regen": a.get("regen", 1.0), "fire": a.get("fire", 1.0)}, {"hp": a.get("hp", 0.0)})


static func _add_potions(out: Array, buffs: Dictionary) -> void:
	if bool(buffs.get("cura", false)):
		_add(out, "cura", _name("cura"), {}, {"hp": WorldSim.CURE_HP})
	if bool(buffs.get("forza", false)):
		_add(out, "forza", _name("forza"), {"power": WorldSim.STRENGTH_POWER}, {})
	if bool(buffs.get("vigore", false)):
		_add(out, "vigore", _name("vigore"), {"regen": WorldSim.VIGOUR_REGEN}, {})


## mults: key -> ×value (shown as ±%); adds: key -> +value (life, reach). title: an Italian key.
static func _add(out: Array, icon: String, title: String, mults: Dictionary, adds: Dictionary) -> void:
	var chips: Array = []
	var stats := {}
	for k: String in adds:
		var v := float(adds[k])
		if not is_zero_approx(v):
			chips.append(["%+d %s" % [roundi(v), Lingua.t(SHORT[k])], v > 0.0])
			if STAT_OF.has(k):
				stats[STAT_OF[k]] = ["%+d" % roundi(v), v > 0.0]
	for k: String in mults:
		var pct := roundi((float(mults[k]) - 1.0) * 100.0)
		if pct != 0:
			var good := (pct < 0) == LOW_GOOD.has(k)
			chips.append(["%+d%% %s" % [pct, Lingua.t(SHORT[k])], good])
			if STAT_OF.has(k):
				stats[STAT_OF[k]] = ["%+d%%" % pct, good]
	if not chips.is_empty():
		out.append({"icon": icon, "name": Lingua.t(title), "chips": chips, "stats": stats})


## Gear and potions by their Italian name (a key: Lingua.t translates it where it is shown).
static func _name(item: String) -> String:
	return str(WorldSim.GOODS[item]["name"]) if WorldSim.GOODS.has(item) else item


static func _pic(path: String) -> Texture2D:
	if not _pics.has(path):
		_pics[path] = ImageTexture.create_from_image(ResFile.image(path)) if ResFile.exists(path) else null
	return _pics[path]

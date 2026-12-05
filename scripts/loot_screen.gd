extends CanvasLayer
const Lingua = preload("res://scripts/lingua.gd")
const Controls = preload("res://scripts/controls.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
## The backpack screen, full screen over the map. Two uses:
##
## - "pack" (I / Tab / Back on the map): my things. Drag them around the 4×4 grid, drag a piece
##   of gear onto its worn slot (or click it) to put it on, drag a worn piece into the grid (or
##   click it) to take it off, click a strength / vigour potion to drink it.
## - "loot" (after a won fight): the same backpack on the left, and on the right what the loser
##   carried (or what the lair held), every piece on its own. Click a piece to put it in the
##   first place that fits, or drag it to the place you want. Seals, the chest and the gold go
##   to their own slots. Click it again (or drag it back) to leave it. The purse at the top
##   shows the points used out of the budget.
##
## The backpack (doc in scripts/pack.gd): what I wear (armour, weapon, shield), the four Seals,
## chest / horse / gold (never in the pack), then the pack grid where each thing has its shape.
## Purely a client view: the server checks everything again.

signal confirmed(want: Dictionary)

const WorldSim = preload("res://scripts/world_sim.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const Pack = preload("res://scripts/pack.gd")
const GearIcons = preload("res://scripts/gear_icons.gd")
const Village = preload("res://scripts/village.gd")
const PackBoard = preload("res://scripts/pack_board.gd")
const Ink = preload("res://scripts/ink.gd")

const SCREEN := Vector2(1280, 720)
const BAG_LOOT := Rect2(30, 96, 640, 530)
const BAG_PACK := Rect2(330, 96, 640, 530)
const BOARD := Rect2(12, 96, 310, 530)   # pack mode: your knight and how he would fight now (pack_board.gd)
const PILE := Rect2(690, 96, 560, 530)
const CELL := 62.0                 # a place of the pack grid
const OK_BTN := Rect2(1010, 640, 240, 58)
const DRAG_START := 8.0
const ZONES := ["palude", "rovine", "foresta", "monti"]
const GOLD := Color("f2d27a")
const RED := Color("d9483f")
const GREEN := Color("8fe07a")
const SPECIALS := ["chest", "horse", "gold"]
const SPECIAL_ICON := {"chest": "scrigno", "horse": "cavallo", "gold": "oro"}

var view: Node = null              # world_view.gd (panel style, world for the RPCs)
var mode := ""                     # "", "pack", "loot"
var _canvas: Control
var _offer: Dictionary = {}
var _inv: Dictionary = {}
var _title := ""
var _tokens: Array = []            # loot pieces: {kind: stone|chest|gold|item, item, zone, n, taken, x, y}
var _budget := 100
var _sel := 0
var _mouse := Vector2.ZERO
var _drag: Dictionary = {}         # {src: token|pack|worn|slot, i, slot, item, grab, at, moved}
var _msg := ""
var _msg_t := 0.0
var _flash := 0.0
var _time := 0.0
var _open_t := 0.0
var _until := 0.0
var _enter_held := true
# The pack with a pad (or the keyboard): a cursor on a grid cell or on a worn slot; Square (J) on a
# thing asks what to do with it, Cross (E) says yes, Circle (Esc) no.
# In the order the cursor walks them, left to right: the first ring sits under the armour, the second under the shield.
const WORN := ["armour", "ring", "weapon", "ring2", "shield"]
const BELOW := 40.0   # the Seals and what follows, moved down to make room for the rings
var _pad := false                  # the cursor shows (a direction or Square was pressed; the mouse hides it)
var _cur := Vector2i.ZERO          # grid cell under the cursor...
var _cur_worn := ""                # ...or the worn slot under it
var _ask: Dictionary = {}          # {"text", "method", "args"}: waiting for yes / no
# The pack's right column: the diary of the rumours bought at the taverns, and in a town or a
# castle the merchant's counter, where a thing dragged from the pack is sold (WorldSim.sell).
const DIARY_BTN := Rect2(1050, 22, 210, 50)
## The yes / no question (a potion to drink, a thing to sell...): its box and its two buttons.
const ASK_BOX := Rect2(340, 260, 600, 200)
const ASK_YES := Rect2(440, 386, 180, 52)
const ASK_NO := Rect2(660, 386, 180, 52)
const COUNTER := Rect2(985, 110, 280, 320)
var _diary := false
var _board_hot: Array = []          # what the board can explain under the mouse: [{rect, card}]
var _rows: Control                  # the board's stats, clipped to their area (they scroll)
var _top: Control                   # over everything: the dragged piece, the cursor, the card, the diary
var _scroll := 0.0                  # how far the stats are scrolled (px), going to _scroll_to
var _scroll_to := 0.0
var _heard := 0.0                  # the server's answers (world.log_lines) after this are shown here


func _ready() -> void:
	layer = 20   # over the map HUD
	visible = false
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_screen)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)
	_rows = Control.new()
	_rows.clip_contents = true
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.draw.connect(_draw_rows)
	_canvas.add_child(_rows)
	_top = Control.new()
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	_canvas.add_child(_top)


## Everything is drawn again: the screen, the board's stats, what goes over them.
func _redraw() -> void:
	_canvas.queue_redraw()
	_rows.queue_redraw()
	_top.queue_redraw()


func is_open() -> bool:
	return visible


## The loot choice. offer: the server's loot offer; inv: my inventory.
func open(offer: Dictionary, inv: Dictionary, title: String) -> void:
	mode = "loot"
	_offer = offer
	_inv = inv
	_title = title
	_budget = int(offer.get("budget", WorldSim.LOOT_BUDGET))
	_until = float(offer.get("until", 0.0))
	_tokens = _make_tokens(offer["pile"])
	_start()
	UiSound.play(self, "scrigno" if int((offer["pile"] as Dictionary).get("chest", 0)) > 0 else "prendi")


## My backpack, on the map.
func open_pack(inv: Dictionary) -> void:
	mode = "pack"
	_inv = inv
	_title = "Zaino"
	UiSound.play(self, "zaino")
	_tokens = []
	_start()
	_diary = OS.get_environment("UI_PACK_DIARY") != ""
	_scroll = 0.0
	_scroll_to = float(OS.get_environment("UI_PACK_SCROLL")) if OS.get_environment("UI_PACK_SCROLL") != "" else 0.0   # test: scrolled
	var test_mouse := OS.get_environment("UI_PACK_MOUSE").split(",")   # test: the mouse there (a card shows)
	if test_mouse.size() == 2:
		_mouse = Vector2(float(test_mouse[0]), float(test_mouse[1]))


## The diary opened or closed: a page turns.
func _turn_page(on: bool) -> void:
	if on != _diary:
		UiSound.play(self, "pagina")
	_diary = on


func _start() -> void:
	_sel = 0
	_diary = false
	_heard = view.world._now() if view != null and view.world != null else 0.0
	_ask = {}
	_cur = Vector2i.ZERO
	_cur_worn = ""
	_msg = ""
	_drag = {}
	_open_t = 0.0
	_enter_held = true
	visible = true
	if _canvas != null:
		_redraw()


func close() -> void:
	visible = false
	mode = ""
	_drag = {}


func update_info(inv: Dictionary, until: float) -> void:
	_inv = inv
	_until = until


func _bag() -> Rect2:
	return BAG_LOOT if mode == "loot" else Rect2(BAG_PACK.position + Vector2(_pack_shift(), 0), BAG_PACK.size)


## Out of town (no merchant's counter on the right) the board and the pack stand in the middle.
func _pack_shift() -> float:
	return 0.0 if can_sell() else (SCREEN.x - (BAG_PACK.end.x - BOARD.position.x)) * 0.5 - BOARD.position.x


func _board_rect() -> Rect2:
	return Rect2(BOARD.position + Vector2(_pack_shift(), 0), BOARD.size)


## In a town or a castle the pack can sell (the server checks again).
func can_sell() -> bool:
	if OS.get_environment("UI_TEST") == "zaino":
		return OS.get_environment("UI_PACK_TOWN") != ""
	return mode == "pack" and view != null and view.world != null and (view.world.me as Dictionary).has("shop")


# --- The loot pieces ---------------------------------------------------------------------

static func _make_tokens(pile: Dictionary) -> Array:
	var t: Array = []
	for z: String in pile.get("stones", []):
		t.append({"kind": "stone", "zone": z, "item": "", "n": 1})
	if int(pile.get("chest", 0)) > 0:
		t.append({"kind": "chest", "zone": "", "item": "", "n": 1})
	for g: String in pile.get("gear", []):
		t.append({"kind": "item", "zone": "", "item": g, "n": 1})
	for k: String in ["cura", "forza", "vigore"]:
		for i in int(pile.get(Pack.COUNTER[k], 0)):
			t.append({"kind": "item", "zone": "", "item": k, "n": 1})
	var gold := int(pile.get("gold", 0))
	if gold > 0:
		var heaps := mini(6, ceili(gold / 10.0))
		var size := ceili(float(gold) / heaps)
		while gold > 0:
			var n := mini(size, gold)
			t.append({"kind": "gold", "zone": "", "item": "", "n": n})
			gold -= n
	for x: Dictionary in t:
		x["taken"] = false
		x["x"] = -1
		x["y"] = -1
	return t


static func token_cost(tok: Dictionary) -> int:
	match tok["kind"]:
		"stone": return WorldSim.VALUE["stone"]
		"chest": return WorldSim.VALUE["chest"]
		"gold": return int(tok["n"]) * WorldSim.VALUE["gold"]
	return WorldSim.item_value(tok["item"])


func used() -> int:
	var u := 0
	for t: Dictionary in _tokens:
		if t["taken"]:
			u += token_cost(t)
	return u


## What I chose, in the server's format.
func want() -> Dictionary:
	var w := {"stones": [], "chest": 0, "gold": 0, "items": []}
	for t: Dictionary in _tokens:
		if not t["taken"]:
			continue
		match t["kind"]:
			"stone": (w["stones"] as Array).append(t["zone"])
			"chest": w["chest"] = 1
			"gold": w["gold"] = int(w["gold"]) + int(t["n"])
			"item": (w["items"] as Array).append({"item": t["item"], "x": int(t["x"]), "y": int(t["y"])})
	return w


## What fills the pack grid now: my things (server) and the loot pieces I put there.
## Each entry: {item, x, y, src: "pack"|"token", i}.
func _grid_entries() -> Array:
	var out: Array = []
	var pack: Array = _inv.get("pack", [])
	for i in pack.size():
		out.append({"item": pack[i]["item"], "x": int(pack[i]["x"]), "y": int(pack[i]["y"]), "src": "pack", "i": i})
	for i in _tokens.size():
		var t: Dictionary = _tokens[i]
		if t["taken"] and t["kind"] == "item":
			out.append({"item": t["item"], "x": int(t["x"]), "y": int(t["y"]), "src": "token", "i": i})
	return out


## Does item fit at (x, y), leaving out the thing being moved (src, i)?
func _fits(item: String, x: int, y: int, src := "", i := -1) -> bool:
	var e := _grid_entries()
	var ignore := -1
	for k in e.size():
		if e[k]["src"] == src and int(e[k]["i"]) == i:
			ignore = k
	return Pack.fits(e, item, x, y, ignore)


## Worn gear (slot) dropped at (x, y) where it does not fit: the pack index of the one piece of
## the same kind under it that, taken out, makes room (the two then swap), or -1.
func _swap_with(slot: String, item: String, x: int, y: int) -> int:
	var e := _grid_entries()
	var s := Pack.size_of(item)
	var r := Rect2i(x, y, s.x, s.y)
	var under: Array = []
	for k in e.size():
		var q := Pack.size_of(e[k]["item"])
		if r.intersects(Rect2i(int(e[k]["x"]), int(e[k]["y"]), q.x, q.y)):
			under.append(k)
	if under.size() != 1:
		return -1
	var k: int = under[0]
	if e[k]["src"] != "pack" or WorldSim.gear_slot(e[k]["item"]) != WorldSim.slot_kind(slot) or not Pack.fits(e, item, x, y, k):
		return -1
	return int(e[k]["i"])


func _free_spot(item: String) -> Vector2i:
	return Pack.free_spot(_grid_entries(), item)


## Why this piece cannot be taken ("" when it can).
func _refusal(tok: Dictionary) -> String:
	if tok["kind"] == "stone" and (_inv.get("stones", []) as Array).has(tok["zone"]):
		return Lingua.t("Hai già il %s.") % Lingua.t(WorldSim.seal_name(tok["zone"]))
	if tok["kind"] == "chest" and (int(_inv.get("chest", 0)) > 0 or bool(_offer.get("has_chest", false))):
		return "Hai già uno scrigno."
	var left := _budget - used()
	if tok["kind"] == "gold" and left > 0:
		return ""
	if token_cost(tok) > left:
		return Lingua.t("La borsa è piena: %d punti liberi, ne servono %d.") % [left, token_cost(tok)]
	if tok["kind"] == "item" and _free_spot(tok["item"]).x < 0:
		return Lingua.t("Nello zaino non c'è un posto %d×%d libero.") % [Pack.size_of(tok["item"]).x, Pack.size_of(tok["item"]).y]
	return ""


## Takes a piece: into its slot, or into the pack at `at` (or the first place it fits).
func _take(i: int, at := Vector2i(-1, -1)) -> void:
	var tok: Dictionary = _tokens[i]
	var why := _refusal(tok)
	if why != "":
		_say(why, true)
		return
	if tok["kind"] == "item":
		if at.x >= 0 and not _fits(tok["item"], at.x, at.y):
			_say("Lì non entra.", true)
			return
		if at.x < 0:
			at = _free_spot(tok["item"])
		tok["x"] = at.x
		tok["y"] = at.y
	var left := _budget - used()
	if tok["kind"] == "gold" and int(tok["n"]) > left:   # take what fits, leave the rest as a heap
		var rest := {"kind": "gold", "zone": "", "item": "", "n": int(tok["n"]) - left, "taken": false, "x": -1, "y": -1}
		tok["n"] = left
		_tokens.insert(i + 1, rest)
	tok["taken"] = true
	_say(Lingua.t("Preso: %s") % _token_name(tok), false)


func _put_back(i: int) -> void:
	var tok: Dictionary = _tokens[i]
	tok["taken"] = false
	tok["x"] = -1
	tok["y"] = -1
	if tok["kind"] == "gold":   # two loose heaps become one again
		for j in _tokens.size():
			var o: Dictionary = _tokens[j]
			if j != i and o["kind"] == "gold" and not o["taken"]:
				o["n"] = int(o["n"]) + int(tok["n"])
				_tokens.remove_at(i)
				_sel = clampi(_sel, 0, _tokens.size() - 1)
				break
	_say("Rimesso giù.", false)


func _toggle(i: int) -> void:
	if i < 0 or i >= _tokens.size():
		return
	if _tokens[i]["taken"]:
		_put_back(i)
	else:
		_take(i)


## The last loot piece that went into this slot (Seals, chest, gold), or -1.
func _taken_in(slot: String) -> int:
	for i in range(_tokens.size() - 1, -1, -1):
		var t: Dictionary = _tokens[i]
		if t["taken"] and _slot_of(t) == slot:
			return i
	return -1


static func _slot_of(tok: Dictionary) -> String:
	match tok["kind"]:
		"stone": return tok["zone"]
		"chest": return "chest"
		"gold": return "gold"
	return ""


static func _item_name(item: String) -> String:
	return Lingua.t(str(WorldSim.GOODS[item]["name"])) if WorldSim.GOODS.has(item) else item


static func _token_name(tok: Dictionary) -> String:
	match tok["kind"]:
		"stone": return Lingua.t(WorldSim.seal_name(tok["zone"]))
		"chest": return Lingua.t("Scrigno")
		"gold": return Lingua.t("%d monete") % int(tok["n"])
	return _item_name(tok["item"])


func _say(t: String, bad: bool) -> void:
	_msg = t
	_msg_t = 2.8
	if bad:
		_flash = 0.6


# --- Layout ------------------------------------------------------------------------------

func _worn_rect(slot: String) -> Rect2:
	var b := _bag()
	var x := b.position.x + 42.0
	var y := b.position.y + 70.0
	match slot:
		"armour": return Rect2(x, y + 18, 88, 88)
		"weapon": return Rect2(x + 100, y, 56, 124)
		"shield": return Rect2(x + 168, y + 18, 88, 88)
		"ring": return Rect2(x + 88 - 42, y + 114, 42, 42)   # small, under the armour, on its right
		"ring2": return Rect2(x + 168, y + 114, 42, 42)       # and under the shield, on its left
	return Rect2()


func _seal_rect(i: int) -> Rect2:
	var b := _bag()
	return Rect2(b.position.x + 42.0 + i * 66.0, b.position.y + 228.0 + BELOW, 58, 58)


func _special_rect(i: int) -> Rect2:
	var b := _bag()
	return Rect2(b.position.x + 42.0 + i * 88.0, b.position.y + 324.0 + BELOW, 58, 58)


func _grid_origin() -> Vector2:
	var b := _bag()
	return Vector2(b.position.x + b.size.x - 42.0 - CELL * Pack.W, b.position.y + 84.0)


func _grid_rect() -> Rect2:
	return Rect2(_grid_origin(), Vector2(Pack.W, Pack.H) * CELL)


func _item_rect(item: String, x: int, y: int) -> Rect2:
	var s := Pack.size_of(item)
	return Rect2(_grid_origin() + Vector2(x, y) * CELL, Vector2(s) * CELL)


func _pile_layout() -> Array:   # [cols, cell, step_x, step_y]
	if _tokens.size() <= 15:
		return [5, 76.0, 96.0, 104.0]
	return [6, 62.0, 80.0, 86.0]


func _token_rect(i: int) -> Rect2:
	var L := _pile_layout()
	var cols: int = L[0]
	var x0 := PILE.position.x + (PILE.size.x - (cols - 1) * float(L[2]) - float(L[1])) * 0.5
	return Rect2(x0 + (i % cols) * float(L[2]), PILE.position.y + 96 + (i / cols) * float(L[3]), L[1], L[1])


func _token_at(p: Vector2) -> int:
	if mode != "loot":
		return -1
	for i in _tokens.size():
		if not _tokens[i]["taken"] and _token_rect(i).grow(4).has_point(p):
			return i
	return -1


func _grid_entry_at(p: Vector2) -> Dictionary:
	for e: Dictionary in _grid_entries():
		if _item_rect(e["item"], e["x"], e["y"]).has_point(p):
			return e
	return {}


func _worn_at(p: Vector2) -> String:
	for s: String in WORN:
		if _worn_rect(s).has_point(p):
			return s
	return ""


func _slot_at(p: Vector2) -> String:   # Seals and chest / horse / gold
	for i in 4:
		if _seal_rect(i).has_point(p):
			return ZONES[i]
	for i in SPECIALS.size():
		if _special_rect(i).has_point(p):
			return SPECIALS[i]
	return ""


## Top-left grid place for the thing being dragged, from where the mouse is.
func _drop_cell(d: Dictionary) -> Vector2i:
	var item: String = d.get("item", "")
	var p := _mouse - (d["grab"] as Vector2) - _grid_origin() + Vector2(CELL, CELL) * 0.5
	var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	if item != "":
		var s := Pack.size_of(item)
		c.x = clampi(c.x, 0, Pack.W - s.x)
		c.y = clampi(c.y, 0, Pack.H - s.y)
	return c


# --- Input -------------------------------------------------------------------------------

func _on_gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = (e as InputEventMouseMotion).position
		_pad = false
		if not _drag.is_empty() and _mouse.distance_to(_drag["at"]) > DRAG_START:
			_drag["moved"] = true
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and mode == "pack" \
			and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and PackBoard.rows_area(_board_rect()).has_point((e as InputEventMouseButton).position):
		var down := (e as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN
		_scroll_to = clampf(_scroll_to + (PackBoard.ROW_STEP if down else -PackBoard.ROW_STEP), 0.0, _scroll_max())
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		_mouse = mb.position
		if mb.pressed:
			_press()
			if not _drag.is_empty():
				UiSound.play(self, "prendi")
		else:
			var dropped := not _drag.is_empty() and bool(_drag.get("moved", false))
			_release()
			if dropped:
				UiSound.play(self, "posa")
	_redraw()


func _press() -> void:
	_drag = {}
	if not _ask.is_empty():   # the question first: yes, no, or a click elsewhere is no
		var yes := ASK_YES.has_point(_mouse)
		var ask := _ask
		_ask = {}
		if yes:
			_answer_yes(ask)
		return
	if _diary:
		_turn_page(false)
		return
	if mode == "pack" and DIARY_BTN.has_point(_mouse):
		_turn_page(true)
		return
	if mode == "loot" and OK_BTN.has_point(_mouse):
		_leave()
		return
	var i := _token_at(_mouse)
	if i >= 0:
		_sel = i
		var t: Dictionary = _tokens[i]
		var item: String = t["item"]
		var grab := Vector2(Pack.size_of(item)) * CELL * 0.5 if item != "" else Vector2.ZERO
		_drag = {"src": "token", "i": i, "item": item, "grab": grab, "at": _mouse, "moved": false}
		return
	var g := _grid_entry_at(_mouse)
	if not g.is_empty():
		var r := _item_rect(g["item"], g["x"], g["y"])
		_drag = {"src": g["src"], "i": g["i"], "item": g["item"], "grab": _mouse - r.position, "at": _mouse, "moved": false}
		return
	var w := _worn_at(_mouse)
	if w != "" and mode == "pack" and str(_inv.get(w, "")) != "":
		var item := str(_inv[w])
		_drag = {"src": "worn", "slot": w, "i": -1, "item": item, "grab": Vector2(Pack.size_of(item)) * CELL * 0.5,
			"at": _mouse, "moved": false}
		return
	var s := _slot_at(_mouse)
	if s != "" and mode == "loot" and _taken_in(s) >= 0:
		_drag = {"src": "slot", "slot": s, "i": -1, "item": "", "grab": Vector2.ZERO, "at": _mouse, "moved": false}


func _release() -> void:
	if _drag.is_empty():
		return
	var d := _drag
	_drag = {}
	var moved := bool(d["moved"])
	var on_grid := _grid_rect().has_point(_mouse)
	var on_bag := _bag().has_point(_mouse)
	var on_pile := mode == "loot" and PILE.has_point(_mouse)
	var cell := _drop_cell(d)
	match d["src"]:
		"token":
			var i: int = d["i"]
			var t: Dictionary = _tokens[i]
			if t["taken"]:   # a loot piece already in my grid
				if not moved or on_pile:
					_put_back(i)
				elif on_grid:
					if _fits(t["item"], cell.x, cell.y, "token", i):
						t["x"] = cell.x
						t["y"] = cell.y
					else:
						_say("Lì non entra.", true)
			elif not moved:
				_take(i)
			elif t["kind"] == "item" and on_grid:
				_take(i, cell)
			elif on_bag:
				_take(i)
		"slot":
			var k := _taken_in(d["slot"])
			if k >= 0 and (not moved or on_pile):
				_put_back(k)
		"pack":
			_release_pack(d, moved, on_grid, cell)
		"worn":
			var slot: String = d["slot"]
			if not moved:
				_rpc("pack_unequip", [slot, -1, -1])
			elif on_grid:
				if _fits(d["item"], cell.x, cell.y):
					_rpc("pack_unequip", [slot, cell.x, cell.y])
				elif _swap_with(slot, d["item"], cell.x, cell.y) >= 0:
					_rpc("pack_swap", [slot, _swap_with(slot, d["item"], cell.x, cell.y), cell.x, cell.y])
				else:
					_say("Lì non entra.", true)


func _release_pack(d: Dictionary, moved: bool, on_grid: bool, cell: Vector2i) -> void:
	var i: int = d["i"]
	var item: String = d["item"]
	if not moved:
		if mode != "pack":
			return
		if WorldSim.gear_slot(item) != "":
			_rpc("pack_equip", [i])
		elif WorldSim.POTION_KEY.has(item):   # asked first: a potion drunk by mistake is gone
			_ask = {"text": Lingua.t("Bevi: %s? Vale per il prossimo combattimento.") % _item_name(item).to_lower(),
				"method": "drink_potion", "args": [item]}
		return
	if can_sell() and COUNTER.has_point(_mouse):
		_rpc("pack_sell", [i])
		return
	var w := _worn_at(_mouse)
	if w != "" and mode == "pack":
		if WorldSim.gear_slot(item) == WorldSim.slot_kind(w):
			_rpc("pack_equip_in", [i, w])
		else:
			_say("Non va lì.", true)
		return
	if on_grid:
		if _fits(item, cell.x, cell.y, "pack", i):
			_rpc("pack_move", [i, cell.x, cell.y])
			var pack: Array = _inv.get("pack", [])   # shown at once; the server's state follows
			if i < pack.size():
				pack[i]["x"] = cell.x
				pack[i]["y"] = cell.y
		else:
			_say("Lì non entra.", true)


## Leaving the loot: with nothing taken it asks first.
func _leave() -> void:
	if used() == 0 and _ask.is_empty():
		_ask = {"text": "Vuoi andartene senza prendere niente?", "local": "_leave_now"}
		return
	_leave_now()


func _leave_now() -> void:
	confirmed.emit(want())


## Yes to the question: a call to the server, or (ask["local"]) one of mine.
func _answer_yes(ask: Dictionary) -> void:
	if ask.has("local"):
		call(str(ask["local"]))
	else:
		_rpc(str(ask["method"]), ask["args"])


func _rpc(method: String, args: Array) -> void:
	if view == null or view.world == null or OS.get_environment("UI_TEST") in ["loot", "zaino"]:
		_say("(prova) " + method + " " + str(args), false)
		return
	view.world.callv("rpc_id", [1, method] + args)


func _process(delta: float) -> void:
	if not visible:
		return
	Watchdog.step = "bottino"   # only when shown: hidden, it made every hitch look like the loot's
	_time += delta
	_open_t += delta
	_until = maxf(0.0, _until - delta)
	_msg_t = maxf(0.0, _msg_t - delta)
	_flash = maxf(0.0, _flash - delta)
	if mode == "pack":   # the stats under the portrait: the right stick scrolls them; they glide there
		var stick := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(stick) > 0.25:
			_scroll_to += stick * 360.0 * delta
		_scroll_to = clampf(_scroll_to, 0.0, _scroll_max())
		_scroll = lerpf(_scroll, _scroll_to, minf(1.0, delta * 14.0))
	if mode == "loot" and not _ask.is_empty():   # "leave with nothing?": Enter / E / A yes, Esc / B no
		var go_now := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
		if (go_now and not _enter_held) or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact"):
			var ask := _ask
			_ask = {}
			_answer_yes(ask)
		elif Input.is_action_just_pressed("ui_cancel"):
			_ask = {}
		_enter_held = go_now
		_redraw()
		return
	if mode == "loot" and not _tokens.is_empty():
		var n := _tokens.size()
		var cols: int = _pile_layout()[0]
		if Input.is_action_just_pressed("ui_right"):
			_sel = (_sel + 1) % n
		if Input.is_action_just_pressed("ui_left"):
			_sel = (_sel - 1 + n) % n
		if Input.is_action_just_pressed("ui_down"):
			_sel = mini(_sel + cols, n - 1)
		if Input.is_action_just_pressed("ui_up"):
			_sel = maxi(_sel - cols, 0)
		_sel = clampi(_sel, 0, n - 1)
		if Input.is_action_just_pressed("interact"):
			_toggle(_sel)
	if mode == "loot":
		var go := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
		if go and not _enter_held:
			_leave()
		_enter_held = go
	if mode == "pack" and view != null and view.world != null:   # what the server said (sold, put on...)
		for line: Dictionary in view.world.log_lines:
			if float(line["t"]) > _heard:
				_heard = float(line["t"])
				_say(str(line["text"]), false)
	if mode == "pack" and _open_t > 0.15 and _pack_keys():
		_redraw()
		return
	if mode == "pack" and _open_t > 0.15:
		if _diary:
			if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("inventory") \
					or (InputMap.has_action("diary") and Input.is_action_just_pressed("diary")):
				_turn_page(false)
		elif InputMap.has_action("diary") and Input.is_action_just_pressed("diary"):
			_turn_page(true)
		elif Input.is_action_just_pressed("ui_cancel") or (InputMap.has_action("inventory") and Input.is_action_just_pressed("inventory")):
			close()
	_redraw()


# --- The pack with a pad ------------------------------------------------------------------

## Cursor and questions in the pack. True when it used the press (the pack must not close on it).
func _pack_keys() -> bool:
	if not _ask.is_empty():
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact"):
			var ask := _ask
			_ask = {}
			_answer_yes(ask)
		elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("inventory"):
			_ask = {}
		return true
	var step := Vector2i.ZERO
	for d: Array in [["ui_left", Vector2i.LEFT], ["ui_right", Vector2i.RIGHT], ["ui_up", Vector2i.UP], ["ui_down", Vector2i.DOWN]]:
		if Input.is_action_just_pressed(d[0]):
			step = d[1]
	if step != Vector2i.ZERO:
		if _pad:
			_move_cursor(step)
		_pad = true
		return true
	if _diary:
		return false
	if InputMap.has_action("pack_use") and Input.is_action_just_pressed("pack_use"):
		if _pad:
			_ask_about_cursor()
		_pad = true
		return true
	if InputMap.has_action("pack_sell") and Input.is_action_just_pressed("pack_sell"):
		if not can_sell():
			_say("Si vende solo nei villaggi e nei castelli.", true)
			return true
		var e := _at_cursor() if _pad else {}
		if e.is_empty() or e["src"] != "pack":
			_say("Scegli con le frecce una cosa dello zaino (quello che indossi, toglilo prima).", false)
		else:
			_ask = {"text": Lingua.t("Vendi: %s per %d monete?") % [_item_name(e["item"]).to_lower(), WorldSim.sell_price(e["item"])],
				"method": "pack_sell", "args": [int(e["i"])]}
		_pad = true
		return true
	return false


func _move_cursor(step: Vector2i) -> void:
	if _cur_worn != "" and step.y != 0:   # up / down: between a ring and the piece above it
		var below := {"armour": "ring", "shield": "ring2"}
		if step.y > 0 and below.has(_cur_worn):
			_cur_worn = below[_cur_worn]
		elif step.y < 0 and below.values().has(_cur_worn):
			_cur_worn = below.find_key(_cur_worn)
		return
	if _cur_worn != "":
		var k := WORN.find(_cur_worn) + step.x
		if k >= WORN.size():
			_cur_worn = ""
			_cur = Vector2i(0, clampi(_cur.y, 0, Pack.H - 1))
		else:
			_cur_worn = WORN[clampi(k, 0, WORN.size() - 1)]
		return
	var c := _cur + step
	if c.x < 0:
		_cur_worn = WORN[WORN.size() - 1]
		return
	_cur = Vector2i(clampi(c.x, 0, Pack.W - 1), clampi(c.y, 0, Pack.H - 1))


## What is under the cursor: {"src": "worn", "slot", "item"} or a grid entry, or {}.
func _at_cursor() -> Dictionary:
	if _cur_worn != "":
		var item := str(_inv.get(_cur_worn, ""))
		return {"src": "worn", "slot": _cur_worn, "item": item} if item != "" else {}
	for e: Dictionary in _grid_entries():
		var sz := Pack.size_of(e["item"])
		if Rect2i(int(e["x"]), int(e["y"]), sz.x, sz.y).has_point(_cur):
			return e
	return {}


func _ask_about_cursor() -> void:
	var e := _at_cursor()
	if e.is_empty():
		_say("Qui non c'è niente.", false)
		return
	var item: String = e["item"]
	var name := _item_name(item)
	if e["src"] == "worn":
		_ask = {"text": Lingua.t("Togli: %s? Va nello zaino.") % name.to_lower(), "method": "pack_unequip", "args": [e["slot"], -1, -1]}
	elif e["src"] != "pack":
		_say(Lingua.t("%s: è del bottino, sistemalo prima di partire.") % name, false)
	elif WorldSim.gear_slot(item) != "":
		_ask = {"text": Lingua.t("Indossi: %s?") % name.to_lower(), "method": "pack_equip", "args": [int(e["i"])]}
	elif WorldSim.POTION_KEY.has(item):
		_ask = {"text": Lingua.t("Bevi: %s? Vale per il prossimo combattimento.") % name.to_lower(), "method": "drink_potion", "args": [item]}
	else:
		_say(Lingua.t("%s: non si usa da qui.") % name, false)


func _cursor_rect() -> Rect2:
	if _cur_worn != "":
		return _worn_rect(_cur_worn)
	var e := _at_cursor()
	if not e.is_empty():
		return _item_rect(e["item"], int(e["x"]), int(e["y"]))
	return Rect2(_grid_origin() + Vector2(_cur) * CELL, Vector2(CELL, CELL))


func _draw_pad(c: Control, font: Font) -> void:
	if mode == "pack" and _pad:
		_glow(c, _cursor_rect(), GOLD, 0.75 + 0.2 * sin(_time * 6.0))
	if _ask.is_empty():
		return
	var box := ASK_BOX
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.45))
	_panel(c, box)
	var ask := str(_ask["text"])
	var cut := ask.find("? ")   # the question, then what it means on a smaller line
	_text(c, font, Vector2(box.position.x, box.position.y + 58), ask if cut < 0 else ask.left(cut + 1), 20, Ink.INK, box.size.x)
	if cut >= 0:
		_text(c, font, Vector2(box.position.x, box.position.y + 84), ask.substr(cut + 2), 16, Color(Ink.INK, 0.85), box.size.x)
	for b: Array in [[ASK_YES, "Sì"], [ASK_NO, "No"]]:
		var rect: Rect2 = b[0]
		var hover := rect.has_point(_mouse) and not _pad
		var sb: StyleBox = view._ui.get("button_hover" if hover else "button_normal") if view != null else null
		if sb != null:
			c.draw_style_box(sb, rect)
		else:
			c.draw_rect(rect, Color("8a4a34") if hover else Color("6b3a2a"))
		_text(c, font, Vector2(rect.position.x, rect.position.y + 34), b[1], 20, Color("f3e3c0"), rect.size.x)
	_text(c, font, Vector2(box.position.x, box.position.y + 106), "✕ / E: sì        ● / Esc: no", 14, Color(Ink.INK, 0.7), box.size.x)


# --- Drawing -----------------------------------------------------------------------------

func _draw_screen() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	var bag := _bag()
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.05, 0.04, 0.03, 0.92))
	_panel(c, bag)
	_text(c, font, Vector2(0, 46), _title, 32, GOLD, SCREEN.x)
	if mode == "loot":
		_panel(c, PILE)
		_text(c, font, Vector2(1240, 46), "%ds" % ceili(_until), 22, RED if _until < 6.0 else Color("f3ead2"), 0.0, HORIZONTAL_ALIGNMENT_RIGHT)
		_purse(c, font)
	_draw_bag(c, font)
	if mode == "loot":
		_draw_pile(c, font)
	_draw_info(c, font)
	# Bottom: what happened, the help line, the button.
	var help := "Clic su un pezzo: va nel primo posto libero. Trascinalo per scegliere dove. Ricliccalo per lasciarlo."
	if mode == "pack":
		help = Controls.fill(Lingua.t("Croce / frecce: scegli.   ■ / {pack_use}: bevi, indossa o togli (poi ✕ conferma, ● annulla).   ▲ / ● chiude." if _pad \
			else "Trascina per sistemare. Clic su arma, armatura o scudo: lo indossi o lo togli. Clic su una pozione: chiede conferma e la bevi, vale per il prossimo combattimento.   {inventory} / Esc chiude."))
		_draw_side(c, font)
		_panel(c, _board_rect())
		PackBoard.draw(c, font, _board_rect(), _board_state())
	var x0 := 30.0 if mode == "loot" else 60.0
	if _msg_t > 0.0:
		_text(c, font, Vector2(x0, 668), _msg, 18, RED if _flash > 0.0 else GOLD, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		_text(c, font, Vector2(x0, 668), help, 15, Color("d8ccb0"), 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		if mode == "loot":
			_text(c, font, Vector2(x0, 690), Controls.fill(Lingua.t("Tastiera / pad: frecce per scegliere, {interact} / A per prendere, Invio / Start per partire.")),
				13, Color("a89c84"), 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	if mode == "loot":
		_button(c, font)
	var area := PackBoard.rows_area(_board_rect())
	_rows.visible = mode == "pack"
	_rows.position = area.position
	_rows.size = area.size


## The board's stats in their area (_rows clips them), scrolled by _scroll.
func _draw_rows() -> void:
	_board_hot = []
	if mode != "pack":
		return
	var font := ThemeDB.fallback_font
	var area := PackBoard.rows_area(_board_rect())
	var state := _board_state()
	_rows.draw_set_transform(-area.position)   # PackBoard draws in screen space
	_board_hot = PackBoard.draw_rows(_rows, font, area, state, _scroll)
	PackBoard.draw_scrollbar(_rows, area, PackBoard.rows_height(state) + 8.0, _scroll)
	_rows.draw_set_transform(Vector2.ZERO)


func _draw_top() -> void:
	var c := _top
	var font := ThemeDB.fallback_font
	_draw_dragged(c)
	_draw_pad(c, font)
	if mode == "pack" and _ask.is_empty() and not _diary:
		var card := _hover_card()
		if not card.is_empty():
			PackBoard.draw_card(c, font, card["at"], card, SCREEN)
	if _diary:
		_draw_diary(c, font)


## How far the stats can scroll (0 when they all fit).
func _scroll_max() -> float:
	var area := PackBoard.rows_area(_board_rect())
	return maxf(0.0, PackBoard.rows_height(_board_state()) + 8.0 - area.size.y)


func _draw_bag(c: Control, font: Font) -> void:
	var b := _bag()
	var label := Color(Ink.INK, 0.8)
	_text(c, font, Vector2(b.position.x + 42, b.position.y + 62), "Indossi", 15, label, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	for s: String in WORN:
		var r := _worn_rect(s)
		var item := str(_inv.get(s, ""))
		_slot_bg(c, r, _drag_target_worn(s))
		var lifted: bool = _drag.get("src", "") == "worn" and _drag.get("slot", "") == s and bool(_drag.get("moved", false))
		if item != "" and not lifted:
			GearIcons.draw(c, item, r.grow(-6), Color.WHITE, s == "weapon")
		elif item == "":
			var hint: String = {"armour": "armatura", "weapon": "arma", "shield": "scudo", "ring": "anello", "ring2": "anello"}[s]
			if s == "shield" and WorldSim.two_handed(str(_inv.get("weapon", ""))):
				hint = "2 mani"
			_text(c, font, Vector2(r.position.x, r.get_center().y + 5), hint, 12, Color(1, 1, 1, 0.35), r.size.x)
	_text(c, font, Vector2(b.position.x + 42, b.position.y + 220 + BELOW), "Sigilli", 15, label, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 4:
		var z: String = ZONES[i]
		var r := _seal_rect(i)
		var gain := _taken_in(z) >= 0
		_slot_bg(c, r, false, gain)
		var have := (_inv.get("stones", []) as Array).has(z) or gain
		GearIcons.draw(c, z, r.grow(-5), Color.WHITE if have else Color(0.25, 0.22, 0.2, 0.55))
		if gain:
			_text(c, font, r.position + Vector2(4, 16), "+", 16, GREEN, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	_text(c, font, Vector2(b.position.x + 42, b.position.y + 316 + BELOW), "Scrigno · Cavallo · Oro", 15, label, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	for i in SPECIALS.size():
		var k: String = SPECIALS[i]
		var r := _special_rect(i)
		var gain := 0
		for t: Dictionary in _tokens:
			if t["taken"] and _slot_of(t) == k:
				gain += int(t["n"])
		_slot_bg(c, r, false, gain > 0)
		var have := gain > 0
		match k:
			"chest": have = have or int(_inv.get("chest", 0)) > 0
			"horse": have = bool(_inv.get("horse", false))
			"gold": have = have or int(_inv.get("gold", 0)) > 0
		GearIcons.draw(c, SPECIAL_ICON[k], r.grow(-5), Color.WHITE if have else Color(0.25, 0.22, 0.2, 0.55))
		if k == "gold":
			_text(c, font, Vector2(r.end.x + 6, r.get_center().y + 7), str(int(_inv.get("gold", 0)) + gain), 18, Ink.INK, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		if gain > 0:
			_text(c, font, r.position + Vector2(4, 16), "+%d" % gain if k == "gold" else "+", 15, GREEN, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	# The pack grid.
	var go := _grid_origin()
	_text(c, font, Vector2(go.x, b.position.y + 62), "Zaino", 15, label, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	var used_cells := 0
	for e: Dictionary in _grid_entries():
		used_cells += Pack.size_of(e["item"]).x * Pack.size_of(e["item"]).y
	_text(c, font, Vector2(go.x, b.position.y + 62), Lingua.t("%d / %d posti") % [used_cells, Pack.W * Pack.H], 13, label, CELL * Pack.W, HORIZONTAL_ALIGNMENT_RIGHT)
	if not _slot(c, _grid_rect().grow(10), Color(0.55, 0.5, 0.45)):   # the pack itself: a darker tray
		c.draw_rect(_grid_rect().grow(4), Color("2e241b"))
	for y in Pack.H:
		for x in Pack.W:
			var cell := Rect2(go + Vector2(x, y) * CELL, Vector2(CELL, CELL)).grow(-1)
			if not _slot(c, cell, Color(0.8, 0.76, 0.7)):
				c.draw_rect(cell.grow(-1), Color("4a3a2b"))
	for e: Dictionary in _grid_entries():
		var dragged: bool = not _drag.is_empty() and bool(_drag["moved"]) and _drag["src"] == e["src"] and int(_drag.get("i", -1)) == int(e["i"])
		var r := _item_rect(e["item"], e["x"], e["y"]).grow(-3)
		if dragged:
			c.draw_rect(r, Color(1, 1, 1, 0.08))
			continue
		var new: bool = e["src"] == "token"
		if not _slot(c, r):
			c.draw_rect(r, Color("5a4632"))
			c.draw_rect(r, Color("8a6a3a"), false, 2.0)
		if new:
			_glow(c, r, GOLD, 0.6 + 0.25 * sin(_time * 5.0))
		GearIcons.draw(c, e["item"], r.grow(-3), Color.WHITE, true)
		if new:
			_text(c, font, r.position + Vector2(4, 16), "+", 16, GREEN, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	# Where the dragged thing would land.
	if not _drag.is_empty() and bool(_drag["moved"]) and str(_drag["item"]) != "" and _grid_rect().has_point(_mouse):
		var cell := _drop_cell(_drag)
		var src: String = _drag["src"] if _drag["src"] in ["pack", "token"] else ""
		var ok: bool = _fits(_drag["item"], cell.x, cell.y, src, int(_drag.get("i", -1))) \
			or (_drag["src"] == "worn" and _swap_with(_drag["slot"], _drag["item"], cell.x, cell.y) >= 0)
		var r := _item_rect(_drag["item"], cell.x, cell.y)
		_glow(c, r, GREEN if ok else RED, 0.9)


func _drag_target_worn(slot: String) -> bool:
	if _drag.is_empty() or not bool(_drag["moved"]) or mode != "pack":
		return false
	return _worn_rect(slot).has_point(_mouse) and WorldSim.gear_slot(_drag["item"]) == WorldSim.slot_kind(slot)


func _draw_pile(c: Control, font: Font) -> void:
	var src: Dictionary = _offer.get("source", {})
	_text(c, font, PILE.position + Vector2(0, 70), "Bottino" if src.has("lair") else "Lo zaino del vinto", 24, Ink.INK, PILE.size.x)
	if _tokens.is_empty():
		_text(c, font, PILE.position + Vector2(0, 220), "Non c'è niente da prendere.", 20, Ink.INK, PILE.size.x)
	for i in _tokens.size():
		var t: Dictionary = _tokens[i]
		var r := _token_rect(i)
		var lifted: bool = not _drag.is_empty() and bool(_drag["moved"]) and _drag["src"] == "token" and int(_drag["i"]) == i
		c.draw_set_transform(r.get_center() + Vector2(0, r.size.y * 0.38), 0.0, Vector2(1.0, 0.28))
		c.draw_circle(Vector2.ZERO, r.size.x * 0.5, Color(0, 0, 0, 0.22))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if t["taken"] or lifted:   # an empty place: it went into the backpack
			c.draw_rect(r, Color(Ink.INK, 0.3), false, 2.0)
			_token_icon(c, t, r.grow(-12), Color(0.3, 0.28, 0.25, 0.35))
		else:
			var can := _refusal(t) == ""
			var lift := Vector2(0, -4) if r.has_point(_mouse) else Vector2.ZERO
			_token_icon(c, t, Rect2(r.position + lift, r.size), Color.WHITE if can else Color(0.55, 0.5, 0.45, 0.8))
			_text(c, font, Vector2(r.position.x, r.end.y + 15), Lingua.t("%d p.") % token_cost(t), 13, Ink.INK if can else Color(RED, 0.9), r.size.x)
			if t["kind"] == "gold":
				_text(c, font, r.end - Vector2(2, 6), str(int(t["n"])), 17, Color("fff3c8"), 0.0, HORIZONTAL_ALIGNMENT_RIGHT)
			elif t["kind"] == "item":
				var s := Pack.size_of(t["item"])
				_text(c, font, Vector2(r.position.x + 2, r.position.y + 13), "%d×%d" % [s.x, s.y], 11, Color(Ink.INK, 0.6), 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		if i == _sel:
			_glow(c, r.grow(3), GOLD, 0.6 + 0.3 * sin(_time * 6.0))


func _token_icon(c: Control, t: Dictionary, r: Rect2, mod: Color) -> void:
	match t["kind"]:
		"stone": GearIcons.draw(c, t["zone"], r, mod)
		"chest": GearIcons.draw(c, "scrigno", r, mod)
		"gold": GearIcons.draw(c, "oro", r, mod)
		_: GearIcons.draw(c, t["item"], r, mod)


## What I am worth in the arena, and the thing under the mouse (or the cursor).
func _draw_info(c: Control, font: Font) -> void:
	var b := _bag()
	if mode == "loot":   # the pack has its board on the left (PackBoard) instead
		var st := WorldSim.knight_stats(_inv, {}, false, {})   # what you wear only
		_text(c, font, Vector2(b.position.x + 42, b.position.y + 442),
			Lingua.t("Vita %d   ·   Danni ×%s   ·   Fatica dei colpi ×%s") % [int(st["max_hp"]), _num(float(st["power"])), _num(float(st["cost_mult"]))],
			14, Ink.INK, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		_text(c, font, Vector2(b.position.x + 42, b.position.y + 460),
			Lingua.t("Parando perdi stamina ×%s   ·   Sfondi le parate ×%s") % [_num(float(st["guard_mult"])), _num(float(st["guard_break"]))],
			14, Ink.INK, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		_text(c, font, Vector2(b.position.x + 42, b.position.y + 478),
			Lingua.t("Ricarica della stamina ×%s   ·   Fuoco del drago ×%s") % [_num(float(st["regen"])), _num(float(st["fire"]))],
			14, Ink.INK, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	if mode != "loot":
		return   # the pack explains what is under the mouse in a card (_hover_card)
	# Lingua.t: the plain lines of _hover_info are keys; those built with % are already translated.
	c.draw_multiline_string(font, Vector2(PILE.position.x + 42, PILE.end.y - 70.0), Lingua.t(_hover_info()), HORIZONTAL_ALIGNMENT_LEFT,
		PILE.size.x - 84, 14, 2, Ink.INK)


## What the pack's board needs besides the gear: potions drunk, the blood bond, the weather on me.
## UI_BUFFS=forza,vigore / UI_PACK_BOND=1 / UI_PACK_WEATHER=foresta show them in a test.
func _board_state() -> Dictionary:
	var me: Dictionary = {}
	var bond := false
	if view != null and view.get("world") != null:
		me = view.world.me
		var my: Vector2 = view._my_pos()
		bond = my != Vector2.INF and view._home_land(my)
	var buffs: Dictionary = (me.get("buffs", {}) as Dictionary).duplicate()
	for k: String in OS.get_environment("UI_BUFFS").split(",", false):
		buffs[k] = true
	var w: Dictionary = me.get("weather", {})
	var wz := str(w.get("zone", "")) if bool(w.get("on", false)) and bool(me.get("weather_hits", false)) else ""
	if OS.get_environment("UI_PACK_WEATHER") != "":
		wz = OS.get_environment("UI_PACK_WEATHER")
	if OS.get_environment("UI_PACK_BOND") != "":
		bond = true
	return {"inv": _inv, "buffs": buffs, "bond": bond, "home": int(me.get("home", 0)), "weather": wz}


## The pack's card for what is under the mouse (or the pad's cursor): {"at", "title", "lines",
## "text", "hint"} (PackBoard.draw_card), or {} for nothing.
func _hover_card() -> Dictionary:
	if not _drag.is_empty() and bool(_drag.get("moved", false)):
		return {}
	if _pad:
		var e := _at_cursor()
		if e.is_empty():
			return {}
		var r := _cursor_rect()
		var card := _item_card(e["item"])
		card["hint"] = "■: usalo"
		card["at"] = Vector2(r.end.x - 10.0, r.position.y + 10.0)
		return card
	var at := _mouse
	for h: Dictionary in _board_hot:
		if (h["rect"] as Rect2).has_point(_mouse):
			var card: Dictionary = (h["card"] as Dictionary).duplicate()
			card["at"] = at
			return card
	var g := _grid_entry_at(_mouse)
	var item := str(g.get("item", ""))
	if item == "":
		var w := _worn_at(_mouse)
		item = str(_inv.get(w, "")) if w != "" else ""
	if item != "":
		var card := _item_card(item)
		card["at"] = at
		return card
	var s := _slot_at(_mouse)
	if s == "":
		return {}
	var text := _hover_info()
	return {"at": at, "title": "", "text": text} if text != "" else {}


func _item_card(item: String) -> Dictionary:
	return {"title": _item_name(item), "lines": PackBoard.effects_of(item), "text": str(Village.GOOD_INFO.get(item, ""))}


func _hover_info() -> String:
	if mode == "pack" and _pad:
		var e := _at_cursor()
		if e.is_empty():
			return "Niente." if _cur_worn != "" else "Un posto libero."
		return Lingua.t("%s. %s  -  ■: usalo") % [_item_name(e["item"]), Lingua.t(Village.GOOD_INFO.get(e["item"], ""))]
	var i := _token_at(_mouse)
	if i < 0 and mode == "loot" and _sel < _tokens.size() and not _bag().has_point(_mouse):
		i = _sel
	if i >= 0 and i < _tokens.size():
		var t: Dictionary = _tokens[i]
		var s := Lingua.t("%s: %d punti") % [_token_name(t), token_cost(t)]
		if t["kind"] == "item":
			s += ". " + Lingua.t(str(Village.GOOD_INFO.get(t["item"], "")))
		var why := _refusal(t) if not t["taken"] else ""
		return s + ("  -  " + why if why != "" else "")
	var g := _grid_entry_at(_mouse)
	if not g.is_empty():
		return "%s. %s" % [_item_name(g["item"]), Lingua.t(Village.GOOD_INFO.get(g["item"], ""))]
	var w := _worn_at(_mouse)
	if w != "":
		var item := str(_inv.get(w, ""))
		return "%s. %s" % [_item_name(item), Lingua.t(Village.GOOD_INFO.get(item, ""))] if item != "" else "Niente."
	var s := _slot_at(_mouse)
	if s in ZONES:
		return (Lingua.t("%s: ce l'hai") if (_inv.get("stones", []) as Array).has(s) else Lingua.t("%s: non ce l'hai")) % Lingua.t(WorldSim.seal_name(s))
	match s:
		"chest": return Lingua.t("Scrigno: il bottino che puoi prendere sale da %d a %d punti.") % [WorldSim.LOOT_BUDGET, WorldSim.LOOT_BUDGET + WorldSim.CHEST_BONUS]
		"horse": return "Cavallo: sulla mappa vai quasi il doppio più veloce." if bool(_inv.get("horse", false)) else "Nessun cavallo."
		"gold": return Lingua.t("Monete: %d. Non pesano nello zaino.") % int(_inv.get("gold", 0))
	return ""


## The right column of the pack: the diary button, and the merchant's counter in a town.
func _draw_side(c: Control, font: Font) -> void:
	var hover := DIARY_BTN.has_point(_mouse) and _drag.is_empty()
	var sb: StyleBox = view._ui.get("button_hover" if hover else "button_normal") if view != null else null
	if sb != null:
		c.draw_style_box(sb, DIARY_BTN)
	else:
		c.draw_rect(DIARY_BTN, Color("6b3a2a") if not hover else Color("8a4a34"))
	var n := WorldSim.diary(_rumours(), _inv.get("stones", [])).size()
	_text(c, font, Vector2(DIARY_BTN.position.x, DIARY_BTN.position.y + 33), Lingua.t("Diario (%d)") % n, 19, Color("f3e3c0"), DIARY_BTN.size.x)
	_text(c, font, Vector2(DIARY_BTN.position.x, DIARY_BTN.end.y + 15), "N / Select", 12, Color("a89c84"), DIARY_BTN.size.x)
	if not can_sell():
		return
	var item: String = str(_drag.get("item", "")) if _drag.get("src", "") == "pack" and bool(_drag.get("moved", false)) else ""
	var over := item != "" and COUNTER.has_point(_mouse)
	_panel(c, COUNTER)
	_text(c, font, Vector2(COUNTER.position.x, COUNTER.position.y + 72), "Banco del mercante", 18, Ink.INK, COUNTER.size.x)
	var tray := Rect2(COUNTER.position + Vector2(44, 88), Vector2(COUNTER.size.x - 88, 96))
	_slot_bg(c, tray, over, item != "" and not over)
	GearIcons.draw(c, "oro", Rect2(tray.get_center() - Vector2(28, 28), Vector2(56, 56)), Color(1, 1, 1, 0.9 if over else 0.45))
	var line := "Trascina qui una cosa dello zaino per venderla."
	if item != "":
		line = Lingua.t("%s: %d monete") % [_item_name(item), WorldSim.sell_price(item)]
	elif _pad:
		line = "V / L1 vende quello che hai scelto."
	c.draw_multiline_string(font, Vector2(COUNTER.position.x + 44, tray.end.y + 24), Lingua.t(line), HORIZONTAL_ALIGNMENT_CENTER,
		COUNTER.size.x - 88, 14, 3, Ink.INK)


func _rumours() -> Dictionary:
	if OS.get_environment("UI_PACK_DIARY") != "":   # test: a diary with something in it
		return {"palude": {"level": 1, "half": "ovest", "lair_level": 2, "lair": 3},
			"monti": {"level": 2, "half": "est", "lair_level": 3, "lair": 9}, "rovine": {"level": 3, "half": "est", "lair_level": 2, "lair": 5}}
	if view != null and view.world != null:
		return (view.world.me as Dictionary).get("rumours", {})
	return {}


## The diary: what the innkeepers told about the Seals, one line per Seal.
func _draw_diary(c: Control, font: Font) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.55))
	var box := Rect2(240, 90, 800, 520)
	_panel(c, box)
	_text(c, font, Vector2(box.position.x, box.position.y + 56), "Diario", 30, Ink.INK, box.size.x)
	var lines := WorldSim.diary(_rumours(), _inv.get("stones", []))
	var y := box.position.y + 110
	if lines.is_empty():
		c.draw_multiline_string(font, Vector2(box.position.x + 60, y), Lingua.t("Ancora nessun indizio. Gli osti delle taverne vendono voci sui Sigilli."),
			HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 120, 18, -1, Ink.INK)
	for l: Array in lines:
		var title := Lingua.t(WorldSim.seal_name(str(l[0])))
		_text(c, font, Vector2(box.position.x + 60, y), title, 19, Color("6b2a1c"), 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		c.draw_multiline_string(font, Vector2(box.position.x + 60, y + 26), Lingua.say(l[1]), HORIZONTAL_ALIGNMENT_LEFT,
			box.size.x - 120, 16, -1, Ink.INK)
		y += 96
	_text(c, font, Vector2(box.position.x, box.end.y - 52), "N / Esc / clic: chiudi", 14, Color(Ink.INK, 0.7), box.size.x)


static func _num(v: float) -> String:
	return str(snappedf(v, 0.01)).replace(".", ",")


func _draw_dragged(c: Control) -> void:
	if _drag.is_empty() or not bool(_drag["moved"]):
		return
	var item: String = _drag["item"]
	if item != "":
		var r := Rect2(_mouse - (_drag["grab"] as Vector2), Vector2(Pack.size_of(item)) * CELL)
		GearIcons.draw(c, item, r.grow(-4), Color(1, 1, 1, 0.9), true)
	elif _drag["src"] == "token":
		_token_icon(c, _tokens[int(_drag["i"])], Rect2(_mouse - Vector2(38, 38), Vector2(76, 76)), Color(1, 1, 1, 0.9))


func _slot_bg(c: Control, r: Rect2, target: bool, gain := false) -> void:
	if not _slot(c, r):
		c.draw_rect(r, Color("2e241b"))
		c.draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), Color("4a3a2b"))
		if not gain:
			c.draw_rect(r, Color("8a6a3a"), false, 2.0)
	if gain:
		_glow(c, r, GOLD, 0.6 + 0.3 * sin(_time * 5.0))
	elif target:
		_glow(c, r, GREEN, 0.9)


## A painted slot (assets/ui/casella.png, world_view.gd _ui "slot"), tinted; false if there is none.
func _slot(c: Control, r: Rect2, tint := Color.WHITE) -> bool:
	var sb: StyleBoxTexture = view._ui.get("slot") if view != null else null
	if sb == null:
		return false
	sb.modulate_color = tint
	c.draw_style_box(sb, r)
	sb.modulate_color = Color.WHITE
	return true


## A soft light around a slot instead of a hard outline: the selection, a gain, where a drop lands.
func _glow(c: Control, r: Rect2, col: Color, a: float) -> void:
	for i in 4:
		var g := r.grow(2.0 + i * 2.0)
		c.draw_rect(g, Color(col, a * (0.5 - i * 0.11)), false, 2.0)
	c.draw_rect(r.grow(-4), Color(col, a * 0.12))


func _panel(c: Control, r: Rect2) -> void:
	var sb: StyleBox = view._ui.get("panel") if view != null else null
	if sb != null:
		c.draw_style_box(sb, r)
	else:
		c.draw_rect(r, Color(Ink.PARCHMENT, 0.97))
		c.draw_rect(r, Ink.INK, false, 3.0)


func _purse(c: Control, font: Font) -> void:
	var r := Rect2(440, 62, 400, 22)
	var u := used()
	var k := clampf(float(u) / maxf(1.0, _budget), 0.0, 1.0)
	var sb: StyleBox = view._ui.get("plaque") if view != null else null
	if sb != null:   # a wooden plaque with a brass rim; the points fill it like poured gold
		c.draw_style_box(sb, Rect2(r.position - Vector2(30, 9), r.size + Vector2(60, 18)))
		var fill := Rect2(r.position + Vector2(2, 3), Vector2((r.size.x - 4) * k, r.size.y - 6))
		var col := Color("a8741f") if _flash <= 0.0 else RED.darkened(0.2)   # dark enough for the pale words over it
		c.draw_rect(fill, col)
		c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.35)), Color(col.lightened(0.3), 0.5))
	else:
		c.draw_rect(r.grow(3), Color("2a2018"))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), GOLD.darkened(0.15) if _flash <= 0.0 else RED)
		c.draw_rect(r.grow(3), Color("8a6a3a"), false, 2.0)
	GearIcons.draw(c, "borsa", Rect2(r.position - Vector2(80, 14), Vector2(48, 48)))
	_text(c, font, Vector2(r.position.x, r.position.y + 17), Lingua.t("Borsa: %d / %d punti") % [u, _budget], 15, Color("f3ead2"), r.size.x)


func _button(c: Control, font: Font) -> void:
	var hover := OK_BTN.has_point(_mouse)
	var sb: StyleBox = view._ui.get("button_hover" if hover else "button_normal") if view != null else null
	if sb != null:
		c.draw_style_box(sb, OK_BTN)
	else:
		c.draw_rect(OK_BTN, Color("6b3a2a") if not hover else Color("8a4a34"))
	_text(c, font, Vector2(OK_BTN.position.x, OK_BTN.position.y + 37), "Prendi e vai", 21, Color("f3e3c0"), OK_BTN.size.x)


func _text(c: Control, font: Font, p: Vector2, t: String, size: int, col: Color, width: float,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if width <= 0.0:
		width = -1.0
	t = Lingua.t(t)   # a key drawn as it is; a text built with % is already translated
	if col.get_luminance() > 0.5:
		c.draw_string_outline(font, p, t, align, width, size, 5, Color(0, 0, 0, 0.7))
	c.draw_string(font, p, t, align, width, size, col)

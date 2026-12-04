extends RefCounted
## The backpack: a 4×4 grid where every carried thing takes its shape (an armour or a shield
## 2×2, a sword 1×3, a greatsword 1×4, a potion 1×1). Stored in the inventory as
## inv["pack"] = [{"item", "x", "y"}, ...]. Worn gear (inv["armour"], inv["weapon"],
## inv["shield"]), the four Seals, the chest, the horse and the gold are not in the pack.
## The potion counters inv["potions"] (healing), inv["forza"], inv["vigore"] are kept equal to
## what the pack holds (sync), so the rest of the game can keep reading them.

const W := 4
const H := 4
const SIZE := {
	"cuoio": Vector2i(2, 2), "maglia": Vector2i(2, 2), "piastre": Vector2i(2, 2),
	"scudo": Vector2i(2, 2), "scudo_ferro": Vector2i(2, 2),
	"spada": Vector2i(1, 3), "ascia": Vector2i(1, 3), "mazza": Vector2i(1, 3), "spadone": Vector2i(1, 4),
	"cura": Vector2i(1, 1), "forza": Vector2i(1, 1), "vigore": Vector2i(1, 1),
}
## Epic gear (WorldSim.EPICS, "spada_palude") takes the shape of its plain piece (the name before
## the "_"); rings ("anello_...") are 1×1.
const POTIONS := ["cura", "forza", "vigore"]
const COUNTER := {"cura": "potions", "forza": "forza", "vigore": "vigore"}


static func size_of(item: String) -> Vector2i:
	return SIZE.get(item, SIZE.get(item.get_slice("_", 0), Vector2i(1, 1)))


## Something that goes in the pack.
static func known(item: String) -> bool:
	return SIZE.has(item) or SIZE.has(item.get_slice("_", 0)) or item.begins_with("anello_")


static func items(inv: Dictionary) -> Array:
	if not inv.has("pack"):
		inv["pack"] = []
	return inv["pack"]


## Does `item` fit with its top-left corner at (x, y)? `ignore`: an entry index left out
## (the one being moved).
static func fits(pack: Array, item: String, x: int, y: int, ignore := -1) -> bool:
	var s := size_of(item)
	if x < 0 or y < 0 or x + s.x > W or y + s.y > H:
		return false
	var r := Rect2i(x, y, s.x, s.y)
	for i in pack.size():
		if i == ignore:
			continue
		var e: Dictionary = pack[i]
		if r.intersects(Rect2i(int(e["x"]), int(e["y"]), size_of(e["item"]).x, size_of(e["item"]).y)):
			return false
	return true


## First free place for `item`, row by row (Vector2i(-1, -1) if there is none).
static func free_spot(pack: Array, item: String) -> Vector2i:
	for y in H:
		for x in W:
			if fits(pack, item, x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Puts `item` at (x, y), or anywhere it fits when that place is taken (x < 0: anywhere).
## Returns false when the pack is full for it.
static func add(inv: Dictionary, item: String, x := -1, y := -1) -> bool:
	var pack := items(inv)
	var at := Vector2i(x, y)
	if x < 0 or not fits(pack, item, x, y):
		at = free_spot(pack, item)
	if at.x < 0:
		return false
	pack.append({"item": item, "x": at.x, "y": at.y})
	sync(inv)
	return true


static func count(inv: Dictionary, item: String) -> int:
	var n := 0
	for e: Dictionary in items(inv):
		if e["item"] == item:
			n += 1
	return n


## Takes out up to n of `item` (the last ones put in first). Returns how many.
static func remove(inv: Dictionary, item: String, n := 1) -> int:
	var pack := items(inv)
	var done := 0
	for i in range(pack.size() - 1, -1, -1):
		if done >= n:
			break
		if pack[i]["item"] == item:
			pack.remove_at(i)
			done += 1
	sync(inv)
	return done


## Keeps the potion counters equal to the pack.
static func sync(inv: Dictionary) -> void:
	for p: String in POTIONS:
		inv[COUNTER[p]] = count(inv, p)


## The non-potion things in the pack (what a lair or a loser can give besides potions).
static func gear(inv: Dictionary) -> Array:
	var out: Array = []
	for e: Dictionary in items(inv):
		if not POTIONS.has(e["item"]):
			out.append(e["item"])
	return out

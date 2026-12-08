extends Node2D
## Shafts of sunlight slanting through the trees of an arena painting (arena_air.gd PAINTING, "rays"):
## long soft warm bands, added to what is behind them, each slowly brightening and fading on its own,
## as leaves high up pass in front of the sun. Drawn inside a layer of the painting (arena_view.gd),
## so the nearer trees stand in front of them.

var _rays: Array = []   # [{from, dir, len, width, alpha, speed, phase}]
var _color := Color(1.0, 0.82, 0.55)
var _t := 0.0


## cfg: "from" (Vector2, where the light comes from, on the stage), "angle" (degrees, 0 = to the
## right, 90 = straight down), "count", "length", "width" [min, max], "alpha" [min, max], "color",
## "spread" (px between the shafts along the source).
func setup(cfg: Dictionary, seed_value: int = 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_color = cfg.get("color", _color)
	var dir := Vector2.RIGHT.rotated(deg_to_rad(float(cfg.get("angle", 50.0))))
	var across := Vector2(-dir.y, dir.x)
	var from: Vector2 = cfg.get("from", Vector2(-100, -120))
	var w: Array = cfg.get("width", [40.0, 120.0])
	var al: Array = cfg.get("alpha", [0.05, 0.12])
	for i in int(cfg.get("count", 5)):
		_rays.append({
			"from": from + across * (float(i) * float(cfg.get("spread", 90.0)) + rng.randf_range(-20.0, 20.0)),
			"dir": dir.rotated(deg_to_rad(rng.randf_range(-3.0, 3.0))),
			"len": float(cfg.get("length", 900.0)) * rng.randf_range(0.8, 1.15),
			"width": rng.randf_range(float(w[0]), float(w[1])),
			"alpha": rng.randf_range(float(al[0]), float(al[1])),
			"speed": rng.randf_range(0.12, 0.3),
			"phase": rng.randf_range(0.0, TAU),
		})
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for r: Dictionary in _rays:
		var breathe := 0.55 + 0.45 * sin(_t * float(r["speed"]) + float(r["phase"]))
		var a := float(r["alpha"]) * breathe
		var dir: Vector2 = r["dir"]
		var across := Vector2(-dir.y, dir.x)
		var p0: Vector2 = r["from"]
		var p1: Vector2 = p0 + dir * float(r["len"])
		# Three nested bands, narrower and brighter towards the middle: soft sides with no texture.
		for k in 3:
			var half := float(r["width"]) * (1.0 - 0.3 * k) * 0.5
			var top := Color(_color, a * 0.45)
			var end := Color(_color, 0.0)
			draw_polygon(PackedVector2Array([p0 - across * half, p0 + across * half,
					p1 + across * half * 1.6, p1 - across * half * 1.6]),
				PackedColorArray([top, top, end, end]))

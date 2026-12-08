extends Sprite2D
## A thing hanging from a painting's beam (arena_view.gd, appesi.json): a bundle of herbs, a bone, a
## skull, swinging a little from its knot, each in its own time, with now and then a stronger sway.

var amount := 0.045   # radians at the widest
var _t := 0.0
var _ph := 0.0
var _speed := 1.0


func _ready() -> void:
	_ph = randf() * TAU
	_speed = randf_range(0.8, 1.2)


func _process(delta: float) -> void:
	_t += delta * _speed
	var gust := 0.6 + 0.4 * sin(_t * 0.23 + _ph * 0.5)
	rotation = (sin(_t * 1.3 + _ph) + 0.25 * sin(_t * 3.1 + _ph * 1.7)) * amount * gust

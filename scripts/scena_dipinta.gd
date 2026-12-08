extends Sprite2D
## A short scene painted into the arena (tools/clip_dipinta.py, arena_view.gd PAINTING "scena"): now
## and then its frames play over their spot of the layer (the crocodile slipping into the swamp), then
## it is the still painting again. Its frames start and end on the painting itself, so nothing pops.

var _frames: Array[Texture2D] = []
var _fps := 12.0
var _every := Vector2(25.0, 50.0)
var _wait := 0.0
var _t := -1.0   # playing time; < 0 while waiting

func setup(frames: Array[Texture2D], fps: float, every: Vector2, first: float) -> void:
	_frames = frames
	_fps = fps
	_every = every
	_wait = first
	visible = false


func _process(delta: float) -> void:
	if _frames.is_empty():
		return
	if _t < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_t = 0.0
			visible = true
		else:
			return
	var i := int(_t * _fps)
	if i >= _frames.size():
		_t = -1.0
		visible = false
		_wait = randf_range(_every.x, _every.y)
		return
	texture = _frames[i]
	_t += delta

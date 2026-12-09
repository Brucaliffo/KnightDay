extends Node2D
## A finisher that is one shot with both of them in it (a knight's film when he finishes a knight,
## sprite_knight_view.gd FILM; the "esecuzione" clip of the Melmoide,
## which eats the knight, and of the Annegato, which brings the bell down on their head): while it
## plays, the knight's own sprite is hidden. This node does what the film cannot: puts the
## player's colour on the plume (painted blue in the film) and adds the blood.
##
## "esecuzione/anim.json":
##   blood   [frame, x, y, amount], x and y in stored pixels of that frame
##   prey    [x0, x1, frame a, frame b]: right of x0..x1 is the knight, shaded like his own
##           sprite up to frame a, like the monster from frame b
##   gush    [from frame, to frame, x, y]: it pours all that while
##   remains [x, y, w, h] rects of the last frame that stay on the ground when the monster walks
##           away (the corpse; nothing for a knight who was eaten)
## The server kills at scripts/monsters.gd "exec_hit": the frame where he is gone.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")

const GUSH_EVERY := 0.06

var _by: Node2D
var _victim: Node2D
var _fx: Node2D
var _meta: Dictionary = {}
var _started := false
var _frame := -1.0
var _gush_t := 0.0
var _film_at := Transform2D()   # where the film was drawn, for what remains
var _left := false


func setup(by: Node2D, victim: Node2D, effects: Node2D) -> void:
	_by = by
	_victim = victim
	_fx = effects


func _process(delta: float) -> void:
	if not is_instance_valid(_by) or not is_instance_valid(_victim):
		queue_free()
		return
	if not _started:
		if _by.finish_time() < 0.0 or not _victim.is_downed():
			return
		_started = true
		_meta = _by.clip("esecuzione")["meta"]
		_victim.eaten = true
		_victim.visible = false
		var c: Color = _victim.tint_color()
		var pale := c.lerp(Color.WHITE, 0.4)   # as on his sprite: washed-out player colour
		var film := String(_meta.get("name", ""))
		if film.ends_with("_1mano") or film.begins_with(SpriteKnightView.FILM):   # a knight's film: both knights' cloth
			# There the tabard is painted blue too, darker than his white cloth: the full colour,
			# brighter, so it matches the tabard of his sprite (measured: 0.45 vs 0.65 luminance).
			pale = Color(c.r * 1.3, c.g * 1.3, c.b * 1.3)
		_param("plume", Vector4(pale.r, pale.g, pale.b, 1.0))
		# The Castellano's white knight as the victim of a knight's film: white on his side of it.
		var ci: Variant = _victim.get("color_index")
		_param("white_victim", 1.0 if ci != null and int(ci) == SpriteKnightView.WHITE_KNIGHT else 0.0)
		if not _by.monster.is_empty():
			# The knight's side of a monster's film. (A knight's film keeps the executor's own
			# colour on his cloth: the victim's is all in the blue.)
			_param("tint", Vector3(c.r, c.g, c.b))
	elif _victim.state != FighterSim.State.DEAD and not _victim.is_downed():
		# Let go, or a new round. (Still DOWNED is fine: his view may get the seizure a frame
		# after the executor's, a knight's film starts on the very first.)
		queue_free()
		return
	if _left:
		return
	if _by.finish_time() < 0.0:
		_leave()
	else:
		var s: Sprite2D = _by.body_sprite()
		_film_at = s.global_transform.translated_local(_by.film_offset())
		var now: float = _by.finish_time() * float(_meta["fps"])
		var p: Array = _meta.get("prey", [])
		if not p.is_empty():
			_param("prey", Vector3(p[0], p[1], 1.0 - smoothstep(float(p[2]), float(p[3]), now)))
		_bleed(now, delta)


func _exit_tree() -> void:
	if not _started:
		return
	if is_instance_valid(_victim):
		_victim.eaten = false
	if not _left and is_instance_valid(_by) and _by.is_inside_tree():
		_param("plume", Vector4.ZERO)
		_param("prey", Vector3.ZERO)
		_param("white_victim", 0.0)


## The monster moves on: what is left of the knight stays, and the monster's own frames lose the
## player's colour.
func _leave() -> void:
	_left = true
	var film: Dictionary = _by.clip("esecuzione")
	var n: int = film["frames"].size()
	if n == 0:
		return   # let go already (the fight is being torn down): nothing to leave behind
	var last: Texture2D = film["frames"][n - 1]
	var at: Vector2i = film["crops"][n - 1]   # the texture is only part of the stored frame
	var mat := ((_by.body_sprite() as Sprite2D).material as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("ghost", Vector2.ONE)   # the corpse is not see-through
	mat.set_shader_parameter("crop", _by.crop_of(film, n - 1))
	mat.set_shader_parameter("victim_split", Vector2(1.0, 1.0))   # what is left is all the victim
	for r: Array in _meta.get("remains", []):
		var piece := Sprite2D.new()
		piece.texture = last
		piece.centered = false
		piece.region_enabled = true
		piece.region_rect = Rect2(float(r[0]) - at.x, float(r[1]) - at.y, r[2], r[3])
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		piece.material = mat
		add_child(piece)
		piece.global_transform = _film_at.translated_local(Vector2(r[0], r[1]))
	_param("plume", Vector4.ZERO)
	_param("prey", Vector3.ZERO)
	_param("white_victim", 0.0)


func _param(key: String, v: Variant) -> void:
	((_by.body_sprite() as Sprite2D).material as ShaderMaterial).set_shader_parameter(key, v)


## A point of the film (stored pixels) -> global.
func _on_film(x: float, y: float) -> Vector2:
	var s: Sprite2D = _by.body_sprite()
	return s.to_global(Vector2(x, y) + _by.film_offset())


func _bleed(now: float, delta: float) -> void:
	var ground: float = _by.position.y
	var fwd: int = _by.facing
	for b: Array in _meta.get("blood", []):
		if float(b[0]) > _frame and float(b[0]) <= now:
			var p := _on_film(b[1], b[2])
			var amount := int(b[3])
			_fx.blood(p, fwd, amount, ground)
			_fx.blood(p, -fwd, amount / 3, ground)
			if amount >= 100:
				_fx.fountain(p, fwd, 0.5, ground)
				_fx.pool(Vector2(p.x, ground), amount * 0.3)
	_gush_t -= delta
	if _gush_t <= 0.0:
		_gush_t = GUSH_EVERY
		for g: Array in _meta.get("gush", []):
			if now >= float(g[0]) and now < float(g[1]):
				var p := _on_film(g[2], g[3])
				_fx.drip(p + Vector2(randf_range(-14.0, 14.0), randf_range(0.0, 20.0)), ground)
				_fx.blood(p, fwd, 4, ground)
	_frame = maxf(_frame, now)

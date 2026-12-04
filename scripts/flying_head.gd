extends Sprite2D
## A severed head (cut from the victim's current frame) thrown by an execution:
## flies, spins, bounces on the floor and leaves a trail of blood.

const GRAVITY := 1500.0

var velocity: Vector2 = Vector2.ZERO
var spin: float = 0.0
var ground_y: float = 0.0
var effects: Node = null          # effects.gd, for the blood trail
var _drip_t: float = 0.0
var _resting: bool = false


func _process(delta: float) -> void:
	if _resting:
		return
	velocity.y += GRAVITY * delta
	position += velocity * delta
	rotation += spin * delta
	_drip_t -= delta
	if effects != null and _drip_t <= 0.0:
		_drip_t = 0.04
		effects.call("blood", global_position, int(signf(velocity.x)), 2, ground_y)
	var bottom := ground_y - 10.0
	if position.y >= bottom:
		position.y = bottom
		if absf(velocity.y) < 120.0:
			_resting = true
			if effects != null:
				effects.call("pool", Vector2(position.x, ground_y), 18.0)
			return
		velocity.y *= -0.32
		velocity.x *= 0.55
		spin *= 0.5

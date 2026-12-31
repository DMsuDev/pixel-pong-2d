class_name Cart
extends AnimatableBody2D
## A cart on its rail. A player or the AI steers it, and both follow the same limits.

## Side of the court it defends: -1 is left, 1 is right.
@export_enum("Left:-1", "Right:1") var side: int = -1

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var max_speed := 420.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s²") var acceleration := 5200.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var rail_top := 152.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var rail_bottom := 427.0

@export_group("Parry")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var parry_window := 0.15
## Wait after a parry that hits nothing.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var parry_wait := 0.6

## Wanted direction, from -1 (up) to 1 (down).
var steering := 0.0

var _speed := 0.0
var _window_left := 0.0
var _wait_left := 0.0


func _ready() -> void:
	%Sprite.animation_finished.connect(%Sprite.play.bind(&"idle"))


func _physics_process(delta: float) -> void:
	_speed = move_toward(_speed, clampf(steering, -1.0, 1.0) * max_speed, acceleration * delta)
	var wanted := position.y + _speed * delta
	position.y = clampf(wanted, rail_top, rail_bottom)
	if wanted < rail_top or wanted > rail_bottom:
		_speed = 0.0
	_wait_left = maxf(_wait_left - delta, 0.0)
	if _window_left > 0.0:
		_window_left -= delta
		if _window_left <= 0.0:
			_wait_left = parry_wait


func can_parry() -> bool:
	return _window_left <= 0.0 and _wait_left <= 0.0


func parry() -> void:
	if not can_parry():
		return
	_window_left = parry_window
	%Sprite.play(&"parry")


## The ball touches the cart. Returns whether it was parried.
func take_ball() -> bool:
	if _window_left > 0.0:
		_window_left = 0.0
		return true
	%Sprite.play(&"hit")
	return false


func half_height() -> float:
	return _shape_size().y / 2.0


## Horizontal place of the side that receives the ball.
func front() -> float:
	return %Shape.global_position.x - side * _shape_size().x / 2.0


func _shape_size() -> Vector2:
	return (%Shape.shape as RectangleShape2D).size

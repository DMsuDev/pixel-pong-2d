class_name AiController
extends Node
## Steers a cart by guessing where the ball will arrive.

@export var cart: Cart
@export var ball: Ball
@export var level: AiLevel

@export_group("Court")
## Limits of the middle of the ball.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var top := 132.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var bottom := 448.0

@export_group("Style")
## Hits away from the middle of the cart on purpose, to send the ball up or down.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim := 20.0
## Distance at which it starts to brake.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var brake_distance := 20.0

var _heading := Vector2.ZERO
var _time_to_react := 0.0
var _target := 0.0
var _will_parry := false


func _ready() -> void:
	_target = (top + bottom) / 2.0


func _physics_process(delta: float) -> void:
	# The walls only turn the vertical speed around, and the guess already counts on them.
	var heading := Vector2(ball.velocity.x, absf(ball.velocity.y))
	if not heading.is_equal_approx(_heading):
		_heading = heading
		_time_to_react = level.reaction
	if _time_to_react > 0.0:
		_time_to_react -= delta
		if _time_to_react <= 0.0:
			_decide()
	cart.steering = (_target - cart.position.y) / brake_distance
	if _will_parry and _time_to_arrive() < cart.parry_window / 2.0:
		_will_parry = false
		cart.parry()


func _decide() -> void:
	_will_parry = false
	_target = (top + bottom) / 2.0
	if not _is_coming():
		return
	var fall := ball.position.y + ball.velocity.y * _time_to_arrive()
	var mistake := randf_range(-1.0, 1.0) * level.error * ball.speed / ball.start_speed
	_target = top + pingpong(fall - top, bottom - top) + mistake + randf_range(-aim, aim)
	_will_parry = randf() < level.parry_chance


func _is_coming() -> bool:
	return ball.is_physics_processing() and ball.velocity.x * cart.side > 0.0


func _time_to_arrive() -> float:
	return (cart.front() - ball.position.x) / ball.velocity.x if _is_coming() else INF

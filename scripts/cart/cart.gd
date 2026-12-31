class_name Cart
extends AnimatableBody2D
## A cart on its rail. A player or the AI steers it, and both follow the same limits.

## Share of the distance left that it covers in a second when it arrives.
const ARRIVAL := 15.0

## Side of the court it defends: -1 is left, 1 is right.
@export_enum("Left:-1", "Right:1") var side: int = -1

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var max_speed := 420.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s²") var acceleration := 1400.0
## Slows it down when nobody pushes it.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s²") var rolling := 1400.0
## Slows it down when it is pushed the other way.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s²") var braking := 2600.0
## Turning back above this speed makes sparks.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var skid_speed := 250.0
## How much the sparks open to the outside. At 1 they leave at 45 degrees.
@export_range(0.0, 1.0, 0.05) var spark_opening := 0.3
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var rail_top := 152.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var rail_bottom := 427.0
## Part of its speed that it keeps when it bounces at the end of the rail.
@export_range(0.0, 1.0, 0.05) var end_bounce := 0.3
## A slower bounce is not worth seeing, so the cart rests.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var min_bounce := 100.0

@export_group("Parry")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var parry_window := 0.15
## Wait after a parry that hits nothing.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var parry_wait := 0.6

## Wanted direction, from -1 (up) to 1 (down).
var steering := 0.0
## The wheels are locked at high speed.
var is_skidding := false

var _speed := 0.0
var _window_left := 0.0
var _wait_left := 0.0


func _ready() -> void:
	%Sprite.animation_finished.connect(%Sprite.play.bind(&"idle"))


func _physics_process(delta: float) -> void:
	_change_speed(delta)
	var wanted := position.y + _speed * delta
	position.y = clampf(wanted, rail_top, rail_bottom)
	if wanted < rail_top or wanted > rail_bottom:
		_speed *= -end_bounce
		is_skidding = false
		if absf(_speed) < min_bounce:
			_speed = 0.0
	%Sparks.emitting = is_skidding
	_wait_left = maxf(_wait_left - delta, 0.0)
	if _window_left > 0.0:
		_window_left -= delta
		if _window_left <= 0.0:
			_wait_left = parry_wait


## Steering that takes the cart to a place and stops it there.
func steering_to(y: float) -> float:
	var distance := y - position.y
	# The fastest speed that still lets it stop in time, and a soft arrival.
	var speed := minf(sqrt(2.0 * rolling * absf(distance)), absf(distance) * ARRIVAL)
	return clampf(signf(distance) * speed / max_speed, -1.0, 1.0)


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


func _change_speed(delta: float) -> void:
	var wanted := clampf(steering, -1.0, 1.0) * max_speed
	var is_braking := wanted * _speed < 0.0
	is_skidding = is_braking and (is_skidding or absf(_speed) >= skid_speed)
	if is_skidding:
		%Sparks.direction = Vector2(side * spark_opening, signf(_speed))
	if is_braking:
		_speed = move_toward(_speed, 0.0, braking * delta)
	else:
		_speed = move_toward(_speed, wanted, (acceleration if absf(wanted) > absf(_speed) else rolling) * delta)


func half_height() -> float:
	return _shape_size().y / 2.0


## Horizontal place of the side that receives the ball.
func front() -> float:
	return %Shape.global_position.x - side * _shape_size().x / 2.0


func _shape_size() -> Vector2:
	return (%Shape.shape as RectangleShape2D).size

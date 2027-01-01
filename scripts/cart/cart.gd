class_name Cart
extends AnimatableBody2D
## A cart on its rail. A player or the AI steers it, and both follow the same limits.

signal broke
signal came_back

## What a cannon ball does to the cart.
enum ShotResult { PARRIED, BROKEN, SAFE }

## Share of the distance left that it covers in a second when it arrives.
const ARRIVAL := 15.0

## Player who drives it. Its side, color and keys come from there.
@export var profile: PlayerProfile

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

@export_group("Break")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var break_time := 3.0
## After it comes back, no attack breaks it for this time.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var safe_time := 1.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var safe_blink := 0.125
@export_range(0.0, 1.0, 0.05) var safe_alpha := 0.55
@export var break_cue: SoundCue
@export var break_rumble: RumbleCue
@export var back_cue: SoundCue

@export_group("Size")
@export var frames: SpriteFrames
@export var shape: RectangleShape2D
@export var big_frames: SpriteFrames
@export var big_shape: RectangleShape2D

@export_group("Freeze")
@export var frozen_color := Color(0.42, 0.62, 1.0)

## Side of the court it defends: -1 is left, 1 is right.
var side: int:
	get:
		return profile.side
## Wanted direction, from -1 (up) to 1 (down).
var steering := 0.0
## The wheels are locked at high speed.
var is_skidding := false
var is_broken := false
## Changes with the power-ups.
var speed_scale := 1.0
var is_big := false:
	set(value):
		is_big = value
		_update_size()
var is_frozen := false:
	set(value):
		is_frozen = value
		%Sprite.self_modulate = frozen_color if value else Color.WHITE
## The mirror cart is only there sometimes.
var is_present := true:
	set(value):
		if value == is_present:
			return
		is_present = value
		if value:
			is_broken = false
			%Sprite.play(&"idle")
		# A broken one stays until its pieces have fallen.
		visible = value or is_broken
		_update_collision()

var _break_left := 0.0
var _safe_left := 0.0
var _speed := 0.0
var _window_left := 0.0
var _wait_left := 0.0
## This parry has already sent something back.
var _has_parried := false


func _ready() -> void:
	%Sprite.animation_finished.connect(_on_animation_finished)
	_update_size()


func _physics_process(delta: float) -> void:
	if is_broken:
		_break_left -= delta
		if _break_left <= 0.0:
			_come_back()
		return
	_safe_left = maxf(_safe_left - delta, 0.0)
	%Sprite.modulate.a = safe_alpha if fmod(_safe_left, safe_blink * 2.0) > safe_blink else 1.0
	_change_speed(delta)
	var wanted := position.y + _speed * delta
	# A big cart stops earlier, so it never enters the walls.
	var extra := half_height() - shape.size.y / 2.0
	var allowed := clampf(wanted, rail_top + extra, rail_bottom - extra)
	position.y = allowed
	if wanted != allowed:
		_speed *= -end_bounce
		is_skidding = false
		if absf(_speed) < min_bounce:
			_speed = 0.0
	%Sparks.emitting = is_skidding
	_wait_left = maxf(_wait_left - delta, 0.0)
	if _window_left > 0.0:
		_window_left -= delta
		if _window_left <= 0.0 and not _has_parried:
			_wait_left = parry_wait


## Steering that takes the cart to a place and stops it there.
func steering_to(y: float) -> float:
	var distance := y - position.y
	# The fastest speed that still lets it stop in time, and a soft arrival.
	var speed := minf(sqrt(2.0 * rolling * speed_scale * absf(distance)), absf(distance) * ARRIVAL)
	return clampf(signf(distance) * speed / (max_speed * speed_scale), -1.0, 1.0)


func can_parry() -> bool:
	return is_working() and (_window_left <= 0.0 or _has_parried) and _wait_left <= 0.0


func is_parrying() -> bool:
	return _window_left > 0.0


func is_working() -> bool:
	return is_present and not is_broken


## A cannon ball arrives at the cart. A parry sends back everything that comes while it lasts.
func take_shot() -> ShotResult:
	if _window_left > 0.0:
		_has_parried = true
		return ShotResult.PARRIED
	if _safe_left > 0.0:
		return ShotResult.SAFE
	_break()
	return ShotResult.BROKEN


func parry() -> void:
	if not can_parry():
		return
	_window_left = parry_window
	_has_parried = false
	%Sprite.play(&"parry")


## The ball touches the cart. Returns whether it was parried.
func take_ball() -> bool:
	if _window_left > 0.0:
		_has_parried = true
		return true
	%Sprite.play(&"hit")
	return false


func _change_speed(delta: float) -> void:
	var wanted := clampf(steering, -1.0, 1.0) * max_speed * speed_scale
	var is_braking := wanted * _speed < 0.0
	is_skidding = is_braking and (is_skidding or absf(_speed) >= skid_speed)
	if is_skidding:
		%Sparks.direction = Vector2(side * spark_opening, signf(_speed))
	if is_braking:
		_speed = move_toward(_speed, 0.0, braking * speed_scale * delta)
	else:
		_speed = move_toward(_speed, wanted,
				(acceleration if absf(wanted) > absf(_speed) else rolling) * speed_scale * delta)


func half_height() -> float:
	return _shape_size().y / 2.0


## Horizontal place of the side that receives the ball.
func front() -> float:
	return %Shape.global_position.x - side * _shape_size().x / 2.0


func _break() -> void:
	is_broken = true
	_break_left = break_time
	_speed = 0.0
	_window_left = 0.0
	_wait_left = 0.0
	is_skidding = false
	%Sparks.emitting = false
	%Sprite.modulate.a = 1.0
	%Sprite.play(&"break")
	_update_collision()
	Audio.play(break_cue)
	Rumble.play(break_rumble, side)
	broke.emit()


func _come_back() -> void:
	is_broken = false
	if not is_present:
		return
	_safe_left = safe_time
	%Sprite.play(&"respawn")
	_update_collision()
	Audio.play(back_cue)
	came_back.emit()


func _on_animation_finished() -> void:
	visible = is_present
	%Sprite.play(&"wreck" if is_broken else &"idle")


func _update_collision() -> void:
	%Shape.set_deferred(&"disabled", not is_working())


func _update_size() -> void:
	if big_frames == null:
		return
	%Shape.set_deferred(&"shape", big_shape if is_big else shape)
	var wanted := big_frames if is_big else frames
	if %Sprite.sprite_frames != wanted:
		var animation: StringName = %Sprite.animation
		%Sprite.sprite_frames = wanted
		%Sprite.play(animation)


func _shape_size() -> Vector2:
	return (%Shape.shape as RectangleShape2D).size

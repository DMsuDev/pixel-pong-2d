class_name MenuStick
extends Node
## Moves the menus with the left stick of any gamepad as if it were a D-pad: one push, one step.

## How far the stick has to go to count as a push.
@export_range(0.1, 1.0, 0.05) var press_at := 0.6
## It has to come back under this before it can count again, so a stick that shakes is not many pushes.
@export_range(0.05, 0.95, 0.05) var release_at := 0.35
@export_group("While it is held")
## Time until it starts to repeat.
@export_range(0.1, 2.0, 0.05, "suffix:s") var repeat_delay := 0.4
## Time between two repeated steps.
@export_range(0.02, 1.0, 0.01, "suffix:s") var repeat_interval := 0.12

const WAYS: Dictionary[StringName, Vector2] = {
	&"ui_up": Vector2.UP, &"ui_down": Vector2.DOWN, &"ui_left": Vector2.LEFT, &"ui_right": Vector2.RIGHT,
}
const MAX_PADS := 16

## Action of the way it is pushed to, or empty.
var _held := &""
var _wait := 0.0


func _ready() -> void:
	# Otherwise every little move of the stick would reach the menus too.
	for action in WAYS:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)


func _process(delta: float) -> void:
	var way := _way_of(_tilt())
	_wait -= delta
	if way != _held:
		_held = way
		_wait = repeat_delay
	elif _wait <= 0.0:
		_wait = repeat_interval
	else:
		return
	if _held:
		_step()


## The stick that is pushed the furthest.
func _tilt() -> Vector2:
	var furthest := Vector2.ZERO
	for pad in MAX_PADS:
		var tilt := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if tilt.length_squared() > furthest.length_squared():
			furthest = tilt
	return furthest


func _way_of(tilt: Vector2) -> StringName:
	if _held and tilt.dot(WAYS[_held]) >= release_at:
		return _held
	var is_sideways := absf(tilt.x) > absf(tilt.y)
	if absf(tilt.x if is_sideways else tilt.y) < press_at:
		return &""
	if is_sideways:
		return &"ui_left" if tilt.x < 0.0 else &"ui_right"
	return &"ui_up" if tilt.y < 0.0 else &"ui_down"


func _step() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = _held
		event.pressed = pressed
		get_viewport().push_input(event)

class_name Tower
extends Node2D
## A cannon that shoots now and then during the whole match.

@export_enum("Left:-1", "Right:1") var target_side := -1
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var min_wait := 9.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var max_wait := 16.0

## Time until it aims again.
var time_left := 0.0


func _ready() -> void:
	%Cannon.target_side = target_side
	time_left = randf_range(min_wait, max_wait)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = randf_range(min_wait, max_wait)
		%Cannon.start()

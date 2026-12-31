class_name Tower
extends Node2D
## A cannon that shoots now and then during the whole match.

@export_enum("Left:-1", "Right:1") var target_side := -1
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var min_wait := 18.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var max_wait := 32.0
## Direction of the cannon until its first shot.
@export_range(-180.0, 180.0, 1.0, "radians_as_degrees") var rest_angle := PI / 2.0

## The towers of the lower wall are seen from behind, so they hide it.
@export var shows_front := true

## Time until it aims again.
var time_left := 0.0


func _ready() -> void:
	%Front.visible = shows_front
	%Cannon.target_side = target_side
	%Cannon.rest_angle = rest_angle
	# The first shots come earlier, so the towers are noticed soon.
	time_left = randf_range(min_wait * 0.5, max_wait)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = randf_range(min_wait, max_wait)
		%Cannon.start()

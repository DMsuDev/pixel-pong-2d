class_name RumbleCue
extends Resource
## One shake of the gamepad.

## Motor of the fine shake.
@export_range(0.0, 1.0, 0.05) var weak := 0.0
## Motor of the heavy shake.
@export_range(0.0, 1.0, 0.05) var strong := 0.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var time := 0.2

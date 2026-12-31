class_name ShakeCamera
extends Camera2D
## Shakes by whole pixels, as much as the player allows in the settings.

@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var fade := 9.0

var _strength := 0.0


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.0, fade * delta)
	offset = (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength).round()


func shake(pixels: float) -> void:
	_strength = maxf(_strength, pixels * Settings.current.camera_shake)

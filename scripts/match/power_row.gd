class_name PowerRow
extends Node2D
## Icons of the power-ups that work for one player. They blink before they end.

@export var team: Team
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var step := 27.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var warning_time := 1.5
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var blink := 0.14


func _process(_delta: float) -> void:
	var place := 0.0
	# The children have the names of the power-ups.
	for icon: AnimatedSprite2D in get_children():
		var left := team.power_left(icon.name.to_lower())
		icon.visible = left > warning_time or fmod(left, blink * 2.0) > blink
		if left > 0.0:
			icon.position.x = place
			place += step

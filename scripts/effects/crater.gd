class_name Crater
extends Node2D
## Burnt floor where a cannon ball fell. Its edge glows, cools down and goes away.

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var life := 3.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var radius := 13.0

var _age := 0.0


func _ready() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"radius", radius)


func _process(delta: float) -> void:
	_age += delta
	(material as ShaderMaterial).set_shader_parameter(&"share", _age / life)
	if _age >= life:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-radius * 2.0, -radius * 2.0, radius * 4.0, radius * 4.0), Color.WHITE)

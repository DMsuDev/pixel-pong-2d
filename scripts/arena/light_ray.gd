@tool
class_name LightRay
extends Node2D
## Light that comes in through a window. Place it on the window.

## Shadows of the bars of the window. Zero makes a wide gap with soft edges.
@export_range(0, 8) var bars := 4
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var top_width := 16.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var bottom_width := 76.0


func show_light(light: Color, tilt: float) -> void:
	%Beam.set_instance_shader_parameter(&"light", light)
	%Beam.set_instance_shader_parameter(&"tilt", tilt)
	%Beam.set_instance_shader_parameter(&"bars", float(bars))
	%Beam.set_instance_shader_parameter(&"top_width", top_width)
	%Beam.set_instance_shader_parameter(&"bottom_width", bottom_width)

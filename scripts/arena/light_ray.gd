@tool
class_name LightRay
extends Node2D
## Light that comes in through a window. Place it on the window.


func show_light(light: Color, tilt: float) -> void:
	%Beam.set_instance_shader_parameter(&"light", light)
	%Beam.set_instance_shader_parameter(&"tilt", tilt)

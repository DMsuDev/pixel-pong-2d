@tool
class_name DayNight
extends CanvasModulate
## Moves the sun and the moon of a map. Only the light changes.

@export var cycle: DayCycle
## Moment of the day, from 0 to 1. The map stays there until someone starts the clock.
@export_range(0.0, 1.0, 0.01) var hour := 0.75:
	set(value):
		hour = value
		if is_node_ready() and is_inside_tree():
			_show_hour()

## Whether the time goes by.
var is_running := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		Settings.changed.connect(_show_hour)
	_show_hour()


func _process(delta: float) -> void:
	if is_running and not Engine.is_editor_hint():
		hour = fposmod(hour + delta / cycle.duration, 1.0)


func _show_hour() -> void:
	if cycle == null:
		return
	color = cycle.ambient.sample(hour)
	if not Engine.is_editor_hint() and Settings.current.quality == GameSettings.Quality.LOW:
		color = color.lerp(Color.WHITE, cycle.low_quality_light)
	# The sun crosses in the first half of the day and the moon in the second one, through the same windows.
	var way := fposmod(hour, 0.5) * 2.0
	for ray in get_children():
		if ray is LightRay:
			ray.show_light(cycle.rays.sample(hour), lerpf(-cycle.widest_tilt, cycle.widest_tilt, way))
	for light: PointLight2D in get_tree().get_nodes_in_group(&"torch_lights"):
		var energy := cycle.torch_energy.sample(hour)
		light.texture_scale = cycle.torch_reach
		# The torches only tremble in the game, so the editor shows their steady light.
		if light is LivingLight and not Engine.is_editor_hint():
			light.steady_energy = energy
		else:
			light.energy = energy

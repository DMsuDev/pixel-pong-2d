class_name LivingLight
extends PointLight2D
## Light that never stays still. It only gets dimmer than its energy, never brighter.

## Part of the light that comes and goes.
@export_range(0.0, 0.6, 0.01) var depth := 0.2
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var pulse_time := 3.0
## From an even pulse (0) to the tremble of a flame (1).
@export_range(0.0, 1.0, 0.05) var tremble := 0.0

## Energy at its brightest moment.
var steady_energy := -1.0
var _time := 0.0


func _enter_tree() -> void:
	if steady_energy < 0.0:
		steady_energy = energy
		# Two lights in different places never beat together.
		_time = fposmod(global_position.x * 0.37 + global_position.y * 0.61, 10.0) * pulse_time


func _process(delta: float) -> void:
	_time += delta
	var beat := _time * TAU / pulse_time
	var even := sin(beat)
	var flame := (sin(beat * 2.3) + sin(beat * 3.7 + 1.0) + sin(beat * 6.1 + 2.0)) / 3.0
	energy = steady_energy * (1.0 - depth * (0.5 - 0.5 * lerpf(even, flame, tremble)))

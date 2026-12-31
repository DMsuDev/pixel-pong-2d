@tool
class_name Arena
extends Node2D
## Shared root of every map. The tiles are painted in the scene, never from code.

enum Rails { ONE, TWO }
## Moments when a match can start. The day cycle of the map says the hour of each one.
enum Start { DAWN, DAY, SUNSET, NIGHT }

## Rails of each player. The second one carries a cart that moves opposite to the first.
@export var rails := Rails.ONE:
	set(value):
		rails = value
		if is_node_ready():
			_update_rails()
## Moment of the day when a match starts here. The editor shows its light.
@export var starts_at := Start.SUNSET:
	set(value):
		starts_at = value
		if is_node_ready() and Engine.is_editor_hint():
			%DayNight.hour = first_hour()


func _ready() -> void:
	_update_rails()


## The time goes by from the moment that the map chooses.
func start_clock() -> void:
	%DayNight.hour = first_hour()
	%DayNight.is_running = true


func first_hour() -> float:
	return %DayNight.cycle.start_hours[starts_at]


## Moves the chains of the second rails. Each number is how far down that player has pulled.
func pull_chains(left: float, right: float) -> void:
	(%Chains.material as ShaderMaterial).set_shader_parameter(&"pulled", Vector2(left, right))


func _update_rails() -> void:
	%MirrorRails.visible = rails == Rails.TWO

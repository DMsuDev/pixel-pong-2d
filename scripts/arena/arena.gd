@tool
class_name Arena
extends Node2D
## Shared root of every map. The tiles are painted in the scene, never from code.

enum Rails { ONE, TWO }

## Rails of each player. The second one carries a cart that moves opposite to the first.
@export var rails := Rails.ONE:
	set(value):
		rails = value
		if is_node_ready():
			_update_rails()


func _ready() -> void:
	_update_rails()


## The time goes by from this moment of the day.
func start_clock(hour: float) -> void:
	%DayNight.hour = hour
	%DayNight.is_running = true


func _update_rails() -> void:
	%MirrorRails.visible = rails == Rails.TWO

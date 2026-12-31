@tool
class_name Arena
extends Node2D
## Shared root of every map. The tiles are painted in the scene, never from code.

@export_group("Rails")
## Shows the inner rails, whose cart moves opposite to the player.
@export var mirror_rails := false:
	set(value):
		mirror_rails = value
		if is_node_ready():
			_update_mirror_rails()


func _ready() -> void:
	_update_mirror_rails()


## The time goes by from this moment of the day.
func start_clock(hour: float) -> void:
	%DayNight.hour = hour
	%DayNight.is_running = true


func _update_mirror_rails() -> void:
	%MirrorRails.visible = mirror_rails

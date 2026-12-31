@tool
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


func _update_mirror_rails() -> void:
	%MirrorRails.visible = mirror_rails

class_name ShaderWarmup
extends Node2D
## Draws once, in very small and behind the gate, the shaders that would stop the game the first time they are seen.
## The gate does not open while one of these is in the tree.

const GROUP := &"shader_warmup"


func _ready() -> void:
	# The first picture can be one that had already begun. The second one has every shader.
	for i in 2:
		# Without a screen nothing is ever drawn.
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
	queue_free()

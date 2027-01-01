extends AnimatedSprite2D
## Plays one effect once and leaves.

@export var effects: Dictionary[StringName, SpriteFrames] = {}


func start(effect: StringName) -> void:
	sprite_frames = effects[effect]
	animation_finished.connect(queue_free)
	play(&"play")

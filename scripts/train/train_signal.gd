class_name TrainSignal
extends AnimatedSprite2D
## Lamp next to the track. It blinks from the warning until the train leaves.

@export var train: Train


func _ready() -> void:
	train.warned.connect(_blink)
	train.left.connect(_rest)
	_rest()


func _blink() -> void:
	play(&"warning")
	%Light.show()


func _rest() -> void:
	play(&"idle")
	%Light.hide()

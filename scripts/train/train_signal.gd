class_name TrainSignal
extends AnimatedSprite2D
## Semaphore next to the track. Its arm falls with the warning, and the lamp blinks until the train leaves.

@export var train: Train


func _ready() -> void:
	train.warned.connect(_warn)
	train.left.connect(_rest)
	animation_finished.connect(_settle)
	%Light.hide()
	play(&"idle")


func _warn() -> void:
	%Light.show()
	play(&"fall")


func _rest() -> void:
	%Light.hide()
	play_backwards(&"fall")


## The arm has just stopped, down or up.
func _settle() -> void:
	play(&"warning" if %Light.visible else &"idle")

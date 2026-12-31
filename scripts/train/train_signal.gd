class_name TrainSignal
extends AnimatedSprite2D
## Bell next to the track. It starts to swing with the warning, and its fire grows until the train leaves.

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


## The bell has just begun to ring, or to rest.
func _settle() -> void:
	play(&"warning" if %Light.visible else &"idle")

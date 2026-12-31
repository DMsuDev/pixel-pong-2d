class_name CargoCar
extends TrainCar
## Throws obstacles into the court while it passes.

signal dropped(at: Vector2)

@export_group("Drops")
@export var drops := 3
## Part of the court where it throws them.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var top := 170.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var bottom := 410.0

## Heights where it still has to throw something.
var _places: Array[float] = []


func _physics_process(_delta: float) -> void:
	if not _places.is_empty() and global_position.y >= _places[0]:
		_places.pop_front()
		dropped.emit(global_position)
		if _places.is_empty():
			%Sprite.play(&"broken")


func refill() -> void:
	super()
	_places.clear()
	for i in drops:
		_places.append(lerpf(top, bottom, (i + randf()) / drops))

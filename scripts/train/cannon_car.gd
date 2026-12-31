class_name CannonCar
extends TrainCar
## Two cannons, one for each player. They shoot once in each trip.

@export_group("Shots")
## Height where the cannons start to aim.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_from := 20.0
## Lower than this it is too late to shoot.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_until := 440.0

## Speed of the train, to know from where the shot will leave.
var drift := Vector2.ZERO

var _is_loaded := true


func _physics_process(_delta: float) -> void:
	if _is_loaded and global_position.y >= aim_from:
		_is_loaded = false
		for cannon: Cannon in [%LeftCannon, %RightCannon]:
			cannon.drift = drift
			cannon.start()
	elif global_position.y > aim_until:
		_give_up()


func refill() -> void:
	super()
	_is_loaded = true
	_give_up()


func _give_up() -> void:
	%LeftCannon.give_up()
	%RightCannon.give_up()

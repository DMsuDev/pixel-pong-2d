class_name CannonCar
extends TrainCar
## Two cannons, one for each player. They shoot once in each trip.

@export_group("Shots")
## Height where the cannons start to aim. Above the screen, so they have time to wait for their turn.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_from := -200.0
## Lower than this it is too late to shoot.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_until := 480.0

## Cannons that have not shot yet in this trip.
var _loaded: Array[Cannon] = []
var _last_place := Vector2.ZERO


func _ready() -> void:
	for cannon: Cannon in [%LeftCannon, %RightCannon]:
		cannon.fired.connect(func() -> void: _loaded.erase(cannon))


func _physics_process(delta: float) -> void:
	# Speed of the train, to know from where the shot will leave.
	var drift := (global_position - _last_place) / delta
	_last_place = global_position
	if drift.y <= 0.0:
		# A train that waits outside does not aim.
		return
	if global_position.y > aim_until:
		_give_up()
	elif global_position.y >= aim_from:
		# One that lost its target, or had none, tries again.
		for cannon in _loaded:
			cannon.drift = drift
			cannon.start()


func refill() -> void:
	super()
	# Its new place in the train is not a movement.
	_last_place = global_position
	_give_up()
	_loaded.assign([%LeftCannon, %RightCannon])


func _give_up() -> void:
	_loaded.clear()
	%LeftCannon.give_up()
	%RightCannon.give_up()

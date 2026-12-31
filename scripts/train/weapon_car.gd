class_name WeaponCar
extends TrainCar
## A car that attacks each player once in each trip, with a weapon for each side.

@export_group("Shots")
## Height where it starts to look for a target. Above the screen, so it has time to wait for its turn.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_from := -200.0
## Lower than this it is too late to start.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim_until := 480.0

## With more weapons in the train, height where it can also attack the other player.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var second_from := 200.0

## Player that it attacks first, so two weapons do not want the same one. 0 when it is the only weapon.
var first_side := 0

## Sides that it has not attacked yet in this trip.
var _loaded: Array[int] = []
var _last_place := Vector2.ZERO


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
		for side: int in _loaded.duplicate():
			if first_side == -side and global_position.y < second_from:
				continue
			if _attack(side, drift):
				_loaded.erase(side)


func refill() -> void:
	super()
	# Its new place in the train is not a movement.
	_last_place = global_position
	_give_up()
	_loaded.assign([-1, 1])


## Tries to attack a player. Returns whether it is done with that side. Until then it is asked again.
func _attack(_side: int, _drift: Vector2) -> bool:
	return true


func _give_up() -> void:
	_loaded.clear()


## The referee of the match, or null in the menu.
func _referee() -> Shots:
	return get_tree().get_first_node_in_group(&"shots") if is_inside_tree() else null

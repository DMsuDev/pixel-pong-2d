class_name CannonCar
extends WeaponCar
## Two cannons, one for each player.


func _ready() -> void:
	for cannon: Cannon in [%LeftCannon, %RightCannon]:
		cannon.fired.connect(func() -> void: _loaded.erase(cannon.target_side))


## A cannon that lost its target, or had none, tries again until it fires.
func _attack(side: int, drift: Vector2) -> bool:
	var cannon: Cannon = %LeftCannon if side < 0 else %RightCannon
	cannon.drift = drift
	cannon.start()
	return false


func _give_up() -> void:
	super()
	%LeftCannon.give_up()
	%RightCannon.give_up()

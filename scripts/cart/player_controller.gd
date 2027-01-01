class_name PlayerController
extends Node
## Steers the carts of a team with the actions of one player.

@export var team: Team


func _physics_process(_delta: float) -> void:
	var prefix := team.cart.profile.prefix
	team.steering = Input.get_axis(prefix + "_up", prefix + "_down")
	if Input.is_action_just_pressed(prefix + "_parry"):
		team.parry()

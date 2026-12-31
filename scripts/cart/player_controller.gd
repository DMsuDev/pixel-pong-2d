class_name PlayerController
extends Node
## Steers the carts of a team with the actions of one player.

@export var team: Team
## Start of the names of the actions: p1 or p2.
@export var player := "p1"


func _physics_process(_delta: float) -> void:
	team.steering = Input.get_axis(player + "_up", player + "_down")
	if Input.is_action_just_pressed(player + "_parry"):
		team.parry()

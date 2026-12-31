class_name GateLeaves
extends Node2D
## The two leaves of a gate, placed as they are when shut. Each kind of gate is a scene with this script.

## How far each leaf goes to leave the screen: its width, with the parts that go past the middle.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var travel := 480.0

@onready var _red_shut: float = %Red.position.x
@onready var _blue_shut: float = %Blue.position.x


## Moves each leaf away from its shut place.
func part(gap: float) -> void:
	%Red.position.x = _red_shut - roundf(gap)
	%Blue.position.x = _blue_shut + roundf(gap)

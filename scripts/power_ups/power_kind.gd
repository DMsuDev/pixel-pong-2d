class_name PowerKind
extends Resource
## One power-up: how long it works and for whom.

enum Target { TAKER, RIVAL, BALLS }

## Also the name of its animation, its icon and its button in the test room.
@export var id := &""
## The one of the balls works at once and does not use it.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var time := 6.0
@export var target := Target.TAKER

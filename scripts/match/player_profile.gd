class_name PlayerProfile
extends Resource
## Who a player is. Its carts, the marks of the attacks against it and the sign of the winner read it.

## Side of the court it defends: -1 is left, 1 is right.
@export_enum("Left:-1", "Right:1") var side: int = -1
@export var title := ""
## Color of the marks of danger and of its name when it wins.
@export var color := Color.WHITE
## Start of the names of its actions: p1 or p2.
@export var prefix := "p1"

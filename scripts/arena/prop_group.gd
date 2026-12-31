@tool
class_name PropGroup
extends Node2D
## Holds the props of a map. They take the outline from its material, and their feet from its ground.

## Sheet with the feet of the props on the floor of this map. Empty leaves them without feet.
@export var ground: Texture2D
## A prop above this line hangs from the wall, so it has no feet.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var wall_bottom := 0.0

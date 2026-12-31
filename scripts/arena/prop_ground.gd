@tool
class_name PropGround
extends Sprite2D
## Foot of a prop on the floor of its map: the contact shadow, or the bits of floor in front of it.

enum Size { SMALL, MEDIUM, LARGE }

const VARIANTS := 3

## Width of the prop where it touches the floor.
@export var size := Size.MEDIUM
## Shape that stops the light of the torches and of the ball, for each size. A small prop has none.
@export var blockers: Array[OccluderPolygon2D] = []


func _ready() -> void:
	var prop := get_parent() as Node2D
	if prop == null:
		return
	var group := prop.get_parent() as PropGroup
	if group == null or group.ground == null or prop.position.y < group.wall_bottom:
		return
	texture = group.ground
	# The first row is the shadow, which goes behind the prop.
	var row := 0 if show_behind_parent else 1
	frame = row * hframes + size * VARIANTS + prop.get_index() % VARIANTS
	# Each prop has two feet, and only the shadow stops the light.
	if show_behind_parent:
		%Blocker.occluder = blockers[size]

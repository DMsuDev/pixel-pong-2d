@tool
class_name CrystalShard
extends Sprite2D
## Small crystal that decorates the cave. Its frame chooses the shape, and the slab that it breaks follows.


func _ready() -> void:
	frame_changed.connect(_match_slab)
	_match_slab()


## The first row of the sheet goes under the crystal, and the second one covers its foot.
func _match_slab() -> void:
	%Bed.frame = frame
	%Rubble.frame = frame + %Rubble.hframes

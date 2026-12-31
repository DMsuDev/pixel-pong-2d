extends Node2D
## The ball of fire next to the chosen sign.

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var jump_time := 0.16
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var jump_width := 22.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var distance := 16.0

var _target: HangingSign
var _from := Vector2.ZERO
var _progress := 1.0


func place_at(target: HangingSign) -> void:
	_target = target
	_progress = 1.0


func jump_to(target: HangingSign) -> void:
	_from = position
	_target = target
	_progress = 0.0


func _process(delta: float) -> void:
	if _target == null:
		return
	# It appears when its sign lands, not while it falls.
	visible = _target.is_taut and not _target.is_cut
	_progress = minf(_progress + delta / jump_time, 1.0)
	var place := _target.transform * Vector2(-_target.size.x / 2.0 - distance, _target.size.y / 2.0)
	place = _from.lerp(place, _progress) if _progress < 1.0 else place
	place.x -= sin(_progress * PI) * jump_width
	position = place.round()

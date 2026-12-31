extends Node2D
## The ball of fire next to the chosen sign.

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var jump_time := 0.16
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var jump_width := 22.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var distance := 16.0

@export_group("Strike")
## The ball moves back this far and then hits the sign.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var windup := 22.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var windup_time := 0.07
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var hit_time := 0.05

var _target: HangingSign
var _from := Vector2.ZERO
var _progress := 1.0
## How far from its place the strike moves it.
var _push := 0.0


func place_at(target: HangingSign) -> void:
	_target = target
	_progress = 1.0
	_push = 0.0


func jump_to(target: HangingSign) -> void:
	_from = position
	_target = target
	_progress = 0.0


## Hits the chosen sign. Returns at the moment of the hit.
func strike() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_push", -windup, windup_time).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_push", distance, hit_time)
	await tween.finished
	%HitSparks.restart()


func _process(delta: float) -> void:
	if _target == null:
		return
	# It appears when its sign lands, not while it falls.
	visible = _target.is_taut and not _target.is_cut
	_progress = minf(_progress + delta / jump_time, 1.0)
	var place := _target.transform * Vector2(-_target.size.x / 2.0 - distance, _target.size.y / 2.0)
	place = _from.lerp(place, _progress) if _progress < 1.0 else place
	place.x += _push - sin(_progress * PI) * jump_width
	position = place.round()

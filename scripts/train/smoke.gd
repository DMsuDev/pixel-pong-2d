class_name Smoke
extends Node2D
## Smoke of a chimney. Each puff keeps the speed of the train, the air stops it and small whirls tear it apart.
## The shader of its material draws them.

## Puffs that the shader reads. The same number as in smoke.gdshader.
const MOST := 48

@export_group("Chimney")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var puff_wait := 0.04
## Puffs of each stroke of the engine: the first one is the biggest.
@export var puffs_per_stroke := 5
## Speed to the sides of a new puff.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var spread := 55.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var life := 1.6

@export_group("Shape")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var first_radius := 7.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var last_radius := 16.0

@export_group("Air")
## How soon the air stops a puff.
@export_custom(PROPERTY_HINT_NONE, "suffix:/s") var drag := 5.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var wind := Vector2(16.0, -26.0)
## Speed of the whirls and their size.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var whirl_speed := 34.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var whirl_size := 46.0

var is_smoking := false

var _places := PackedVector2Array()
var _speeds := PackedVector2Array()
var _ages := PackedFloat32Array()
var _sizes := PackedFloat32Array()
var _wait := 0.0
var _count := 0
var _clock := 0.0
var _last_place := Vector2.ZERO
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.frequency = 1.0
	_last_place = global_position


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_clock += delta
	var speed := (global_position - _last_place) / delta
	_last_place = global_position
	_wait -= delta
	if is_smoking and _wait <= 0.0:
		_wait = puff_wait
		_add_puff(speed)
	while not _ages.is_empty() and _ages[0] + delta >= life:
		_remove_oldest()
	for i in _ages.size():
		_ages[i] += delta
		var air := wind + _whirl(_places[i]) * whirl_speed
		_speeds[i] = air + (_speeds[i] - air) * exp(-drag * delta)
		_places[i] += _speeds[i] * delta
	queue_redraw()


## Place, radius and strength of each puff, from the oldest to the newest.
func puffs() -> PackedVector4Array:
	var all := PackedVector4Array()
	for i in _ages.size():
		var age := _ages[i] / life
		var radius := lerpf(first_radius, last_radius, sqrt(age)) * _sizes[i]
		all.append(Vector4(_places[i].x, _places[i].y, radius, 1.0 - age))
	return all


func _draw() -> void:
	var all := puffs()
	if all.is_empty():
		return
	var area := Rect2(all[0].x, all[0].y, 0.0, 0.0)
	for puff in all:
		area = area.merge(Rect2(puff.x, puff.y, 0.0, 0.0).grow(puff.z + 8.0))
	area.position -= global_position
	draw_rect(area, Color.WHITE)
	var count := all.size()
	all.resize(MOST)
	var smoke := material as ShaderMaterial
	smoke.set_shader_parameter("puffs", all)
	smoke.set_shader_parameter("count", count)
	# Its own clock instead of TIME, so the pause also stops the smoke.
	smoke.set_shader_parameter("clock", _clock)


func _add_puff(speed: Vector2) -> void:
	if _ages.size() == MOST:
		_remove_oldest()
	var stroke := 1.0 - float(_count % puffs_per_stroke) / puffs_per_stroke
	_count += 1
	_places.append(global_position)
	_speeds.append(speed + Vector2(randf_range(-spread, spread), 0.0))
	_ages.append(0.0)
	_sizes.append(lerpf(0.7, 1.1, stroke))


func _remove_oldest() -> void:
	_places.remove_at(0)
	_speeds.remove_at(0)
	_ages.remove_at(0)
	_sizes.remove_at(0)


## Air that turns without piling up anywhere: the slope of a noise, turned a quarter.
func _whirl(place: Vector2) -> Vector2:
	var at := place / whirl_size
	var here := _noise.get_noise_3d(at.x, at.y, _clock)
	var right := _noise.get_noise_3d(at.x + 0.1, at.y, _clock)
	var below := _noise.get_noise_3d(at.x, at.y + 0.1, _clock)
	return Vector2(below - here, here - right) * 10.0

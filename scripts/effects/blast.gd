class_name Blast
extends Node2D
## One explosion: balls of fire that turn into smoke, pieces that fly and a wave on the floor.
## The shader of its material draws everything, like the smoke of the train.

## The same numbers as in blast.gdshader.
const MOST_PUFFS := 24
const MOST_CHIPS := 32

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var life := 0.9
## How far to the sides it opens. At 180 degrees it goes everywhere.
@export_range(0.0, 180.0, 1.0, "radians_as_degrees") var fan := PI

@export_group("Fire")
@export_range(0, 24) var puffs := 16
## How far the farthest ball of fire goes.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var reach := 52.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var small_puff := 8.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var big_puff := 18.0
## Speed of the smoke when it goes up.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var rise := 26.0

@export_group("Pieces")
@export_range(0, 32) var embers := 12
@export_range(0, 32) var planks := 8
@export_range(0, 32) var irons := 4
@export_range(0, 32) var stones := 0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var piece_reach := 110.0
## How high the pieces jump over the floor.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var jump := 26.0

@export_group("Wave")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var wave_reach := 100.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wave_time := 0.35

@export_group("Light")
## Leave it at 0 for an explosion without light.
@export_range(0.0, 1.0, 0.05) var light_energy := 0.0

var _age := 0.0
## For each ball of fire: how far it goes, and its radius.
var _throws := PackedVector3Array()
## For each piece: where it goes, its turns and its kind.
var _flights := PackedVector4Array()


## Starts it. The way is where it opens to, for an explosion against a wall.
func start(way := Vector2.RIGHT) -> void:
	for i in puffs:
		var throw := _throw(way) * reach * sqrt(randf())
		_throws.append(Vector3(throw.x, throw.y, randf_range(small_puff, big_puff)))
	var amounts: Array[int] = [embers, planks, irons, stones]
	for kind in amounts.size():
		for i in amounts[kind]:
			var throw := _throw(way) * piece_reach * randf_range(0.35, 1.0)
			_flights.append(Vector4(throw.x, throw.y, randf_range(-9.0, 9.0), kind))
	_flights.resize(mini(_flights.size(), MOST_CHIPS))
	%Light.visible = light_energy > 0.0
	_show()


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	_show()


func _draw() -> void:
	var side := maxf(maxf(reach + big_puff * 2.0, piece_reach + jump), wave_reach) + 8.0
	draw_rect(Rect2(-side, -side, side * 2.0, side * 2.0), Color.WHITE)


func _show() -> void:
	var share := _age / life
	# Everything leaves fast and the air stops it.
	var gone := 1.0 - pow(1.0 - share, 4.0)
	var balls := PackedVector4Array()
	for throw in _throws:
		var size := throw.z * lerpf(0.55, 1.15, minf(share * 5.0, 1.0))
		balls.append(Vector4(throw.x * gone, throw.y * gone - rise * _age * share, size, 1.0 - share))
	balls.resize(MOST_PUFFS)
	var chips := PackedVector4Array()
	for flight in _flights:
		var landing := minf(share * 1.5, 1.0)
		var way := 1.0 - pow(1.0 - landing, 2.0)
		var height := sin(landing * PI) * jump
		chips.append(Vector4(flight.x * way, flight.y * way - height, flight.z * way, flight.w))
	chips.resize(MOST_CHIPS)
	var blast := material as ShaderMaterial
	blast.set_shader_parameter(&"puffs", balls)
	blast.set_shader_parameter(&"count", _throws.size())
	blast.set_shader_parameter(&"chips", chips)
	blast.set_shader_parameter(&"chip_count", _flights.size())
	blast.set_shader_parameter(&"share", share)
	var wave := clampf(_age / wave_time, 0.0, 1.0)
	blast.set_shader_parameter(&"wave", Vector2(wave_reach * (1.0 - pow(1.0 - wave, 2.0)), 1.0 - wave))
	%Light.energy = light_energy * pow(1.0 - share, 2.0)


func _throw(way: Vector2) -> Vector2:
	return way.rotated(randf_range(-fan, fan))

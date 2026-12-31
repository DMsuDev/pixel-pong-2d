class_name Flame
extends Node2D
## Fire that follows the path its parent really took. The shader of its material draws it.

## Points of the path that the shader reads. The same number as in flame.gdshader.
const POINTS := 16

@export_group("Tail")
## How long the fire lives behind the ball. A faster ball leaves a longer tail.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var tail_time := 0.11
## Speed at which the fire goes up, so that a still ball also burns.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var rise := 130.0
## Half of the side of the square where the fire is drawn.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var reach := 128.0
## Room left for the width of the fire inside that square.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var margin := 18.0

## Extra push on the fire, to show where a still ball will go.
var lean := Vector2.ZERO

var _places := PackedVector2Array()
## Age of each place, from the newest to the oldest.
var _ages := PackedFloat32Array()
var _clock := 0.0


func _ready() -> void:
	restart()


func _process(delta: float) -> void:
	_clock += delta
	for i in _ages.size():
		_ages[i] += delta
	_places.insert(0, global_position)
	_ages.insert(0, 0.0)
	# One place older than the tail stays, to know where it ends.
	while _ages.size() > 2 and _ages[-2] >= tail_time:
		_ages.remove_at(_ages.size() - 1)
		_places.remove_at(_places.size() - 1)
	_send()


func _draw() -> void:
	draw_rect(Rect2(-reach, -reach, reach * 2.0, reach * 2.0), Color.WHITE)


## Forgets the path, for when the ball appears in another place.
func restart() -> void:
	_places = [global_position]
	_ages = [0.0]
	_send()


## Middle of the fire, from the ball to the end of the tail.
func trail() -> PackedVector2Array:
	var points := PackedVector2Array()
	var next := 1
	for i in POINTS:
		var age := tail_time * i / (POINTS - 1)
		while next < _ages.size() - 1 and _ages[next] < age:
			next += 1
		var place := _places[0]
		if next < _ages.size():
			var weight := clampf(inverse_lerp(_ages[next - 1], _ages[next], age), 0.0, 1.0)
			place = _places[next - 1].lerp(_places[next], weight)
		place += (lean + Vector2.UP * rise) * age
		points.append(global_position + (place - global_position).limit_length(reach - margin))
	return points


func _send() -> void:
	var fire := material as ShaderMaterial
	var path := trail()
	for i in path.size():
		path[i] -= global_position
	fire.set_shader_parameter("path", path)
	# Its own clock instead of TIME, so the pause also stops the fire.
	fire.set_shader_parameter("clock", _clock)

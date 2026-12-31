class_name Flame
extends Node2D
## Fire that follows the path its parent really took. The shader of its material draws it.

## Points of the path that the shader reads. The same number as in flame.gdshader.
const POINTS := 16

@export_group("Tail")
## How long the fire lives behind the ball. A faster ball leaves a longer tail.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var tail_time := 0.11
## Speed of the flames along the tail.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var flame_speed := 90.0
## Half of the side of the square where the fire is drawn.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var reach := 128.0
## Room left for the width of the fire inside that square.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var margin := 18.0

@export_group("Birth")
## Time that the sparks need to come together and make a new ball.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var birth_time := 0.55

@export_group("Ember")
## Time that the tail needs to reach its whole length after the ball starts.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var ignite_time := 0.35
## Glows of a waiting ball in each second.
@export_custom(PROPERTY_HINT_NONE, "suffix:Hz") var breath_rate := 1.4

## From 0, an ember without fire, to 1, the whole tail.
var fire := 1.0
## From 0, only sparks far away, to 1, a whole ball.
var born := 1.0

## Where a waiting ball will go. Its hottest spot is on that side.
var _aim := Vector2.ZERO
var _breath := 0.0
var _burning: Tween
var _places := PackedVector2Array()
## Age of each place, from the newest to the oldest.
var _ages := PackedFloat32Array()
## How far the flames have gone.
var _drift := Vector2.ZERO


func _ready() -> void:
	restart()


func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	_places.insert(0, global_position)
	_ages.insert(0, 0.0)
	# One place older than the tail stays, to know where it ends.
	while _ages.size() > 2 and _ages[-2] >= tail_time:
		_ages.remove_at(_ages.size() - 1)
		_places.remove_at(_places.size() - 1)
	born = minf(born + delta / birth_time, 1.0)
	_breath = fposmod(_breath + delta * breath_rate, 1.0)
	_drift += _places[0].direction_to(trail()[-1]) * flame_speed * delta
	_send()


func _draw() -> void:
	draw_rect(Rect2(-reach, -reach, reach * 2.0, reach * 2.0), Color.WHITE)


## Forgets the path, for when the ball appears in another place.
func restart() -> void:
	_places = [global_position]
	_ages = [0.0]
	_send()


## The fire goes out and only an ember stays, for a ball that waits.
func rest(aim: Vector2) -> void:
	if _burning != null:
		_burning.kill()
	fire = 0.0
	born = 0.0
	_aim = aim
	_breath = 0.0
	%Embers.emitting = false
	restart()


## The ball leaves and strikes its fire: sparks fly back and the tail grows.
func ignite(way: Vector2) -> void:
	born = 1.0
	%Embers.emitting = true
	%Sparks.direction = -way
	%Sparks.restart()
	_burning = create_tween()
	_burning.tween_property(self, "fire", 1.0, ignite_time)


## Middle of the fire, from the ball to the end of the tail.
func trail() -> PackedVector2Array:
	var points := PackedVector2Array()
	var next := 1
	for i in POINTS:
		var age := tail_time * fire * i / (POINTS - 1)
		while next < _ages.size() - 1 and _ages[next] < age:
			next += 1
		var place := _places[0]
		if next < _ages.size():
			var weight := clampf(inverse_lerp(_ages[next - 1], _ages[next], age), 0.0, 1.0)
			place = _places[next - 1].lerp(_places[next], weight)
		points.append(global_position + (place - global_position).limit_length(reach - margin))
	return points


func _send() -> void:
	var shader := material as ShaderMaterial
	var path := trail()
	for i in path.size():
		path[i] -= global_position
	shader.set_shader_parameter("path", path)
	shader.set_shader_parameter("drift", _drift)
	shader.set_shader_parameter("is_ember", is_zero_approx(fire))
	shader.set_shader_parameter("aim", _aim)
	shader.set_shader_parameter("born", born)
	shader.set_shader_parameter("breath", 0.5 - 0.5 * cos(_breath * TAU))

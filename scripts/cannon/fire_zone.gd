class_name FireZone
extends Node2D
## A stretch of rail that a dragon closes with fire. First it is marked, and then it burns.

signal lit
## The dragon shuts its mouth. The rail goes on burning.
signal spread_out
## A cart is inside the fire.
signal touched(fire: FireZone)

@export_custom(PROPERTY_HINT_NONE, "suffix:px") var length := 92.0
## A cart can go this far into the edge of the fire.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var mercy := 10.0

@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var warn_time := 1.0
## The marks blink at the end of the warning.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var blink_time := 0.4
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var jet_time := 0.5
## Time that the flames take to get to the rail.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var reach_time := 0.15
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var burn_time := 2.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var end_time := 0.35

@export_group("Marks")
## Colors of the player in danger, the left one first.
@export var colors: Array[Color] = [Color("e8664c"), Color("58a8d8")]
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var dot_distance := 14.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var dot_size := 4.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var dot_speed := 30.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var blink := 0.1

@export_group("Light")
@export_range(0.0, 1.0, 0.05) var light_energy := 0.6

var cart: Cart
## Mouth of the dragon.
var source: Node2D

var _age := 0.0
var _has_spread := false


func _ready() -> void:
	%Marks.draw.connect(_draw_marks)
	%Light.hide()
	%Top.position.y = -length / 2.0
	%Bottom.position.y = length / 2.0
	for mark: AnimatedSprite2D in [%Top, %Bottom]:
		mark.play(&"left" if cart.side < 0 else &"right")


func _physics_process(delta: float) -> void:
	_age += delta
	if %Marks.visible and _age >= warn_time:
		%Marks.hide()
		lit.emit()
	%Light.visible = _age >= warn_time + reach_time
	if not _has_spread and _age >= warn_time + jet_time:
		_has_spread = true
		spread_out.emit()
	if is_burning() and cart.is_working() and reaches(cart.global_position.y, cart.half_height() - mercy):
		touched.emit(self)
	if _age >= _end() + end_time:
		queue_free()
	%Marks.queue_redraw()
	queue_redraw()


## Whether something of this size is in the stretch.
func reaches(height: float, half_size: float) -> bool:
	return absf(height - global_position.y) < length / 2.0 + half_size


func is_burning() -> bool:
	return _age >= warn_time + reach_time and _age < _end()


## Nobody else attacks this player until the fire has spread.
func is_opening() -> bool:
	return _age < warn_time + jet_time


func put_out() -> void:
	if _age < warn_time:
		queue_free()
	_age = maxf(_age, _end())


func _end() -> float:
	return warn_time + reach_time + burn_time


func _draw() -> void:
	if _age < warn_time:
		return
	var since := _age - warn_time
	var left := _end() + end_time - _age
	var mouth := to_local(source.global_position) if is_instance_valid(source) else Vector2.ZERO
	var jet := clampf(minf(since / 0.12, (jet_time - since) / 0.12), 0.0, 1.0)
	var fire := material as ShaderMaterial
	fire.set_shader_parameter(&"mouth", mouth)
	fire.set_shader_parameter(&"jet", jet)
	fire.set_shader_parameter(&"jet_length", clampf(since / reach_time, 0.0, 1.0))
	fire.set_shader_parameter(&"half_length", length / 2.0 * clampf((since - reach_time) / (jet_time - reach_time), 0.0, 1.0))
	fire.set_shader_parameter(&"strength", clampf(minf((since - reach_time) / 0.1, left / end_time), 0.0, 1.0))
	fire.set_shader_parameter(&"clock", since)
	%Light.energy = light_energy * clampf(left / end_time, 0.0, 1.0)
	var area := Rect2(-40.0, -length / 2.0 - 40.0, 80.0, length + 70.0)
	if jet > 0.0:
		area = area.merge(Rect2(mouth, Vector2.ZERO).grow(30.0))
	draw_rect(area, Color.WHITE)


## The same dots as the other warnings: from the dragon to the rail, and between both ends of the stretch.
func _draw_marks() -> void:
	var is_on := _age < warn_time - blink_time or fmod(_age, blink * 2.0) < blink
	%Top.visible = is_on
	%Bottom.visible = is_on
	if not is_on:
		return
	if is_instance_valid(source):
		_dotted(to_local(source.global_position), Vector2.ZERO)
	_dotted(Vector2.ZERO, %Top.position)
	_dotted(Vector2.ZERO, %Bottom.position)


func _dotted(from: Vector2, to: Vector2) -> void:
	var place := fmod(_age * dot_speed, dot_distance)
	while place < from.distance_to(to) - dot_size:
		var at := from.move_toward(to, place)
		%Marks.draw_rect(Rect2((at - Vector2.ONE * dot_size / 2.0).round(), Vector2.ONE * dot_size), colors[0 if cart.side < 0 else 1])
		place += dot_distance

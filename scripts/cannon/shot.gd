class_name Shot
extends Node2D
## One cannon ball, from the moment someone aims with it. It shows where it will land.

signal arrived(shot: Shot)
## Something in the court was in the way.
signal blocked(shot: Shot, obstacle: Obstacle)

enum Stage { AIMING, LOCKED, FLYING }

@export_group("Flight")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var speed := 560.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var shortest_flight := 0.7
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var radius := 7.0

## How high it flies over the floor. A bomb goes over the obstacles, and a straight shot stays at 0.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var arc := 0.0
## It never goes up or down: it flies along the height from where it leaves.
@export var is_level := false

@export_group("Warning")
## Colors of the player in danger, the left one first.
@export var colors: Array[Color] = [Color("e8664c"), Color("58a8d8")]
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var dot_distance := 14.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var dot_size := 4.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var dot_speed := 30.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var blink := 0.1
## The ring closes on the target as the ball arrives.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var ring_from := 46.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var ring_to := 12.0
@export var ring_dots := 20

@export_group("Trail")
@export var trail_colors: Array[Color] = [Color("978c93"), Color("756b78"), Color("574e62"), Color("332c42")]
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var trail_distance := 9.0
@export var shadow_color := Color("1f1a2b")

var stage := Stage.AIMING
## Scene that it comes from, to send back another one like it.
var scene: PackedScene
var cart: Cart
var from := Vector2.ZERO
var to := Vector2.ZERO
## Time until it arrives. Before the shot, it does not count yet.
var time_left := INF
## The other cannons wait until this one has shot.
var goes_first := false
## Whether it can go back to aiming when another shot comes first.
var can_wait := true

var _flight_time := 0.0
var _clock := 0.0


func _ready() -> void:
	%Target.play(&"left" if cart.side < 0 else &"right")


func _physics_process(delta: float) -> void:
	_clock += delta
	if stage == Stage.FLYING:
		time_left -= delta
		if arc <= 0.0:
			_meet_obstacles()
		if time_left <= 0.0 and is_physics_processing():
			set_physics_process(false)
			arrived.emit(self)
	var is_on := stage != Stage.LOCKED or fmod(_clock, blink * 2.0) < blink
	%Target.visible = is_on
	%Target.position = to.round()
	%Bullet.visible = stage == Stage.FLYING
	%Bullet.position = (bullet() - Vector2(0.0, height())).round()
	%Bullet.flip_h = is_level and to.x < from.x
	queue_redraw()


func _draw() -> void:
	var color := colors[0 if cart.side < 0 else 1]
	var way := to - from
	if %Target.visible and arc <= 0.0:
		var step := way.normalized()
		var place := fmod(_clock * dot_speed, dot_distance)
		if stage == Stage.FLYING:
			place += snappedf(from.distance_to(bullet()), dot_distance)
		while place < way.length() - ring_to:
			_dot(from + step * place, dot_size, color)
			place += dot_distance
	if stage != Stage.FLYING:
		return
	if arc > 0.0:
		# Its shadow on the floor, smaller when it is high.
		var size := lerpf(16.0, 8.0, height() / arc)
		draw_rect(Rect2((bullet() - Vector2(size, size / 2.0) / 2.0).round(), Vector2(size, size / 2.0).round()), shadow_color)
	for i in trail_colors.size() if arc <= 0.0 else 0:
		var behind := bullet() - way.normalized() * trail_distance * (i + 1)
		if from.distance_to(bullet()) > trail_distance * (i + 1):
			_dot(behind, 6.0 - i, trail_colors[i])
	var ring := lerpf(ring_to, ring_from, clampf(time_left / _flight_time, 0.0, 1.0))
	for i in ring_dots:
		_dot(to + Vector2.from_angle(TAU * i / ring_dots) * ring, 2.0, color)


func aim(at: Vector2) -> void:
	from = at
	to = Vector2(cart.front(), at.y if is_level else cart.global_position.y)
	if arc > 0.0:
		to = cart.global_position


func fire(least_time := 0.0) -> void:
	stage = Stage.FLYING
	_flight_time = maxf(maxf(from.distance_to(to) / speed, shortest_flight), least_time)
	time_left = _flight_time


func bullet() -> Vector2:
	if stage != Stage.FLYING:
		return from
	return to.lerp(from, clampf(time_left / _flight_time, 0.0, 1.0))


## How high it is over the floor now.
func height() -> float:
	if stage != Stage.FLYING:
		return 0.0
	return sin(clampf(time_left / _flight_time, 0.0, 1.0) * PI) * arc


## Whether the cart is still where the ball lands.
func reaches_cart() -> bool:
	return cart.is_working() and absf(cart.global_position.y - to.y) < cart.half_height() + radius


func _meet_obstacles() -> void:
	for obstacle: Obstacle in get_tree().get_nodes_in_group(&"obstacles"):
		if obstacle.stops(bullet(), radius):
			set_physics_process(false)
			blocked.emit(self, obstacle)
			return


func _dot(at: Vector2, size: float, color: Color) -> void:
	draw_rect(Rect2((at - Vector2.ONE * size / 2.0).round(), Vector2.ONE * size), color)

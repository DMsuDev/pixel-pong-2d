extends Node2D
## Scenery: the chosen map with two carts that play alone and a train that gets in the way. It is not the real match.

const COURT_TOP := 140.0
const COURT_BOTTOM := 438.0
const MIDDLE := Vector2(480, 290)

@export var effect_scene: PackedScene
@export var hit_cue: SoundCue
## Plays no sound for the hits.
@export var quiet := true

@export_group("Maps")
## Maps and the gate of each one. The match uses the same list.
@export var maps: MapList
## The map goes dark, changes and lights up again.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var darken_time := 0.12
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var light_time := 0.3
## With the random map, time that each one stays.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var random_wait := 1.6

@export_group("Speeds")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var ball_speed := 330.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var cart_speed := 230.0

var is_train_passing: bool:
	get:
		return %Train.is_passing

var _ball_velocity := Vector2.ZERO
var _map := 0
var _map_change: Tween


func _ready() -> void:
	_serve(-1.0)


func _process(delta: float) -> void:
	_move_ball(delta)
	_move_cart(%CartRed, -1.0, delta)
	_move_cart(%CartBlue, 1.0, delta)
	(%Map.get_child(0) as Arena).pull_chains(%CartRed.position.y, %CartBlue.position.y)


## Shows a map of the list. With RANDOM_MAP they take turns.
func show_map(map: int) -> void:
	var next := (_map + 1) % maps.scenes.size() if map == MatchSetup.RANDOM_MAP else map
	if _map_change != null:
		_map_change.kill()
	if next == _map and %Map.modulate == Color.WHITE:
		return
	_map_change = create_tween()
	_map_change.tween_property(%Map, "modulate", Color.BLACK, darken_time)
	_map_change.tween_callback(_put_map.bind(next))
	_map_change.tween_property(%Map, "modulate", Color.WHITE, light_time)
	if map == MatchSetup.RANDOM_MAP:
		_map_change.tween_interval(random_wait)
		_map_change.tween_callback(show_map.bind(map))


## The maps stop taking turns and the one in sight stays.
func keep_map() -> void:
	show_map(_map)


func shake(pixels: float) -> void:
	%Camera.shake(pixels)


## The red cart throws the ball to a place of the screen. Returns when it arrives.
func throw_ball(to: Vector2, seconds: float) -> void:
	set_process(false)
	%CartRed.play(&"parry")
	Audio.play(hit_cue)
	var from: Vector2 = %CartRed.position + Vector2(30, 0)
	%Ball.position = from
	%Ball.restart()
	var tween := create_tween()
	tween.tween_property(%Ball, "position", to, seconds)
	await tween.finished
	add_effect(&"impact", to)
	_serve(1.0)
	set_process(true)


func add_effect(effect: StringName, at: Vector2) -> void:
	var sprite: AnimatedSprite2D = effect_scene.instantiate()
	sprite.position = at
	add_child(sprite)
	sprite.start(effect)


func _put_map(map: int) -> void:
	_map = map
	%Map.get_child(0).free()
	%Map.add_child(maps.scenes[map].instantiate())


func _serve(side: float) -> void:
	%Ball.position = MIDDLE
	%Ball.restart()
	_ball_velocity = Vector2(side * ball_speed, randf_range(-120, 120))


func _move_ball(delta: float) -> void:
	var ball: Node2D = %Ball
	ball.position += _ball_velocity * delta
	if (ball.position.y < COURT_TOP and _ball_velocity.y < 0) or (ball.position.y > COURT_BOTTOM and _ball_velocity.y > 0):
		_ball_velocity.y *= -1
	var side := signf(_ball_velocity.x)
	var cart: AnimatedSprite2D = %CartRed if side < 0 else %CartBlue
	if (ball.position.x - (cart.position.x - side * 30)) * side > 0:
		_ball_velocity = Vector2(-side * ball_speed, clampf(_ball_velocity.y + randf_range(-140, 140), -260, 260))
		cart.play(&"parry")
		_hit()
	elif is_train_passing and absf(ball.position.x - MIDDLE.x) < 42 and signf(MIDDLE.x - ball.position.x) == side \
			and ball.position.y > %Train.position.y and ball.position.y < %Train.position.y + %Train.length:
		_ball_velocity.x *= -1
		_hit()


func _hit() -> void:
	add_effect(&"impact", %Ball.position)
	if not quiet:
		Audio.play(hit_cue)


func _move_cart(cart: AnimatedSprite2D, side: float, delta: float) -> void:
	var wanted: float = %Ball.position.y
	if signf(_ball_velocity.x) != side:
		wanted = lerpf(MIDDLE.y, wanted, 0.3)
	cart.position.y += clampf((wanted - cart.position.y) * 7, -cart_speed, cart_speed) * delta
	if not cart.is_playing():
		cart.play(&"idle")

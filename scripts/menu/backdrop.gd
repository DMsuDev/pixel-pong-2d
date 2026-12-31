extends Node2D
## Scenery: the tavern with two carts that play alone and a train that gets in the way. It is not the real match.

const BALL_DIRECTIONS := 32
const COURT_TOP := 140.0
const COURT_BOTTOM := 438.0
const MIDDLE := Vector2(480, 290)

@export var effect_scene: PackedScene
@export var hit_cue: SoundCue
## Plays no sound for the hits.
@export var quiet := true

@export_group("Speeds")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var ball_speed := 330.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var cart_speed := 230.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var train_speed := 300.0

@export_group("Train")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var first_train := 6.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var train_wait := 13.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var train_length := 532.0

@export_group("Shake")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var shake_fade := 9.0

var is_train_passing := false

var _ball_velocity := Vector2.ZERO
var _next_train := 0.0
var _smoke := 0.0
var _shake := 0.0


func _ready() -> void:
	_next_train = first_train
	_serve(-1.0)


func _process(delta: float) -> void:
	_move_ball(delta)
	_move_cart(%CartRed, -1.0, delta)
	_move_cart(%CartBlue, 1.0, delta)
	_move_train(delta)
	_shake = move_toward(_shake, 0.0, shake_fade * delta)
	%Camera.offset = (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake).round()


func shake(pixels: float) -> void:
	_shake = maxf(_shake, pixels * Settings.current.camera_shake)


## The red cart throws the ball to a place of the screen. Returns when it arrives.
func throw_ball(to: Vector2, seconds: float) -> void:
	set_process(false)
	%CartRed.play(&"parry")
	Audio.play(hit_cue)
	var from: Vector2 = %CartRed.position + Vector2(30, 0)
	%Ball.position = from
	_turn_ball(to - from)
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


func _serve(side: float) -> void:
	%Ball.position = MIDDLE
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
			and ball.position.y > %Train.position.y and ball.position.y < %Train.position.y + train_length:
		_ball_velocity.x *= -1
		_hit()
	_turn_ball(_ball_velocity)


func _hit() -> void:
	add_effect(&"impact", %Ball.position)
	if not quiet:
		Audio.play(hit_cue)


## The ball is drawn in 32 directions, so it is never rotated.
func _turn_ball(direction: Vector2) -> void:
	var index := posmod(roundi(direction.angle() / TAU * BALL_DIRECTIONS), BALL_DIRECTIONS)
	%Ball.play("dir%02d" % index)


func _move_cart(cart: AnimatedSprite2D, side: float, delta: float) -> void:
	var wanted: float = %Ball.position.y
	if signf(_ball_velocity.x) != side:
		wanted = lerpf(MIDDLE.y, wanted, 0.3)
	cart.position.y += clampf((wanted - cart.position.y) * 7, -cart_speed, cart_speed) * delta
	if not cart.is_playing():
		cart.play(&"idle")


func _move_train(delta: float) -> void:
	if not is_train_passing:
		_next_train -= delta
		if _next_train > 0:
			return
		is_train_passing = true
		%Train.position.y = -train_length - 20
	%Train.visible = true
	%Train.position.y += train_speed * delta
	_smoke -= delta
	if _smoke <= 0:
		_smoke = 0.12
		add_effect(&"smoke", %Train.position + Vector2(randf_range(-6, 6), train_length - 60))
	if %Train.position.y > get_viewport_rect().size.y + 20:
		is_train_passing = false
		%Train.visible = false
		_next_train = train_wait

class_name Ball
extends CharacterBody2D
## Bounces on everything. Where it touches a cart decides its new angle.

signal cart_hit(cart: Cart, parried: bool)
## A wall or anything else without its own answer.
signal wall_hit
signal train_hit(car: TrainCar)

const MAX_BOUNCES := 4
## Physics layers of the carts. The ball only touches the ones it moves toward.
const LEFT_CARTS := 2
const RIGHT_CARTS := 3
const TRAIN := 4

@export_group("Speed")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var start_speed := 380.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var max_speed := 800.0
## Part of its speed that the ball gains with each cart.
@export_range(0.0, 1.0, 0.01) var hit_gain := 0.05
@export_range(0.0, 1.0, 0.01) var parry_gain := 0.25

@export_group("Angle")
## Angle from the end of a cart. The middle sends the ball straight.
@export_range(0.0, 80.0, 1.0, "radians_as_degrees") var max_angle := deg_to_rad(55.0)
@export_range(0.0, 80.0, 1.0, "radians_as_degrees") var serve_angle := deg_to_rad(20.0)
## How far down the front of the engine throws the ball. At 0 it leaves straight to the side.
@export_range(0.0, 80.0, 1.0, "radians_as_degrees") var run_over_angle := deg_to_rad(30.0)
## The ball never leaves an obstacle or an explosion steeper than this, so it always crosses the court.
@export_range(0.0, 89.0, 1.0, "radians_as_degrees") var steepest := deg_to_rad(65.0)

@export_group("Fire")
## Leans the fire of a waiting ball away from the side it will go to.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var waiting_lean := 130.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var straighten_time := 0.15

var speed := 0.0
## Side of the last cart that touched it, or 0 after a serve.
var last_side := 0


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not get_collision_mask_value(TRAIN):
		set_collision_mask_value(TRAIN, not _is_over_train())
	var motion := velocity * delta
	for i in MAX_BOUNCES:
		set_collision_mask_value(LEFT_CARTS, velocity.x < 0.0)
		set_collision_mask_value(RIGHT_CARTS, velocity.x > 0.0)
		# A cart can also reach the ball from the side, and that counts as a hit.
		var collision := move_and_collide(motion, false, safe_margin, true)
		if collision == null:
			break
		_bounce(collision)
		motion = velocity.normalized() * collision.get_remainder().length()


## Leaves the ball still, with its fire showing the side it will go to: -1 is left, 1 is right.
func place(at: Vector2, side: float) -> void:
	set_physics_process(false)
	position = at
	speed = start_speed
	last_side = 0
	show()
	velocity = Vector2(side, 0.0)
	%Flame.lean = Vector2(-side * waiting_lean, 0.0)
	%Flame.restart()


func serve() -> void:
	velocity = Vector2.from_angle(randf_range(-serve_angle, serve_angle)) * Vector2(signf(velocity.x), 1.0) * speed
	# It can leave from the top of a passing train.
	set_collision_mask_value(TRAIN, false)
	straighten()
	set_physics_process(true)


## The fire stops leaning, because now the movement shows where the ball goes.
func straighten() -> void:
	create_tween().tween_property(%Flame, "lean", Vector2.ZERO, straighten_time)


## Out of the court until the next serve.
func leave() -> void:
	set_physics_process(false)
	hide()


## Sends it another way at the same speed.
func deflect(way: Vector2) -> void:
	velocity = _not_too_steep(way) * speed


func gain(share: float) -> void:
	speed = minf(speed * (1.0 + share), max_speed)
	velocity = velocity.normalized() * speed


## Turns a little toward a place.
func turn_to(way: Vector2, most: float) -> void:
	velocity = Vector2.from_angle(rotate_toward(velocity.angle(), way.angle(), most)) * speed


## From 0 at the starting speed to 1 at the maximum.
func heat() -> float:
	return clampf(inverse_lerp(start_speed, max_speed, speed), 0.0, 1.0)


func radius() -> float:
	return (%Shape.shape as CircleShape2D).radius


func _bounce(collision: KinematicCollision2D) -> void:
	var cart := collision.get_collider() as Cart
	var car := collision.get_collider() as TrainCar
	if cart != null:
		var parried := cart.take_ball()
		last_side = cart.side
		speed = minf(speed * (1.0 + (parry_gain if parried else hit_gain)), max_speed)
		var offset := (global_position.y - cart.global_position.y) / (cart.half_height() + radius())
		var angle := clampf(offset, -1.0, 1.0) * max_angle
		velocity = Vector2(-cart.side * cos(angle), sin(angle)) * speed
		cart_hit.emit(cart, parried)
	elif car != null and collision.get_normal().y > 0.5:
		# Run over by the engine: it jumps over the train to the side, so it is never crushed against a wall.
		set_collision_mask_value(TRAIN, false)
		velocity = Vector2(signf(velocity.x) * cos(run_over_angle), sin(run_over_angle)) * speed
		car.take_ball(self)
		train_hit.emit(car)
	elif velocity.dot(collision.get_normal()) < 0.0:
		var way := velocity.bounce(collision.get_normal())
		var body := collision.get_collider()
		if body.has_method(&"take_ball"):
			deflect(way)
			body.take_ball(self)
			if car != null:
				train_hit.emit(car)
		else:
			velocity = way.normalized() * speed
			wall_hit.emit()


func _not_too_steep(way: Vector2) -> Vector2:
	var side := signf(way.x) if not is_zero_approx(way.x) else signf(velocity.x)
	var angle := clampf(atan2(way.y, absf(way.x)), -steepest, steepest)
	return Vector2(side * cos(angle), sin(angle))


func _is_over_train() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = %Shape.shape
	query.transform = global_transform
	query.collision_mask = 1 << (TRAIN - 1)
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

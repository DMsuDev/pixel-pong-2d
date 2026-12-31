class_name Ball
extends CharacterBody2D
## Bounces on everything. Where it touches a cart decides its new angle.

signal cart_hit(cart: Cart, parried: bool)
signal wall_hit

const MAX_BOUNCES := 4
## Physics layers of the carts. The ball only touches the ones it moves toward.
const LEFT_CARTS := 2
const RIGHT_CARTS := 3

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

@export_group("Fire")
## Leans the fire of a waiting ball away from the side it will go to.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var waiting_lean := 130.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var straighten_time := 0.15

var speed := 0.0


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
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
	velocity = Vector2(side, 0.0)
	%Flame.lean = Vector2(-side * waiting_lean, 0.0)
	%Flame.restart()


func serve() -> void:
	velocity = Vector2.from_angle(randf_range(-serve_angle, serve_angle)) * Vector2(signf(velocity.x), 1.0) * speed
	create_tween().tween_property(%Flame, "lean", Vector2.ZERO, straighten_time)
	set_physics_process(true)


## From 0 at the starting speed to 1 at the maximum.
func heat() -> float:
	return clampf(inverse_lerp(start_speed, max_speed, speed), 0.0, 1.0)


func _bounce(collision: KinematicCollision2D) -> void:
	var cart := collision.get_collider() as Cart
	if cart != null:
		var parried := cart.take_ball()
		speed = minf(speed * (1.0 + (parry_gain if parried else hit_gain)), max_speed)
		var offset := (global_position.y - cart.global_position.y) / (cart.half_height() + _radius())
		var angle := clampf(offset, -1.0, 1.0) * max_angle
		velocity = Vector2(-cart.side * cos(angle), sin(angle)) * speed
		cart_hit.emit(cart, parried)
	elif velocity.dot(collision.get_normal()) < 0.0:
		velocity = velocity.bounce(collision.get_normal())
		wall_hit.emit()


func _radius() -> float:
	return (%Shape.shape as CircleShape2D).radius

class_name AiController
extends Node
## Steers a team by guessing where the ball will arrive. It also avoids the cannon balls.

@export var team: Team
@export var shots: Shots
@export var level: AiLevel

@export_group("Court")
## The walls that the ball bounces on.
@export var top_wall: CollisionShape2D
@export var bottom_wall: CollisionShape2D

@export_group("Style")
## Hits away from the middle of the cart on purpose, to send the ball up or down.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var aim := 20.0
## Extra space it leaves when it moves out of the way of a cannon ball.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var dodge_margin := 14.0

var _ball: Ball
var _heading := Vector2.ZERO
var _time_to_react := 0.0
var _target := 0.0
var _will_parry := false

var _shot: Shot
var _shot_reaction := 0.0
var _will_parry_shot := false
var _will_dodge := false

var _fire: FireZone
var _fire_reaction := 0.0
var _will_leave_fire := false


func _ready() -> void:
	_target = _middle()


## Highest and lowest place of the middle of a ball of that radius.
func limits(radius: float) -> Vector2:
	return Vector2(_face(top_wall, 1.0) + radius, _face(bottom_wall, -1.0) - radius)


func _physics_process(delta: float) -> void:
	var carts := team.working_carts()
	if carts.is_empty():
		return
	var cart := carts[0]
	_ball = _next_ball(cart)
	# The walls only turn the vertical speed around, and the guess already counts on them.
	var heading := Vector2(_ball.velocity.x, absf(_ball.velocity.y)) if _ball != null else Vector2.ZERO
	if not heading.is_equal_approx(_heading):
		_heading = heading
		_time_to_react = level.reaction
	if _time_to_react > 0.0:
		_time_to_react -= delta
		if _time_to_react <= 0.0:
			_decide(cart)
	var place := _target
	if _ball == null:
		place = _power_up_height(cart, place)
	_watch_shots(delta)
	if _will_dodge:
		place = _for_cart(cart, _shot.cart, place, _safe_height)
	_watch_fire(delta)
	if _will_leave_fire:
		place = _for_cart(cart, _fire.cart, place, _height_out_of_fire)
	# The mirror cart moves the other way.
	team.steering = cart.steering_to(place) * (1.0 if cart == team.cart else -1.0)
	if _will_parry and _time_to_arrive(_ball, cart) < cart.parry_window / 2.0:
		_will_parry = false
		team.parry()
	if _will_parry_shot and _shot.time_left < cart.parry_window / 2.0:
		_will_parry_shot = false
		team.parry()


func _decide(cart: Cart) -> void:
	_will_parry = false
	_target = _middle()
	if _ball == null:
		return
	var ends := limits(_ball.radius())
	var fall := _ball.position.y + _ball.velocity.y * _time_to_arrive(_ball, cart)
	var mistake := randf_range(-1.0, 1.0) * level.error * _ball.speed / _ball.start_speed
	_target = ends.x + pingpong(fall - ends.x, ends.y - ends.x) + mistake + randf_range(-aim, aim)
	_will_parry = randf() < level.parry_chance


func _middle() -> float:
	var ends := limits(0.0)
	return (ends.x + ends.y) / 2.0


## Height of the side of a wall that looks at the court.
func _face(wall: CollisionShape2D, toward: float) -> float:
	return wall.global_position.y + toward * (wall.shape as RectangleShape2D).size.y / 2.0


## The ball that will arrive first, or null when none is coming.
func _next_ball(cart: Cart) -> Ball:
	var next: Ball = null
	for ball: Ball in get_tree().get_nodes_in_group(&"balls"):
		if _time_to_arrive(ball, cart) < _time_to_arrive(next, cart):
			next = ball
	return next


func _time_to_arrive(ball: Ball, cart: Cart) -> float:
	if ball == null or not ball.is_physics_processing() or ball.velocity.x * cart.side <= 0.0:
		return INF
	return (cart.front() - ball.position.x) / ball.velocity.x


func _power_up_height(cart: Cart, place: float) -> float:
	for power_up: PowerUp in get_tree().get_nodes_in_group(&"power_ups"):
		if power_up.velocity.x * cart.side > 0.0:
			return power_up.position.y
	return place


## Decides once for each cannon ball, after the same time to react as with the ball.
func _watch_shots(delta: float) -> void:
	var shot := shots.danger(team.cart.side)
	# A freed shot also counts as null.
	if shot == null or shot != _shot:
		_shot = shot
		_shot_reaction = level.reaction
		_will_parry_shot = false
		_will_dodge = false
	if _shot == null or _shot_reaction <= 0.0:
		return
	_shot_reaction -= delta
	if _shot_reaction <= 0.0:
		_will_parry_shot = randf() < level.parry_chance
		_will_dodge = not _will_parry_shot and randf() < level.dodge_chance


## The nearest height to the wanted one where the cannon ball does not reach the cart.
func _safe_height(cart: Cart, wanted: float) -> float:
	var reach := cart.half_height() + _shot.radius + dodge_margin
	if absf(wanted - _shot.to.y) >= reach:
		return wanted
	var way := 1.0 if wanted > _shot.to.y else -1.0
	if _shot.to.y + way * reach > cart.rail_bottom or _shot.to.y + way * reach < cart.rail_top:
		way *= -1.0
	return _shot.to.y + way * reach


## Asks for a safe place for the cart in danger. When it is the mirror one, both ends of the rail change places.
func _for_cart(cart: Cart, in_danger: Cart, place: float, safe: Callable) -> float:
	if in_danger == cart:
		return safe.call(cart, place)
	var ends := cart.rail_top + cart.rail_bottom
	return ends - safe.call(in_danger, ends - place)


## Decides once for each fire, after its time to react.
func _watch_fire(delta: float) -> void:
	var fire: FireZone = null
	for one: FireZone in get_tree().get_nodes_in_group(&"fires"):
		if one.cart.side == team.cart.side:
			fire = one
	if fire == null or fire != _fire:
		_fire = fire
		_fire_reaction = level.reaction
		_will_leave_fire = false
	if _fire == null or _fire_reaction <= 0.0:
		return
	_fire_reaction -= delta
	if _fire_reaction <= 0.0:
		_will_leave_fire = randf() < level.dodge_chance


## The nearest height to the wanted one without going into the fire. It stays on its side of it.
func _height_out_of_fire(cart: Cart, wanted: float) -> float:
	var reach := cart.half_height() + _fire.length / 2.0 + dodge_margin
	var here := cart.global_position.y
	var way := 1.0 if here > _fire.global_position.y else -1.0
	var edge := _fire.global_position.y + way * reach
	if edge > cart.rail_bottom or edge < cart.rail_top:
		way *= -1.0
		edge = _fire.global_position.y + way * reach
	return maxf(wanted, edge) if way > 0.0 else minf(wanted, edge)

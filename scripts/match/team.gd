class_name Team
extends Node2D
## One player: its cart, the mirror cart of the inner rail and the power-ups that are working.

signal power_started(kind: StringName)
signal power_ended(kind: StringName)
## A cannon ball destroyed the cart of the power-up, and its rail with it.
signal mirror_lost(at: Vector2)

@export var cart: Cart
## Cart of the inner rail. It moves opposite to the other one.
@export var mirror_cart: Cart
@export var shield_wall: ShieldWall

@export_group("Power-ups")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var power_time := 6.0
@export_range(1.0, 3.0, 0.05) var boost_scale := 1.5
## Speed of the carts while the rival freezes them.
@export_range(0.1, 1.0, 0.05) var freeze_scale := 0.5
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var magnet_reach := 190.0
## How much the magnet turns the ball in a second.
@export_range(0.0, 720.0, 5.0, "radians_as_degrees") var magnet_turn := deg_to_rad(150.0)

## Wanted direction of the cart, from -1 (up) to 1 (down).
var steering := 0.0
## The map has mirror rails, so the second cart is always there.
var always_mirror := false:
	set(value):
		always_mirror = value
		_update_mirror()

## How far down the carts have pulled the chain of the second rail.
var chain_travel := 0.0

## Cart that pulls the chain now, and where it was.
var _puller: Cart
var _puller_y := 0.0
## Time left of each power-up that is working.
var _powers: Dictionary[StringName, float] = {}


func _ready() -> void:
	cart.came_back.connect(_line_up.bind(cart, mirror_cart))
	mirror_cart.broke.connect(_lose_mirror)
	mirror_cart.came_back.connect(_line_up.bind(mirror_cart, cart))
	_update()


func _physics_process(delta: float) -> void:
	cart.steering = steering
	mirror_cart.steering = -steering
	_pull_chain()
	for kind: StringName in _powers.keys():
		_powers[kind] -= delta
		if _powers[kind] <= 0.0:
			_end(kind)
	if has_power(&"magnet"):
		_attract(delta)


func parry() -> void:
	for one in working_carts():
		one.parry()


## Carts that are in the match and not broken, the main one first.
func working_carts() -> Array[Cart]:
	var carts: Array[Cart] = [cart, mirror_cart]
	return carts.filter(func(one: Cart) -> bool: return one.is_working())


func start_power(kind: StringName) -> void:
	_powers[kind] = power_time
	_update()
	power_started.emit(kind)


func has_power(kind: StringName) -> bool:
	return _powers.has(kind)


func power_left(kind: StringName) -> float:
	return _powers.get(kind, 0.0)


## Spends the shield, if there is one, to stop a goal or an attack.
func use_shield(at: float) -> bool:
	if not has_power(&"shield"):
		return false
	shield_wall.shatter(at)
	_end(&"shield")
	return true


func _end(kind: StringName) -> void:
	_powers.erase(kind)
	_update()
	power_ended.emit(kind)


func _update() -> void:
	var scale_now := boost_scale if has_power(&"boost") else 1.0
	if has_power(&"freeze"):
		scale_now *= freeze_scale
	for one: Cart in [cart, mirror_cart]:
		one.speed_scale = scale_now
		one.is_big = has_power(&"grow")
		one.is_frozen = has_power(&"freeze")
	if has_power(&"shield"):
		shield_wall.rise()
	else:
		shield_wall.sink()
	_update_mirror()


func _update_mirror() -> void:
	var is_wanted := always_mirror or has_power(&"mirror")
	if is_wanted and not mirror_cart.is_present:
		_line_up(mirror_cart, cart)
	mirror_cart.is_present = is_wanted


## The rail of a power-up goes away with its cart. The one of a map stays.
func _lose_mirror() -> void:
	if has_power(&"mirror") and not always_mirror:
		mirror_lost.emit(mirror_cart.global_position)
		_end(&"mirror")


## Both carts mirror each other again after one of them was broken.
func _line_up(back: Cart, other: Cart) -> void:
	if other.is_working():
		back.position.y = back.rail_top + back.rail_bottom - other.position.y


func _pull_chain() -> void:
	var carts := working_carts()
	var puller: Cart = null if carts.is_empty() else carts[0]
	# Another cart takes over from its own place, so the chain never jumps.
	if puller != null and puller == _puller:
		chain_travel += (puller.position.y - _puller_y) * (1.0 if puller == cart else -1.0)
	_puller = puller
	_puller_y = 0.0 if puller == null else puller.position.y


func _attract(delta: float) -> void:
	for ball: Ball in get_tree().get_nodes_in_group(&"balls"):
		if not ball.is_physics_processing() or ball.velocity.x * cart.side <= 0.0:
			continue
		for one in working_carts():
			var way := one.global_position - ball.global_position
			if way.length() < magnet_reach and way.x * cart.side > 0.0:
				ball.turn_to(way, magnet_turn * delta)
				break

class_name MortarCar
extends WeaponCar
## Two mortars. Each one throws several bombs over everything, to marked places of a rail.

@export_group("Bombs")
@export var bomb_scene: PackedScene
@export var bombs := 3
## Distance between two places. The first one is where the cart is.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var spread := 96.0
## The marks blink this time before the first bomb leaves.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var lock_time := 0.6
## Time between two bombs.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var gap := 0.5

@export_group("Sounds")
@export var aim_cue: SoundCue
@export var shot_cue: SoundCue

## For each side, the bombs that have not left yet.
var _waiting: Dictionary[int, Array] = {-1: [], 1: []}
var _throws: Dictionary[int, Tween] = {}


func refill() -> void:
	super()
	for side: int in _waiting:
		if _throws.has(side):
			_throws[side].kill()
		for bomb: Variant in _waiting[side]:
			if is_instance_valid(bomb):
				bomb.queue_free()
		_waiting[side].clear()
		_gun(side).play(&"idle")


func _attack(side: int, _drift: Vector2) -> bool:
	var shots := _referee()
	if shots == null or not shots.claim(side):
		return false
	var cart: Cart = shots.team_of(side).working_carts().pick_random()
	for height in places_for(cart):
		var bomb := shots.add_shot(bomb_scene, cart)
		bomb.aim(_gun(side).global_position)
		bomb.to.y = height
		bomb.can_wait = false
		bomb.stage = Shot.Stage.LOCKED
		_waiting[side].append(bomb)
	_gun(side).play(&"load")
	Audio.play(aim_cue)
	_throws[side] = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in bombs:
		_throws[side].tween_interval(lock_time if i == 0 else gap)
		_throws[side].tween_callback(_throw.bind(side))
	return true


## Heights of the bombs: first the cart, then to both sides of it, always inside the rail.
func places_for(cart: Cart) -> Array[float]:
	var heights: Array[float] = []
	var middle := clampf(cart.global_position.y, cart.rail_top, cart.rail_bottom)
	var way := 1.0 if randf() < 0.5 else -1.0
	for i in bombs:
		var far := ceilf(i / 2.0) * spread * (way if i % 2 == 1 else -way)
		var height := middle + far
		if height < cart.rail_top or height > cart.rail_bottom:
			# There is no rail there, so it goes farther on the other side.
			height = middle - signf(far) * spread * (bombs - 1 if i == 1 or bombs == 2 else i)
		heights.append(clampf(height, cart.rail_top, cart.rail_bottom))
	return heights


func _throw(side: int) -> void:
	var bomb: Variant = _waiting[side].pop_front()
	var shots := _referee()
	if not is_instance_valid(bomb) or shots == null:
		return
	bomb.from = _gun(side).global_position
	bomb.fire()
	shots.on_fired(bomb)
	Audio.play(shot_cue)
	_gun(side).play(&"fire")


func _gun(side: int) -> AnimatedSprite2D:
	return %LeftGun if side < 0 else %RightGun

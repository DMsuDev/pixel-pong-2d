class_name BallistaCar
extends WeaponCar
## Two ballistas. Each one marks a height, and its bolt leaves straight when the car gets there.

@export_group("Bolt")
@export var bolt_scene: PackedScene
## The line is seen at least this time before the bolt leaves.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var warn_time := 1.0
## From the middle of the car to the tip of the bolt.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var barrel := 34.0

@export_group("Sounds")
@export var aim_cue: SoundCue
@export var shot_cue: SoundCue

## For each side, the bolt that waits until the car is at its height.
var _marked: Dictionary[int, Variant] = {}


func refill() -> void:
	super()
	for side: int in _marked:
		if is_instance_valid(_marked[side]):
			_marked[side].queue_free()
	_marked.clear()
	%LeftGun.play(&"idle")
	%RightGun.play(&"idle")


func _attack(side: int, drift: Vector2) -> bool:
	var gun: AnimatedSprite2D = %LeftGun if side < 0 else %RightGun
	var shots := _referee()
	if _marked.has(side):
		var bolt: Variant = _marked[side]
		if is_instance_valid(bolt) and gun.global_position.y < bolt.from.y:
			return false
		_marked.erase(side)
		if is_instance_valid(bolt):
			bolt.fire()
			Audio.play(shot_cue)
			gun.play(&"fire")
		return true
	if shots == null or not shots.claim(side):
		return false
	var cart: Cart = shots.team_of(side).working_carts().pick_random()
	# It cannot aim at what the car will pass too soon.
	var soonest := gun.global_position.y + drift.y * warn_time
	var height := maxf(cart.global_position.y, soonest)
	if height > cart.rail_bottom:
		return true
	if height > soonest + drift.y * warn_time * 0.5:
		return false
	var bolt := shots.add_shot(bolt_scene, cart)
	bolt.aim(Vector2(global_position.x + side * barrel, height))
	bolt.can_wait = false
	bolt.stage = Shot.Stage.LOCKED
	_marked[side] = bolt
	Audio.play(aim_cue)
	return false


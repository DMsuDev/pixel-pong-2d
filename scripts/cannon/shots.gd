class_name Shots
extends Node2D
## Referee of the cannons: who is in danger, and what each cannon ball does when it arrives.

@export var left_team: Team
@export var right_team: Team
@export var shot_scene: PackedScene
@export var effects: Effects
@export var camera: ShakeCamera
## Time between two cannon balls that arrive at the same player.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var gap := 0.7

@export_group("Shake")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var shot_shake := 2.5
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var break_shake := 6.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var parry_shake := 3.0

@export_group("Rumble")
@export var landing_rumble: RumbleCue
@export var parry_rumble: RumbleCue
@export var fire_rumble: RumbleCue

@export_group("Sounds")
@export var parry_cue: SoundCue
@export var shield_cue: SoundCue
@export var miss_cue: SoundCue

## Nobody aims when the match is over.
var is_open := true

## Last tick in which a weapon of the train wanted to attack each player.
var _claims: Dictionary[int, int] = {}


func team_of(side: int) -> Team:
	return left_team if side < 0 else right_team


## Starts to aim at a player. Returns null when there is no cart to aim at.
func aim(side: int) -> Shot:
	var carts := team_of(side).working_carts()
	if not is_open or carts.is_empty():
		return null
	return add_shot(shot_scene, carts.pick_random())


## Ends every shot, for the end of the match.
func close() -> void:
	is_open = false
	for shot: Shot in find_children("*", "Shot", false, false):
		shot.queue_free()
	for fire: FireZone in find_children("*", "FireZone", false, false):
		fire.put_out()


## Only one locked or flying shot for each player. The train is only here for a moment, so it goes before the towers.
func can_lock(shot: Shot) -> bool:
	if not _is_quiet(shot.cart.side):
		return false
	return shot.goes_first or not _is_claimed(shot.cart.side) and not find_children("*", "Shot", false, false).any(func(other: Shot) -> bool:
		return other.goes_first and other.stage == Shot.Stage.AIMING and other.cart.side == shot.cart.side)


## A weapon of the train asks for its turn against a player. While it waits, the towers wait too.
func claim(side: int) -> bool:
	_claims[side] = Engine.get_physics_frames()
	return is_open and _is_quiet(side) and not team_of(side).working_carts().is_empty()


## The next cannon ball that a player has to avoid, or null.
func danger(side: int) -> Shot:
	var next: Shot = null
	for shot: Shot in find_children("*", "Shot", false, false):
		if shot.stage != Shot.Stage.AIMING and shot.cart.side == side and not shot.is_queued_for_deletion():
			if next == null or shot.time_left < next.time_left:
				next = shot
	return next


func on_fired(shot: Shot) -> void:
	effects.play(&"muzzle", shot.from)
	camera.shake(shot_shake)


## Fire that closes the stretch of rail where a cart is.
func add_fire(scene: PackedScene, cart: Cart) -> FireZone:
	var fire: FireZone = scene.instantiate()
	fire.cart = cart
	fire.position = Vector2(cart.global_position.x, cart.global_position.y).round()
	fire.touched.connect(_on_fire_touched)
	fire.lit.connect(func() -> void: Rumble.play(fire_rumble, fire.cart.side))
	add_child(fire)
	return fire


func add_shot(scene: PackedScene, cart: Cart) -> Shot:
	var shot: Shot = scene.instantiate()
	shot.scene = scene
	shot.cart = cart
	shot.arrived.connect(_on_arrived)
	shot.blocked.connect(_on_blocked)
	add_child(shot)
	return shot


## Nothing is on its way to this player, so another attack can start.
func _is_quiet(side: int) -> bool:
	return danger(side) == null and not find_children("*", "FireZone", false, false).any(func(fire: FireZone) -> bool:
		return fire.cart.side == side and fire.is_opening())


func _is_claimed(side: int) -> bool:
	return Engine.get_physics_frames() - _claims.get(side, -10) <= 1


func _on_fire_touched(fire: FireZone) -> void:
	var cart := fire.cart
	if cart.is_parrying():
		# It protects, but it gives nothing back, so nobody lives in the fire with one parry after another.
		return
	if team_of(cart.side).use_shield(cart.global_position.y):
		effects.play(&"parry", cart.global_position)
		Audio.play(shield_cue)
		fire.put_out()
	elif cart.take_shot() == Cart.ShotResult.BROKEN:
		effects.blast(&"hit", cart.global_position)
		camera.shake(break_shake)


func _on_arrived(shot: Shot) -> void:
	shot.queue_free()
	if not shot.reaches_cart():
		effects.blast(&"miss", shot.to)
		effects.add_crater(shot.to)
		Audio.play(miss_cue)
		Rumble.play(landing_rumble, shot.cart.side)
		return
	if team_of(shot.cart.side).use_shield(shot.to.y):
		effects.play(&"parry", shot.to)
		Audio.play(shield_cue)
		Rumble.play(landing_rumble, shot.cart.side)
		return
	match shot.cart.take_shot():
		Cart.ShotResult.PARRIED:
			effects.play(&"parry", shot.to)
			camera.shake(parry_shake)
			Audio.play(parry_cue)
			Rumble.play(parry_rumble, shot.cart.side)
			_send_back(shot)
		Cart.ShotResult.BROKEN:
			effects.blast(&"hit", shot.cart.global_position)
			camera.shake(break_shake)
		Cart.ShotResult.SAFE:
			effects.play(&"impact", shot.to)
			Audio.play(miss_cue)
			Rumble.play(landing_rumble, shot.cart.side)


func _on_blocked(shot: Shot, obstacle: Obstacle) -> void:
	shot.queue_free()
	effects.blast(&"hit", obstacle.global_position)
	Audio.play(miss_cue)
	Rumble.play(landing_rumble, shot.cart.side)
	obstacle.break_apart()


func _send_back(shot: Shot) -> void:
	var rival := -shot.cart.side
	var carts := team_of(rival).working_carts()
	if carts.is_empty():
		return
	var last := 0.0
	for other: Shot in find_children("*", "Shot", false, false):
		if other.cart.side != rival or other.is_queued_for_deletion():
			continue
		if other.stage == Shot.Stage.LOCKED and other.can_wait:
			# This one is already coming, so the cannon has to wait.
			other.stage = Shot.Stage.AIMING
		elif other.stage == Shot.Stage.FLYING:
			last = maxf(last, other.time_left)
	var back := add_shot(shot.scene, carts.pick_random())
	back.aim(Vector2(shot.cart.front(), shot.cart.global_position.y))
	back.fire(last + gap if last > 0.0 else 0.0)

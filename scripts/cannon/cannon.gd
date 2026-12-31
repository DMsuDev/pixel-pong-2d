class_name Cannon
extends Node2D
## Turns to one player, warns, and shoots. It draws a direction for each frame of its sheet.

signal fired

@export_enum("Left:-1", "Right:1") var target_side := -1
## The other cannons that aim at the same player wait for this one.
@export var goes_first := false

@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var aim_time := 1.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var lock_time := 0.4

@export_group("Barrel")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var barrel := 34.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var recoil := 6.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var recoil_time := 0.3
## Direction while it rests.
@export_range(-180.0, 180.0, 1.0, "radians_as_degrees") var rest_angle := 0.0:
	set(value):
		rest_angle = value
		if is_node_ready():
			_point_to(value)

@export_group("Sounds")
@export var aim_cue: SoundCue
@export var lock_cue: SoundCue
@export var shot_cue: SoundCue

## Speed of whatever carries it.
var drift := Vector2.ZERO

var _shots: Shots
var _shot: Shot
var _left := 0.0


func _ready() -> void:
	_point_to(rest_angle)


func _physics_process(delta: float) -> void:
	if not is_busy():
		return
	if not _shot.cart.is_working():
		give_up()
		return
	_left -= delta
	if _shot.stage == Shot.Stage.AIMING:
		# From where the barrel will be when it shoots, because the train goes on.
		var pivot := global_position + drift * lock_time
		_shot.aim(pivot)
		var way := _shot.to - pivot
		_point_to(way.angle())
		_shot.from = pivot + way.normalized() * barrel
		if _left <= 0.0 and _shots.can_lock(_shot):
			_shot.stage = Shot.Stage.LOCKED
			_left = lock_time
			Audio.play(lock_cue)
	elif _left <= 0.0:
		_fire()


## Starts to aim, if there is a match around it.
func start() -> void:
	_shots = get_tree().get_first_node_in_group(&"shots")
	if _shots == null or is_busy():
		return
	_shot = _shots.aim(target_side)
	if _shot != null:
		_shot.goes_first = goes_first
		_left = aim_time
		Audio.play(aim_cue)


func give_up() -> void:
	if is_busy():
		_shot.queue_free()
	_shot = null


func is_busy() -> bool:
	return is_instance_valid(_shot)


func _fire() -> void:
	_shot.fire()
	_shots.on_fired(_shot)
	fired.emit()
	Audio.play(shot_cue)
	%Gun.position = (_shot.from - _shot.to).normalized() * recoil
	create_tween().tween_property(%Gun, "position", Vector2.ZERO, recoil_time)
	_shot = null


func _point_to(angle: float) -> void:
	var directions: int = %Gun.hframes * %Gun.vframes
	%Gun.frame = posmod(roundi(angle / TAU * directions), directions)

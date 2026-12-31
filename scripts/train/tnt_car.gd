class_name TntCar
extends TrainCar
## The first hit lights the fuse, and then it explodes.

signal exploded(at: Vector2)

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fuse_time := 0.8
@export var fuse_cue: SoundCue

var _fuse_left := 0.0
var _is_new := true


func _physics_process(delta: float) -> void:
	if _fuse_left <= 0.0:
		return
	_fuse_left -= delta
	if _fuse_left <= 0.0:
		%Sprite.play(&"burnt")
		exploded.emit(global_position)


func refill() -> void:
	super()
	_fuse_left = 0.0
	_is_new = true


func take_ball(ball: Ball) -> void:
	super(ball)
	if not _is_new:
		return
	_is_new = false
	_fuse_left = fuse_time
	%Sprite.play(&"lit")
	Audio.play(fuse_cue)

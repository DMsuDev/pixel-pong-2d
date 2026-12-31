class_name ShieldWall
extends Node2D
## Line of shields behind a cart. They rise one after another and break from the place that was hit.

## Time between a shield and the next one.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var rise_step := 0.05
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var break_step := 0.035

var is_up := false

var _moves: Tween


func _ready() -> void:
	hide()


## They come out of the floor, from the middle to the ends.
func rise() -> void:
	if is_up:
		return
	is_up = true
	_restart()
	for shield in _shields():
		shield.hide()
		shield.play(&"rise")
		shield.pause()
	_one_by_one(global_position.y, rise_step, func(shield: AnimatedSprite2D) -> void:
		shield.show()
		shield.play(&"rise"))
	_moves.chain().tween_interval(_length(&"rise"))
	_moves.chain().tween_callback(func() -> void:
		for shield in _shields():
			shield.play(&"idle"))


## Their time is over, so they go back into the floor.
func sink() -> void:
	_leave(global_position.y, rise_step, func(shield: AnimatedSprite2D) -> void: shield.play_backwards(&"rise"))


## Something hit them at this height.
func shatter(at: float) -> void:
	_leave(at, break_step, func(shield: AnimatedSprite2D) -> void: shield.play(&"break"))


func _leave(from: float, step: float, how: Callable) -> void:
	if not is_up:
		return
	is_up = false
	_restart()
	_one_by_one(from, step, how)
	_moves.chain().tween_interval(_length(&"break"))
	_moves.chain().tween_callback(hide)


func _restart() -> void:
	show()
	if _moves != null:
		_moves.kill()
	_moves = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()


## The nearest ones go first.
func _one_by_one(from: float, step: float, how: Callable) -> void:
	var line := _shields()
	line.sort_custom(func(one: AnimatedSprite2D, other: AnimatedSprite2D) -> bool:
		return absf(one.global_position.y - from) < absf(other.global_position.y - from))
	for i in line.size():
		_moves.tween_callback(how.bind(line[i])).set_delay(i * step)


func _length(animation: StringName) -> float:
	var frames: SpriteFrames = _shields()[0].sprite_frames
	return frames.get_frame_count(animation) / frames.get_animation_speed(animation)


func _shields() -> Array[AnimatedSprite2D]:
	var shields: Array[AnimatedSprite2D] = []
	shields.assign(get_children())
	return shields

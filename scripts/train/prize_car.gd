class_name PrizeCar
extends TrainCar
## Scatters its power-ups with the first hit.

## The side is the one of the player who gets them.
signal opened(at: Vector2, side: int)

var _is_full := true


func refill() -> void:
	super()
	_is_full = true


func take_ball(ball: Ball) -> void:
	super(ball)
	if not _is_full:
		return
	_is_full = false
	%Sprite.play(&"empty")
	# Before anyone touches the ball, the prize goes to the side where it bounced.
	var side := ball.last_side if ball.last_side != 0 else int(signf(ball.global_position.x - global_position.x))
	opened.emit(global_position, side)

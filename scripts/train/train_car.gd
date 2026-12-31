class_name TrainCar
extends AnimatableBody2D
## One piece of the train. The ball bounces on it.

## Part of its speed that the ball gains when it bounces here.
@export_range(0.0, 1.0, 0.01) var ball_gain := 0.0
## Animation of a car that nobody has touched yet.
@export var fresh_animation := &"idle"


## Leaves the car ready for another trip.
func refill() -> void:
	%Sprite.play(fresh_animation)


func take_ball(ball: Ball) -> void:
	if ball_gain > 0.0:
		ball.gain(ball_gain)

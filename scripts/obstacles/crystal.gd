class_name Crystal
extends StaticBody2D
## Never breaks, and the ball leaves it faster.

@export_range(0.0, 1.0, 0.01) var ball_gain := 0.1
## Small change of angle, so the ball never repeats the same way between two crystals.
@export_range(0.0, 20.0, 0.5, "radians_as_degrees") var wobble := deg_to_rad(6.0)
@export var hit_cue: SoundCue

@export_group("Flash")
@export var flash_energy := 1.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var flash_time := 0.35

var _calm_energy := 0.0


func _ready() -> void:
	_calm_energy = %Light.energy
	%Sprite.animation_finished.connect(%Sprite.play.bind(&"shine"))


func take_ball(ball: Ball) -> void:
	ball.gain(ball_gain)
	ball.deflect(ball.velocity.rotated(randf_range(-wobble, wobble)))
	%Sprite.play(&"bounce")
	%Light.energy = flash_energy
	create_tween().tween_property(%Light, "energy", _calm_energy, flash_time)
	Audio.play(hit_cue)

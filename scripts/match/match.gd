class_name Match
extends Node2D
## Rules of a match: serves, goals and the end.

enum State { SERVING, PLAYING, OVER }

@export var effect_scene: PackedScene
## Easy, normal and hard, in that order.
@export var ai_levels: Array[AiLevel] = []

@export_group("Serve")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var first_serve_wait := 1.4
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var serve_wait := 0.8

@export_group("Shake")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var goal_shake := 5.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var parry_shake := 3.0
## Shake of a normal hit with the ball at its maximum speed.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var hit_shake := 1.5

@export_group("Sounds")
@export var hit_cue: SoundCue
@export var parry_cue: SoundCue
@export var wall_cue: SoundCue
@export var goal_cue: SoundCue
## Pitch of the hits with the ball at its maximum speed.
@export_range(1.0, 2.0, 0.05) var fast_pitch := 1.5

var state := State.SERVING
## Goals of the left player and of the right player.
var score: Array[int] = [0, 0]

var _serve_left := 0.0


func _ready() -> void:
	%Ai.level = ai_levels[MatchSetup.difficulty]
	%Ai.set_physics_process(MatchSetup.versus_ai)
	%PlayerTwo.set_physics_process(not MatchSetup.versus_ai)
	%Ball.cart_hit.connect(_on_cart_hit)
	%Ball.wall_hit.connect(_on_wall_hit)
	%LeftGoal.body_entered.connect(_on_goal_entered.bind(-1))
	%RightGoal.body_entered.connect(_on_goal_entered.bind(1))
	%ResultMenu.rematch.connect(get_tree().reload_current_scene)
	_show_score()
	_prepare_serve(-1.0 if randf() < 0.5 else 1.0, first_serve_wait)


func _physics_process(delta: float) -> void:
	if state != State.SERVING:
		return
	_serve_left -= delta
	if _serve_left <= 0.0:
		state = State.PLAYING
		%Ball.serve()


func add_effect(effect: StringName, at: Vector2) -> void:
	var sprite: AnimatedSprite2D = effect_scene.instantiate()
	sprite.position = at
	%Effects.add_child(sprite)
	sprite.start(effect)


func _prepare_serve(side: float, wait: float) -> void:
	state = State.SERVING
	_serve_left = wait
	%Ball.place(%ServePoint.position, side)


func _on_goal_entered(body: Node2D, side: int) -> void:
	if body != %Ball or state != State.PLAYING:
		return
	var scorer := 0 if side == 1 else 1
	score[scorer] += 1
	add_effect(&"explosion", %Ball.position)
	%Camera.shake(goal_shake)
	Audio.play(goal_cue)
	_show_score()
	var banners: Array[ScoreBanner] = [%RedScore, %BlueScore]
	banners[scorer].celebrate()
	if score[scorer] >= MatchSetup.goals:
		_finish(scorer)
	else:
		# The player who conceded receives the next ball.
		_prepare_serve(side, serve_wait)


func _finish(winner: int) -> void:
	state = State.OVER
	%Ball.set_physics_process(false)
	%Ball.hide()
	%PauseMenu.set_process_unhandled_input(false)
	%ResultMenu.announce(winner, score)


func _show_score() -> void:
	%RedScore.show_score(score[0])
	%BlueScore.show_score(score[1])


func _on_cart_hit(_cart: Cart, parried: bool) -> void:
	add_effect(&"parry" if parried else &"impact", %Ball.position)
	%Camera.shake(parry_shake if parried else hit_shake * %Ball.heat())
	Audio.play(parry_cue if parried else hit_cue, _pitch())


func _on_wall_hit() -> void:
	Audio.play(wall_cue, _pitch())


func _pitch() -> float:
	return lerpf(1.0, fast_pitch, %Ball.heat())

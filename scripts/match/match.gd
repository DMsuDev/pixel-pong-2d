class_name Match
extends Node2D
## Rules of a match: serves, goals and the end.

enum State { SERVING, PLAYING, OVER }

@export var effect_scene: PackedScene
@export var goal_blast: PackedScene
## Easy, normal and hard, in that order.
@export var ai_levels: Array[AiLevel] = []
## Maps and the gate of each one. The menu uses the same list.
@export var maps: MapList

@export_group("Multiball")
@export var ball_scene: PackedScene
@export var extra_balls := 2
## Angle between a ball and the ones that come out of it.
@export_range(0.0, 60.0, 1.0, "radians_as_degrees") var spread_angle := deg_to_rad(25.0)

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
@export var shield_cue: SoundCue
@export var power_end_cue: SoundCue
## Pitch of the hits with the ball at its maximum speed.
@export_range(1.0, 2.0, 0.05) var fast_pitch := 1.5

@export_group("Music")
## Plays once when somebody wins.
@export var victory_music: AudioStream
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var victory_fade := 0.4

var state := State.SERVING
## Goals of the left player and of the right player.
var score: Array[int] = [0, 0]

var _serve_left := 0.0
var _has_mirror_rails := false


func _ready() -> void:
	%Ai.level = ai_levels[MatchSetup.difficulty]
	%Ai.set_physics_process(MatchSetup.versus_ai)
	%PlayerTwo.set_physics_process(not MatchSetup.versus_ai)
	_load_map()
	_connect_ball(%Ball)
	%Items.balls_wanted.connect(add_balls)
	for team: Team in [%RedTeam, %BlueTeam]:
		team.power_started.connect(_show_mirror_rails.unbind(1))
		team.mirror_lost.connect(_on_mirror_lost)
		team.power_ended.connect(_show_mirror_rails.unbind(1))
		team.power_ended.connect(func(_kind: StringName) -> void: Audio.play(power_end_cue))
	%LeftGoal.body_entered.connect(_on_goal_entered.bind(-1))
	%RightGoal.body_entered.connect(_on_goal_entered.bind(1))
	_show_score()
	_prepare_serve(-1.0 if randf() < 0.5 else 1.0, first_serve_wait)
	Controls.start_match(MatchSetup.versus_ai)
	%ControlsHints.open(MatchSetup.versus_ai)


func _process(_delta: float) -> void:
	(%Map.get_child(0) as Arena).pull_chains(%RedTeam.chain_travel, %BlueTeam.chain_travel)


func _physics_process(delta: float) -> void:
	if state != State.SERVING or %ControlsHints.is_holding():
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


## The explosion opens toward the court.
func _blow_up(at: Vector2, way: int) -> void:
	var blast: Blast = goal_blast.instantiate()
	blast.position = at.round()
	%Effects.add_child(blast)
	blast.start(Vector2(way, 0.0))


## New balls come out of one that is in play, until the next serve.
func add_balls() -> void:
	var active := active_balls()
	if state != State.PLAYING or active.is_empty():
		return
	var first: Ball = active.pick_random()
	for i in extra_balls:
		var ball: Ball = ball_scene.instantiate()
		_connect_ball(ball)
		%Balls.add_child.call_deferred(ball)
		var turn := spread_angle * ceilf((i + 1) / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		_release.call_deferred(ball, first.position, first.velocity.rotated(turn), first.last_side)


func active_balls() -> Array[Ball]:
	var balls: Array[Ball] = []
	balls.assign(get_tree().get_nodes_in_group(&"balls"))
	return balls.filter(func(ball: Ball) -> bool: return ball.is_physics_processing())


func _release(ball: Ball, at: Vector2, velocity: Vector2, last_side: int) -> void:
	ball.place(at, signf(velocity.x))
	ball.speed = velocity.length()
	ball.last_side = last_side
	ball.deflect(velocity)
	ball.ignite()
	ball.set_physics_process(true)


func _connect_ball(ball: Ball) -> void:
	ball.cart_hit.connect(_on_cart_hit.bind(ball))
	ball.wall_hit.connect(_on_wall_hit.bind(ball))
	ball.train_hit.connect(_on_train_hit.bind(ball))


func _load_map() -> void:
	var index := MatchSetup.map
	if index == MatchSetup.RANDOM_MAP:
		index = randi() % maps.scenes.size()
	Gate.next_leaves = maps.gate_of(index)
	var map: Arena = %Map.get_child(0)
	if map.scene_file_path != maps.scenes[index].resource_path:
		map.free()
		map = maps.scenes[index].instantiate()
		%Map.add_child(map)
	for team: Team in [%RedTeam, %BlueTeam]:
		team.always_mirror = map.rails == Arena.Rails.TWO
	_has_mirror_rails = map.rails == Arena.Rails.TWO
	%Signals.join(map.get_node("%Props"))
	map.start_clock()
	_play_music(maps.music_of(index))


func _show_mirror_rails() -> void:
	var map: Arena = %Map.get_child(0)
	map.show_rail(-1, _has_mirror_rails or %RedTeam.has_power(&"mirror"), %RedTeam.mirror_cart.position.y)
	map.show_rail(1, _has_mirror_rails or %BlueTeam.has_power(&"mirror"), %BlueTeam.mirror_cart.position.y)


func _on_mirror_lost(at: Vector2) -> void:
	%Map.get_child(0).tear_rail(at)


func _prepare_serve(side: float, wait: float) -> void:
	state = State.SERVING
	_serve_left = wait
	%Ball.place(%ServePoint.position, side)


func _on_goal_entered(body: Node2D, side: int) -> void:
	var ball := body as Ball
	if ball == null or not ball.is_physics_processing() or state != State.PLAYING:
		return
	var defender: Team = %RedTeam if side < 0 else %BlueTeam
	if defender.use_shield(ball.position.y):
		ball.deflect(ball.velocity * Vector2(-1.0, 1.0))
		add_effect(&"parry", ball.position)
		Audio.play(shield_cue)
		return
	var scorer := 0 if side == 1 else 1
	score[scorer] += 1
	_blow_up(ball.position, -side)
	%Camera.shake(goal_shake)
	Audio.play(goal_cue)
	_show_score()
	var banners: Array[ScoreBanner] = [%RedScore, %BlueScore]
	banners[scorer].celebrate()
	ball.leave()
	if ball != %Ball:
		ball.queue_free()
	if score[scorer] >= MatchSetup.goals:
		_finish(scorer)
	elif active_balls().is_empty():
		# The player who conceded receives the next ball.
		_prepare_serve(side, serve_wait)


func _finish(winner: int) -> void:
	state = State.OVER
	%Train.has_calls = false
	%Shots.close()
	for ball in active_balls():
		ball.leave()
	%PauseMenu.set_process_unhandled_input(false)
	%ResultMenu.announce(winner, score)
	_play_music(victory_music, victory_fade)


func _play_music(stream: AudioStream, fade: float = 1.0) -> void:
	if stream == null:
		Audio.stop_music(fade)
	else:
		Audio.play_music(stream, fade)


func _show_score() -> void:
	%RedScore.show_score(score[0])
	%BlueScore.show_score(score[1])


func _on_cart_hit(_cart: Cart, parried: bool, ball: Ball) -> void:
	add_effect(&"parry" if parried else &"impact", ball.position)
	%Camera.shake(parry_shake if parried else hit_shake * ball.heat())
	Audio.play(parry_cue if parried else hit_cue, _pitch(ball))


func _on_wall_hit(ball: Ball) -> void:
	Audio.play(wall_cue, _pitch(ball))


func _on_train_hit(_car: TrainCar, ball: Ball) -> void:
	add_effect(&"impact", ball.position)
	Audio.play(wall_cue, _pitch(ball))


func _pitch(ball: Ball) -> float:
	return lerpf(1.0, fast_pitch, ball.heat())

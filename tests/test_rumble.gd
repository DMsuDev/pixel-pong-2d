extends "res://tests/test_match.gd"
## What shakes the gamepads: who gets each cue, and what wins when two come together.

const CUES := "res://assets/controls/rumble/%s.tres"

## Cues since the last one read, as [player, cue name].
var _shaken: Array = []


func _play() -> void:
	var vibration: float = Settings.current.vibration
	Rumble.shook.connect(_on_shook)
	Controls.forced_device = Controls.Forced.GAMEPAD
	for test: Callable in [_test_players, _test_priority, _test_quiet, _test_events]:
		Settings.current.vibration = 1.0
		Rumble.stop()
		_shaken.clear()
		await test.call()
	Rumble.stop()
	Controls.forced_device = Controls.Forced.NONE
	Settings.current.vibration = vibration
	Rumble.shook.disconnect(_on_shook)


func _on_shook(player: int, cue: RumbleCue) -> void:
	_shaken.append([player, cue.resource_path.get_file().get_basename()])


func _cue(name: String) -> RumbleCue:
	return load(CUES % name)


## What was shaken since the last call.
func _read() -> Array:
	var read := _shaken.duplicate()
	_shaken.clear()
	return read


func _test_players() -> void:
	MatchSetup.versus_ai = false
	Rumble.play(_cue("goal"), -1)
	_expect(_read(), [[0, "goal"]], "players: red is the first")
	Rumble.play(_cue("goal"), 1)
	_expect(_read(), [[1, "goal"]], "players: blue is the second")
	Rumble.stop()
	Rumble.play(_cue("blast"), 0)
	_expect(_read(), [[0, "blast"], [1, "blast"]], "players: side 0 is both")
	Rumble.stop()
	MatchSetup.versus_ai = true
	Rumble.play(_cue("blast"), 0)
	_expect(_read(), [[0, "blast"]], "players: the AI has no gamepad")
	MatchSetup.versus_ai = false
	Rumble.stop()
	Controls.forced_device = Controls.Forced.KEYBOARD
	Rumble.play(_cue("blast"), 0)
	_expect(_read(), [], "players: not while they use the keys")
	Controls.forced_device = Controls.Forced.GAMEPAD
	Settings.current.vibration = 0.0
	Rumble.play(_cue("blast"), 0)
	_expect(_read(), [], "players: not with the vibration at 0")
	Rumble.play(null, 0)
	_expect(_read(), [], "players: no cue, nothing")


func _test_priority() -> void:
	Rumble.play(_cue("break"), -1)
	Rumble.play(_cue("parry"), -1)
	_expect(_read(), [[0, "break"]], "priority: a parry does not cut a broken cart")
	Rumble.play(_cue("parry"), 1)
	_expect(_read(), [[1, "parry"]], "priority: each player has their own")
	Rumble.play(_cue("goal"), 1)
	_expect(_read(), [[1, "goal"]], "priority: a stronger one takes its place")
	# The clock of the gamepad is the real one, and a long frame would finish a timer of the tree too soon.
	var start := Time.get_ticks_msec()
	while Rumble.is_shaking(0) and Time.get_ticks_msec() - start < 2000:
		await _root.get_tree().process_frame
	_expect(Rumble.is_shaking(0), false, "priority: it ends")
	_expect(Time.get_ticks_msec() - start > 300, true, "priority: and not before its time")
	Rumble.play(_cue("parry"), -1)
	_expect(_read(), [[0, "parry"]], "priority: then a weak one can come")


func _test_quiet() -> void:
	Rumble.play(_cue("break"), 0)
	_root.get_tree().paused = true
	_expect([Rumble.is_shaking(0), Rumble.is_shaking(1)], [false, false], "pause: both stop")
	_root.get_tree().paused = false


func _test_events() -> void:
	await _start(false)
	_game.set_physics_process(false)
	var shots: Shots = _game.get_node("%Shots")
	var red: Cart = _game.get_node("%CartRed")
	var blue: Cart = _game.get_node("%CartBlue")
	Controls.forced_device = Controls.Forced.GAMEPAD

	red.take_shot()
	_expect(red.is_broken, true, "events: the red cart breaks")
	_expect(_read(), [[0, "break"]], "events: only its owner feels it")
	Rumble.stop()

	(_game.get_node("%Items") as Items).explode(Vector2(480, 290))
	_expect(_read(), [[0, "blast"], [1, "blast"]], "events: the TNT reaches both")
	Rumble.stop()

	_game.state = Match.State.PLAYING
	var ball: Ball = _game.get_node("%Ball")
	ball.set_physics_process(true)
	_game._on_goal_entered(ball, 1)
	_expect(_read(), [[1, "goal"]], "events: who concedes")
	Rumble.stop()

	_game._on_cart_hit(blue, true, ball)
	_expect(_read(), [[1, "parry"]], "events: who parries")
	Rumble.stop()
	_game._on_cart_hit(blue, false, ball)
	_expect(_read(), [], "events: a normal hit is silent")

	var shot := shots.add_shot(shots.shot_scene, blue)
	shot.aim(Vector2(20, 60))
	shot.to.y = blue.rail_top - 100.0
	shots._on_arrived(shot)
	_expect(_read(), [[1, "landing"]], "events: a shot that lands on your side")
	Rumble.stop()

	var fire := shots.add_fire(load("res://scenes/cannon/fire_zone.tscn"), blue)
	fire.source = fire
	fire.lit.emit()
	_expect(_read(), [[1, "fire"]], "events: the dragon on your rail")
	await _stop()

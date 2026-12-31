extends "res://tests/test_match.gd"
## The train warns in time, and the ball never crosses it nor gets stuck.

var _train: Train
var _ball: Ball


func _play() -> void:
	await _start(false)
	_train = _game.get_node("%Train")
	_ball = _game.get_node("%Ball")
	await _test_signal()
	await _test_times()
	await _test_sides()
	await _test_run_over()
	await _test_serve()
	await _stop()


func _test_times() -> void:
	_expect(_train.time_left >= 12.0 and _train.time_left <= 20.0, true, "times: waits 12 to 20 s, got %.1f" % _train.time_left)
	var warnings := [0]
	_train.warned.connect(func() -> void: warnings[0] += 1)
	_game.set_physics_process(false)
	_train.has_calls = true
	_train.time_left = 2.1
	await _until(func() -> bool: return warnings[0] > 0, 60)
	var wait := await _until(func() -> bool: return _train.is_passing, 400)
	_expect(absi(wait - 240) <= 3, true, "times: warns 2 s before, got %d ticks" % wait)
	_train.has_calls = false
	var pass_ticks := await _until(func() -> bool: return not _train.is_passing, 800)
	_expect(pass_ticks < 800, true, "times: the train leaves")
	_expect(warnings[0], 1, "times: one warning for each train")
	await _ticks(300)
	_expect(_train.is_passing, false, "times: without calls no other train comes")
	_game.set_physics_process(true)


## The train stands still, because the test hurries the physics but not the drawn frames of the arm.
func _test_signal() -> void:
	var lamp: TrainSignal = _game.get_node("%Signals").get_child(0)
	_train.set_physics_process(false)
	_train.warned.emit()
	_expect(lamp.animation, &"fall", "signal: the arm falls")
	await _arm_stops(lamp)
	_expect(lamp.animation, &"warning", "signal: the lamp blinks")
	_train.left.emit()
	await _arm_stops(lamp)
	_expect(lamp.animation, &"idle", "signal: the arm rises again")
	_train.set_physics_process(true)


func _arm_stops(lamp: TrainSignal) -> void:
	for i in 2000:
		if lamp.animation != &"fall":
			return
		await _root.get_tree().process_frame


func _test_sides() -> void:
	# What the cargo car left would also turn the ball.
	for obstacle in _root.get_tree().get_nodes_in_group(&"obstacles"):
		obstacle.free()
	_train.load_cars(_train.cars.filter(func(car: TrainCar) -> bool: return not car is CargoCar).slice(0, 4))
	for side: float in [-1.0, 1.0]:
		for speed: float in [380.0, 800.0]:
			for degrees: float in [-55.0, 0.0, 55.0]:
				_pass_at(0.0)
				_launch(Vector2(480 + side * 90, 290), Vector2(-side, 0).rotated(deg_to_rad(degrees)) * speed)
				var is_outside := true
				for i in 35:
					await _root.get_tree().physics_frame
					is_outside = is_outside and (_ball.position.x - 480) * side > 20.0
				_expect(is_outside, true, "side %s, speed %s, angle %s: the ball does not cross" % [side, speed, degrees])
				_expect(_ball.velocity.x * side > 0.0, true, "side %s, speed %s, angle %s: the ball goes back" % [side, speed, degrees])
	for car in _train.cars:
		_train.load_cars([car])
		_pass_at(0.0)
		_train.speed = 0.0
		_launch(Vector2(420, _train.position.y + car.position.y), Vector2(400, 0))
		await _ticks(12)
		_expect(is_equal_approx(_ball.speed, 440.0 if car.type == TrainCar.Type.ARMOR else 400.0), true, "%s: speed after it, got %.1f" % [car.name, _ball.speed])
		_train.speed = 300.0


## Nothing crushes the ball, wherever the engine finds it.
func _test_run_over() -> void:
	for y: float in [150.0, 290.0, 400.0, 438.0]:
		for x: float in [455.0, 480.0, 505.0]:
			for velocity: Vector2 in [Vector2(-218, -311), Vector2(-380, 0), Vector2(218, 311), Vector2(459, -655)]:
				# The front of the engine is just above the ball.
				_pass_at(y - 14.0 - _train.length)
				_launch(Vector2(x, y), velocity)
				var is_inside := true
				var free_at := -1
				for i in 40:
					await _root.get_tree().physics_frame
					is_inside = is_inside and _ball.position.y > 130.0 and _ball.position.y < 450.0
					if free_at < 0 and absf(_ball.position.x - 480) > 34.0:
						free_at = i
				var what := "run over at %s, going %s" % [Vector2(x, y), velocity]
				_expect(is_inside, true, what + ": stays in the court")
				_expect(free_at >= 0 and free_at < 36, true, what + ": gets out, tick %d" % free_at)


func _test_serve() -> void:
	for side: float in [-1.0, 1.0]:
		_pass_at(0.0)
		_ball.place(Vector2(480, 290), side)
		_ball.serve()
		_game.state = Match.State.PLAYING
		await _ticks(40)
		_expect((_ball.position.x - 480) * side > 60.0, true, "serve to %s: leaves over the train" % side)


## Leaves a train in the middle of its way.
func _pass_at(y: float) -> void:
	_train.is_passing = true
	_train.show()
	_train.position.y = y

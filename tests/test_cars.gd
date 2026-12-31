extends "res://tests/test_match.gd"
## What each car of the train does, and the obstacles that it leaves.

var _train: Train
var _ball: Ball
var _items: Items


func _play() -> void:
	for test: Callable in [_test_choice, _test_prize, _test_tnt, _test_cargo, _test_obstacle, _test_landing, _test_crystal]:
		await _start(false)
		_train = _game.get_node("%Train")
		_ball = _game.get_node("%Ball")
		_items = _game.get_node("%Items")
		_game.set_physics_process(false)
		_train.speed = 0.0
		await test.call()
		await _stop()


func _test_choice() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for i in 60:
		_train._wait()
		var visible_cars := _train.cars.filter(func(car: TrainCar) -> bool: return car.visible)
		_expect(visible_cars.size(), 4, "choice: four cars behind the engine")
		for car: TrainCar in visible_cars:
			seen[car.name] = true
	_expect(seen.size(), _train.cars.size(), "choice: every car comes sooner or later")


func _test_prize() -> void:
	var car := _bring("Prize")
	await _hit(car)
	_expect(car.get_node("%Sprite").animation, &"empty", "prize: opens with the first hit")
	var power_ups := _group(&"power_ups")
	_expect(power_ups.size(), 2, "prize: gives two power-ups")
	_expect(power_ups[0].kind != power_ups[1].kind, true, "prize: they are different")
	for power_up: PowerUp in power_ups:
		_expect(power_up.velocity.x < 0.0, true, "prize: they go to the side that hit it")
	await _hit(car)
	_expect(_group(&"power_ups").size(), 2, "prize: gives nothing twice")


func _test_tnt() -> void:
	var car := _bring("Tnt")
	var near := _obstacle(Vector2(560, 290))
	var far := _obstacle(Vector2(560, 440))
	await _ticks(60)
	await _hit(car)
	_expect(car.get_node("%Sprite").animation, &"lit", "tnt: the first hit lights the fuse")
	_launch(Vector2(400, 290), Vector2(0.01, 0))
	_ball.speed = 400.0
	var ticks := await _until(func() -> bool: return car.get_node("%Sprite").animation == &"burnt", 200)
	_expect(ticks > 60 and ticks < 100, true, "tnt: explodes about 0.8 s later, got %d ticks" % ticks)
	await _ticks(2)
	_expect(_ball.velocity.x < -300.0, true, "tnt: pushes the ball away, got %s" % _ball.velocity)
	_expect(is_instance_valid(near), false, "tnt: breaks what is near")
	_expect(is_instance_valid(far), true, "tnt: leaves what is far")


func _test_cargo() -> void:
	var car := _bring("Cargo")
	_ball.position = Vector2(200, 290)
	car.refill()
	_train.position.y = -500.0
	_train.speed = 300.0
	await _until(func() -> bool: return car.global_position.y > 480.0, 600)
	await _ticks(60)
	var obstacles := _group(&"obstacles")
	_expect(obstacles.size(), 3, "cargo: leaves three obstacles")
	for obstacle: Obstacle in obstacles:
		var distance := absf(obstacle.position.x - 480.0)
		_expect(distance >= 70.0 and distance <= 160.0, true, "cargo: out of the rails, at %.0f px" % distance)
		_expect(obstacle.position.y > 150.0 and obstacle.position.y < 430.0, true, "cargo: in the court")
		for other: Obstacle in obstacles:
			_expect(other == obstacle or other.position.distance_to(obstacle.position) >= 52.0, true, "cargo: they do not overlap")
	for i in 20:
		_items.drop(Vector2(480, randf_range(160, 420)))
	_expect(_group(&"obstacles").size() <= 6, true, "cargo: never more than six")


func _test_obstacle() -> void:
	var obstacle := _obstacle(Vector2(560, 290))
	await _ticks(60)
	for degrees: float in [0.0, 80.0]:
		_launch(Vector2(560, 290) - Vector2(40, 0).rotated(deg_to_rad(degrees)), Vector2(400, 0).rotated(deg_to_rad(degrees)))
		await _ticks(12)
		_expect(is_equal_approx(_ball.speed, 400.0), true, "obstacle: the ball keeps its speed")
		_expect(absf(_ball.velocity.angle_to(Vector2(signf(_ball.velocity.x), 0))) <= deg_to_rad(65.5), true, "obstacle: never too steep")
		if degrees == 0.0:
			_expect(_ball.velocity.x < 0.0, true, "obstacle: the ball goes back")
			_expect(obstacle.get_node("%Sprite").animation, &"cracked", "obstacle: cracks first")
			_expect(obstacle.get_node("%Glint").animation, &"cracked", "obstacle: its reflection takes the cracked shape")
	await _ticks(2)
	_expect(is_instance_valid(obstacle), false, "obstacle: breaks with the second hit")


## An obstacle that falls on the ball waits until it leaves.
func _test_landing() -> void:
	_ball.place(Vector2(560, 290), 1.0)
	var obstacle := _obstacle(Vector2(560, 290))
	await _ticks(90)
	_expect(obstacle.get_node("%Shape").disabled, true, "landing: does not trap the ball")
	_ball.position = Vector2(300, 290)
	await _ticks(4)
	_expect(obstacle.get_node("%Shape").disabled, false, "landing: blocks the way later")


func _test_crystal() -> void:
	var crystal: Crystal = load("res://scenes/obstacles/crystal_ice.tscn").instantiate()
	crystal.position = Vector2(600, 290)
	_game.add_child(crystal)
	await _ticks(2)
	for i in 3:
		_launch(Vector2(560, 290), Vector2(400, 0))
		await _ticks(12)
		_expect(is_equal_approx(_ball.speed, 440.0), true, "crystal: 10 %% faster, got %.1f" % _ball.speed)
		_expect(_ball.velocity.x < 0.0, true, "crystal: the ball goes back")


## Puts one car in the middle of the court, without moving.
func _bring(car_name: String) -> TrainCar:
	var car: TrainCar = _train.get_node(car_name)
	_train.load_cars([car])
	_train.is_passing = true
	_train.show()
	_train.position.y = 290.0 - car.position.y
	return car


func _hit(car: TrainCar) -> void:
	_launch(Vector2(420, car.global_position.y), Vector2(400, 0))
	_ball.last_side = -1
	await _ticks(12)
	_ball.set_physics_process(false)


func _obstacle(at: Vector2) -> Obstacle:
	var obstacle: Obstacle = load("res://scenes/obstacles/crate_obstacle.tscn").instantiate()
	obstacle.position = at
	_items.add_child(obstacle)
	return obstacle


func _group(group: StringName) -> Array[Node]:
	return _root.get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())

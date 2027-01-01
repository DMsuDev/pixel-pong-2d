extends "res://tests/test_match.gd"
## The cannons warn, shoot, and never against the same player twice at the same time.

var _shots: Shots
var _red: Cart
var _blue: Cart
var _cannon: Cannon


func _play() -> void:
	for test: Callable in [_test_times, _test_miss, _test_parry_shot, _test_second_parry, _test_break, _test_one_at_a_time, _test_ball, _test_parry_all, _test_obstacle, _test_second_cart, _test_car, _test_turns, _test_end]:
		await _start(false)
		_shots = _game.get_node("%Shots")
		_red = _game.get_node("%CartRed")
		_blue = _game.get_node("%CartBlue")
		_game.set_physics_process(false)
		_cannon = _new_cannon(Vector2(480, 200))
		await test.call()
		await _stop()


func _test_times() -> void:
	_cannon.start()
	_red.position.y = 200.0
	await _ticks(60)
	_expect(_shots.danger(-1), null, "times: aiming is not dangerous yet")
	_expect(_shot().to.y, 200.0, "times: follows the cart")
	var ticks := await _until(func() -> bool: return _shots.danger(-1) != null, 200)
	_expect(absi(ticks - 60) <= 3, true, "times: aims for 1 s, got %d ticks more" % ticks)
	_red.position.y = 400.0
	ticks = await _until(func() -> bool: return _shot().stage == Shot.Stage.FLYING, 200)
	_expect(absi(ticks - 48) <= 3, true, "times: stays locked 0.4 s, got %d ticks" % ticks)
	_expect(_shot().to.y, 200.0, "times: a locked shot does not follow the cart")
	_expect(_shot().time_left >= 0.65, true, "times: flies 0.7 s or more")
	_expect(_cannon.is_busy(), false, "times: the cannon is free after the shot")


func _test_miss() -> void:
	await _shoot()
	_red.position.y = 420.0
	await _landed()
	_expect(_red.is_working(), true, "miss: a cart that left is safe")


func _test_parry_shot() -> void:
	await _shoot()
	await _until(func() -> bool: return _shot().time_left < 0.08, 400)
	_red.parry()
	await _until(func() -> bool: return _shots.danger(1) != null, 60)
	_expect(_red.is_working(), true, "parry: the cart is fine")
	var back := _shots.danger(1)
	_expect(back != null, true, "parry: the shot goes to the rival")
	if back == null:
		return
	_expect(back.time_left >= 0.65, true, "parry: with time to react, %.2f s" % back.time_left)
	_expect(back.to.y, _blue.position.y, "parry: to where the rival is")
	await _until(func() -> bool: return _blue.is_broken, 400)
	_expect(_blue.is_broken, true, "parry: breaks the rival")


## A shot that comes back leaves time after another one that was already flying.
func _test_second_parry() -> void:
	await _shoot()
	var other := _new_cannon(Vector2(400, 200))
	other.target_side = 1
	other.lock_time = 0.0
	other.aim_time = 0.3
	other.start()
	await _until(func() -> bool: return _shot().time_left < 0.08, 400)
	_red.parry()
	await _ticks(20)
	var times: Array = _shots.find_children("*", "Shot", false, false).map(func(shot: Shot) -> float: return shot.time_left)
	times.sort()
	_expect(times.size(), 2, "second parry: two shots against the rival")
	_expect(times.size() == 2 and times[1] - times[0] >= 0.68, true, "second parry: 0.7 s between them, %s" % [times])


func _test_break() -> void:
	await _shoot()
	await _until(func() -> bool: return _red.is_broken, 400)
	_expect(_red.is_broken, true, "break: a hit breaks the cart")
	await _ticks(2)
	_launch(Vector2(200, _red.position.y), Vector2(-400, 0))
	await _until(func() -> bool: return _game.score[1] == 1, 200)
	_expect(_game.score[1], 1, "break: the ball passes over the wreck")
	Input.action_press("p1_down")
	await _ticks(30)
	Input.action_release("p1_down")
	_expect(_red.position.y, 290.0, "break: a wreck does not move")
	var ticks := await _until(func() -> bool: return _red.is_working(), 500)
	_expect(ticks < 400, true, "break: comes back")
	_expect(_red.take_shot(), Cart.ShotResult.SAFE, "break: safe when it comes back")
	await _ticks(130)
	_expect(_red.take_shot(), Cart.ShotResult.BROKEN, "break: not for ever")


func _test_one_at_a_time() -> void:
	var other := _new_cannon(Vector2(400, 380))
	_cannon.start()
	other.start()
	var most := 0
	var fired := 0
	for i in 700:
		await _ticks(1)
		var dangers := _shots.find_children("*", "Shot", false, false).filter(
				func(shot: Shot) -> bool: return shot.stage != Shot.Stage.AIMING and not shot.is_queued_for_deletion())
		most = maxi(most, dangers.size())
		if dangers.is_empty() and most > 0:
			fired = 1
	_expect(most, 1, "one at a time: never two against the same player")
	_expect(fired, 1, "one at a time: the shots end")


func _test_ball() -> void:
	await _shoot()
	var ball: Ball = _game.get_node("%Ball")
	var shot := _shot()
	_launch(shot.bullet().lerp(shot.to, 0.3), Vector2(0.01, 0))
	await _ticks(60)
	_expect(ball.velocity.length() < 1.0, true, "ball: a shot goes through it")


## One parry sends back the ball and every cannon ball that comes with it.
func _test_parry_all() -> void:
	var others: Array[Cannon] = [_new_cannon(Vector2(400, 200)), _new_cannon(Vector2(400, 380))]
	for cannon: Cannon in others:
		var shot: Shot = _shots.aim(-1)
		shot.aim(cannon.position)
		shot.fire(0.5)
	await _ticks(72)
	_red.parry()
	_expect(_red.take_ball(), true, "parry all: the ball")
	_expect(_red.take_ball(), true, "parry all: another ball")
	await _ticks(16)
	_expect(_red.is_working(), true, "parry all: no cannon ball breaks the cart")
	_expect(_shots.find_children("*", "Shot", false, false).filter(func(shot: Shot) -> bool: return shot.cart == _blue).size(), 2, "parry all: both go to the rival")
	await _ticks(10)
	_expect(_red.take_ball(), false, "parry all: until it ends")
	_expect(_red.can_parry(), true, "parry all: a good parry has no wait")


## An obstacle is a place to hide, once.
func _test_obstacle() -> void:
	var obstacle: Obstacle = load("res://scenes/obstacles/crate_obstacle.tscn").instantiate()
	obstacle.position = Vector2(300, 245)
	_game.get_node("%Items").add_child(obstacle)
	await _shoot()
	await _landed()
	await _ticks(2)
	_expect(_red.is_working(), true, "obstacle: the cart behind it is safe")
	_expect(is_instance_valid(obstacle), false, "obstacle: it breaks")


## Any of the two carts can be the target.
func _test_second_cart() -> void:
	_game.get_node("%RedTeam").start_power(_game.get_node("%Items").kind_of(&"mirror"))
	var aimed: Dictionary[Cart, bool] = {}
	for i in 40:
		aimed[_shots.aim(-1).cart] = true
	_expect(aimed.size(), 2, "second cart: both are in danger")


func _test_car() -> void:
	var train: Train = _game.get_node("%Train")
	var car: CannonCar = train.get_node("Cannon")
	train.places.assign([353.0])
	train.load_cars([car])
	await _ticks(60)
	_expect(_shots.find_children("*", "Shot", false, false).size(), 0, "car: does not aim while the train waits")
	train.is_passing = true
	train.show()
	var fired: Array[int] = []
	_shots.child_entered_tree.connect(func(node: Node) -> void:
		if node is Shot:
			fired.append(node.cart.side))
	var have_flown := [false, false]
	for i in 500:
		await _ticks(1)
		for side: int in [-1, 1]:
			var shot := _shots.danger(side)
			if shot != null and shot.stage == Shot.Stage.FLYING:
				have_flown[0 if side < 0 else 1] = true
	fired.sort()
	_expect(fired, [-1, 1], "car: one shot for each player")
	_expect(have_flown, [true, true], "car: both are fired")


## The towers wait for the train, and a cart that was broken is no excuse.
func _test_turns() -> void:
	var train: Train = _game.get_node("%Train")
	var car: CannonCar = train.get_node("Cannon")
	for delay: int in [1, 40, 80, 120]:
		for team: Team in [_game.get_node("%RedTeam"), _game.get_node("%BlueTeam")]:
			await _until(team.cart.is_working, 600)
		train.load_cars([car])
		train.is_passing = true
		train.show()
		var shots: Array[int] = []
		for cannon: Cannon in [car.get_node("%LeftCannon"), car.get_node("%RightCannon")]:
			cannon.fired.connect(func() -> void: shots.append(cannon.target_side), CONNECT_ONE_SHOT)
		await _until(func() -> bool: return car.global_position.y > -300.0, 600)
		await _ticks(delay)
		for i in 2:
			_cannon.start()
			await _until(func() -> bool: return not _cannon.is_busy(), 1)
		await _until(func() -> bool: return not train.is_passing, 900)
		shots.sort()
		_expect(shots, [-1, 1] as Array[int], "turns: the train always shoots, tower %d ticks later" % delay)


func _test_end() -> void:
	_cannon.start()
	await _ticks(10)
	_shots.close()
	await _ticks(10)
	_expect(_shots.find_children("*", "Shot", false, false).size(), 0, "end: no shots after the match")
	_expect(_cannon.is_busy(), false, "end: the cannon rests")
	_cannon.start()
	_expect(_cannon.is_busy(), false, "end: and does not aim again")


func _new_cannon(at: Vector2) -> Cannon:
	var cannon: Cannon = load("res://scenes/cannon/cannon.tscn").instantiate()
	cannon.position = at
	_game.add_child(cannon)
	return cannon


## Waits until the shot leaves the cannon.
func _shoot() -> void:
	_cannon.start()
	await _until(func() -> bool: return _shot().stage == Shot.Stage.FLYING, 400)


func _landed() -> void:
	await _until(func() -> bool: return _shot() == null, 400)


func _shot() -> Shot:
	for shot: Shot in _shots.find_children("*", "Shot", false, false):
		if not shot.is_queued_for_deletion():
			return shot
	return null

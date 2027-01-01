extends "res://tests/test_match.gd"
## The sorts of trains, and the three weapons that only the train has. Each one warns and can be avoided.

var _shots: Shots
var _red: Cart
var _blue: Cart
var _train: Train


func _play() -> void:
	for test: Callable in [_test_kinds, _test_mortar, _test_bomb_parry, _test_ballista, _test_bolt_parry, _test_dragon, _test_dragon_safe, _test_dragon_parry, _test_fire_shield, _test_one_at_a_time]:
		await _start(false)
		_shots = _game.get_node("%Shots")
		_red = _game.get_node("%CartRed")
		_blue = _game.get_node("%CartBlue")
		_train = _game.get_node("%Train")
		_game.set_physics_process(false)
		for tower in _game.find_children("*", "Tower", true, false):
			tower.process_mode = Node.PROCESS_MODE_DISABLED
		await test.call()
		await _stop()


func _test_kinds() -> void:
	for i in 40:
		_train.kind = null
		_train._wait()
		_expect(_train.kind.has_weapons, false, "kinds: the first train is never a war one")
	var seen: Dictionary[TrainKind, bool] = {}
	for i in 60:
		var last := _train.kind
		_train._wait()
		seen[_train.kind] = true
		_expect(_train.kind != last, true, "kinds: never twice in a row")
		var weapons := _loaded_cars().filter(func(car: TrainCar) -> bool: return car is WeaponCar)
		_expect(_loaded_cars().size(), 4, "kinds: four cars")
		if not _train.kind.has_weapons:
			_expect(weapons.size(), 0, "kinds: no weapons without saying it")
		elif TrainCar.Type.ANY_CAR not in _train.kind.cars:
			_expect(weapons.size(), 2, "kinds: two weapons in the war train")
	_expect(seen.size(), _train.kinds.size(), "kinds: every sort comes")
	var random := TrainKind.new()
	random.cars.assign([TrainCar.Type.ANY_CAR, TrainCar.Type.TNT, TrainCar.Type.TNT, TrainCar.Type.TNT])
	random.is_shuffled = false
	var types: Dictionary[TrainCar.Type, bool] = {}
	for i in 100:
		var cars := _train.cars_of(random)
		_expect(cars.size(), 4, "random: never takes a car that another place needs")
		types[cars[0].type] = true
	_expect(types.size(), 7, "random: any other car")
	# How often each one comes.
	var war: TrainKind = _train.kinds.keys().filter(func(one: TrainKind) -> bool: return one.has_weapons)[0]
	var others := _train.kinds.duplicate()
	for one in _train.kinds:
		_train.kinds[one] = 1.0 if one != war else 0.0
	for i in 60:
		_train._wait()
		_expect(_train.kind != war, true, "frequency: with 0 it never comes")
	for one in _train.kinds:
		_train.kinds[one] = 1.0 if one == war else 0.0
	for i in 5:
		_train._wait()
		_expect(_train.kind, war, "frequency: the only one that is on")
	_train.kinds.assign(others)


func _test_mortar() -> void:
	# A bomb flies over it.
	var obstacle: Obstacle = load("res://scenes/obstacles/crate_obstacle.tscn").instantiate()
	obstacle.position = Vector2(320, 290)
	_game.get_node("%Items").add_child(obstacle)
	_pass_with(["Mortar"])
	await _until(func() -> bool: return _of(-1).size() > 0, 600)
	var bombs := _of(-1)
	_expect(bombs.size(), 3, "mortar: three bombs")
	_expect(bombs[0].to.y, _red.position.y, "mortar: the first one goes to the cart")
	for bomb in bombs:
		_expect(bomb.to.y >= _red.rail_top and bomb.to.y <= _red.rail_bottom, true, "mortar: on the rail")
		for other in bombs:
			_expect(other == bomb or absf(other.to.y - bomb.to.y) >= 90.0, true, "mortar: to different places")
	var first := bombs[0]
	var warning := await _until(func() -> bool: return not is_instance_valid(first), 400)
	_expect(warning >= 170, true, "mortar: 1.4 s or more to move, got %d ticks" % warning)
	_expect(_red.is_broken, true, "mortar: breaks a cart that stays")
	_expect(is_instance_valid(obstacle), true, "mortar: over the obstacles")
	await _until(func() -> bool: return _of(-1).is_empty(), 400)
	_expect(_of(-1).size(), 0, "mortar: every bomb falls")


func _test_bomb_parry() -> void:
	_pass_with(["Mortar"])
	await _until(func() -> bool: return _of(-1).size() > 0, 600)
	await _until(func() -> bool: return _of(-1).size() > 0 and _of(-1)[0].time_left < 0.08, 400)
	_red.parry()
	await _ticks(14)
	_expect(_red.is_working(), true, "bomb parry: the cart is fine")
	_expect(_of(1).any(func(shot: Shot) -> bool: return shot.arc > 0.0 and shot.from.x < 300.0), true, "bomb parry: the bomb goes back")


func _test_ballista() -> void:
	_pass_with(["Ballista"])
	await _until(func() -> bool: return _of(-1).size() > 0, 600)
	var bolt := _of(-1)[0]
	_expect(bolt.from.y, bolt.to.y, "ballista: the bolt flies level")
	var height := bolt.to.y
	_red.position.y = height
	var warning := await _until(func() -> bool: return bolt.stage == Shot.Stage.FLYING, 400)
	_expect(warning >= 110, true, "ballista: about 1 s of warning, got %d ticks" % warning)
	_expect(absf(_train.get_node("Ballista/LeftGun").global_position.y - height) < 6.0, true, "ballista: leaves from the car")
	_expect(bolt.to.y, height, "ballista: the height does not change")
	await _until(func() -> bool: return _red.is_broken, 100)
	_expect(_red.is_broken, true, "ballista: breaks a cart that stays")


func _test_bolt_parry() -> void:
	_pass_with(["Ballista"])
	await _until(func() -> bool: return _of(-1).size() > 0, 600)
	_red.position.y = _of(-1)[0].to.y
	# The rival avoids its own bolt.
	_blue.position.y = _blue.rail_top
	await _until(func() -> bool: return _of(-1).size() > 0 and _of(-1)[0].time_left < 0.08, 400)
	_red.parry()
	await _ticks(14)
	_expect(_red.is_working(), true, "bolt parry: the cart is fine")
	_expect(_of(1).any(func(shot: Shot) -> bool: return shot.is_level and shot.from.x < 300.0 and shot.to.y == _red.position.y), true, "bolt parry: goes back at the same height")


func _test_dragon() -> void:
	var fire := await _breathe()
	var warning := await _until(fire.is_burning, 300)
	_expect(absi(warning - 138) <= 4, true, "dragon: more than 1 s of warning, got %d ticks" % warning)
	await _ticks(2)
	_expect(_red.is_broken, true, "dragon: breaks a cart that stays")
	var burning := await _until(func() -> bool: return not fire.is_burning(), 400)
	_expect(absi(burning - 238) <= 4, true, "dragon: burns 2 s, got %d ticks" % burning)


func _test_dragon_safe() -> void:
	var fire := await _breathe()
	_red.position.y = fire.position.y + 100.0
	await _until(fire.is_burning, 300)
	await _ticks(60)
	_expect(_red.is_working(), true, "dragon: safe out of the fire")
	_red.position.y = fire.position.y
	await _ticks(2)
	_expect(_red.is_broken, true, "dragon: breaks a cart that goes in")


func _test_dragon_parry() -> void:
	var fire := await _breathe()
	_red.position.y = fire.position.y + 100.0
	await _until(fire.is_burning, 300)
	_red.parry()
	_red.position.y = fire.position.y
	await _ticks(4)
	_expect(_red.is_working(), true, "dragon: a parry protects")
	_expect(_red.can_parry(), false, "dragon: only one parry")
	await _ticks(40)
	_expect(_red.is_broken, true, "dragon: until it ends")


func _test_fire_shield() -> void:
	_game.get_node("%RedTeam").start_power(_game.get_node("%Items").kind_of(&"shield"))
	var fire := await _breathe()
	await _ticks(144)
	_expect(_red.is_working(), true, "shield: protects from the fire")
	_expect(is_instance_valid(fire) and fire.is_burning(), false, "shield: puts it out")


## A train with every weapon, and the towers, never attack the same player twice at once.
func _test_one_at_a_time() -> void:
	for tower in _game.find_children("*", "Tower", true, false):
		tower.process_mode = Node.PROCESS_MODE_INHERIT
	for order: Array in [["Mortar", "Ballista", "Dragon", "Cannon"], ["Dragon", "Cannon", "Ballista", "Mortar"]]:
		_pass_with(order)
		for i in 500:
			await _ticks(1)
			for side: int in [-1, 1]:
				var attacks: Dictionary[Variant, bool] = {}
				for shot in _of(side):
					# The bombs of a mortar are one attack.
					attacks[&"bombs" if shot.arc > 0.0 else shot] = true
				for fire: FireZone in _shots.find_children("*", "FireZone", false, false):
					if fire.cart.side == side and fire.is_opening():
						attacks[fire] = true
				if attacks.size() > 1:
					_expect(attacks.size(), 1, "one at a time: side %d, %s" % [side, order])
					return


func _breathe() -> FireZone:
	_pass_with(["Dragon"])
	var found := func() -> Array: return _shots.find_children("*", "FireZone", false, false).filter(func(fire: FireZone) -> bool: return fire.cart == _red)
	await _until(func() -> bool: return found.call().size() > 0, 600)
	return found.call()[0]


## Sends a train with these cars, from the last one to the engine.
func _pass_with(names: Array) -> void:
	var chosen: Array[TrainCar] = []
	for one: String in names:
		chosen.append(_train.get_node(one))
	_train.position.y = -_train.length
	_train.load_cars(chosen)
	_train.is_passing = true
	_train.show()


func _loaded_cars() -> Array[TrainCar]:
	return _train.cars.filter(func(car: TrainCar) -> bool: return car.visible)


## The marked or flying shots against a player.
func _of(side: int) -> Array[Shot]:
	var found: Array[Shot] = []
	for shot: Shot in _shots.find_children("*", "Shot", false, false):
		if shot.cart.side == side and shot.stage != Shot.Stage.AIMING and not shot.is_queued_for_deletion():
			found.append(shot)
	return found

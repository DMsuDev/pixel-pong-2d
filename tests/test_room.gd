extends "res://tests/test_match.gd"
## The test room does what its buttons say, with the real match.

const ROOM := "res://scenes/dev/test_room.tscn"

var _room: TestRoom


func _play() -> void:
	seed(7)
	_room = load(ROOM).instantiate()
	_root.add_child(_room)
	await _ticks(2)
	for test: Callable in [_test_quiet, _test_rumbles, _test_powers, _test_attacks, _test_train, _test_ball, _test_carts, _test_effects, _test_time, _test_maps]:
		_room.load_game()
		_room.side = -1
		await _ticks(2)
		await test.call()
	_room.queue_free()
	await _ticks(2)
	_expect(MatchSetup.goals, 7, "leaves everything as it was: goals")
	_expect(Engine.time_scale > 0.0 and not _root.get_tree().paused, true, "leaves everything as it was: time")
	MatchSetup.map = 0


func _press(path: String) -> void:
	_room.get_node("%Panel").get_node("%" + path.get_slice("/", 0)).get_node(path.get_slice("/", 1) if "/" in path else ".").pressed.emit()


func _test_quiet() -> void:
	# A viewport inside the window does not take the filter of the project on its own.
	_expect(_room.get_node("%Screen").canvas_item_default_texture_filter, Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST, "quiet: the pixels stay sharp")
	_expect(_room._train().has_calls, false, "quiet: no train comes on its own")
	_expect(_room.find_children("*", "BaseButton", true, false).filter(
			func(button: Control) -> bool: return _room.get_node("%Panel").is_ancestor_of(button) and button.focus_mode != Control.FOCUS_NONE).size(), 0, "quiet: the buttons never take the keys")


func _test_rumbles() -> void:
	for file in DirAccess.get_files_at("res://assets/controls/rumble"):
		var cue := file.get_basename().to_pascal_case()
		_expect(_room.get_node("%Panel/%Rumbles").has_node(cue), true, "rumble: a button for %s" % cue)
	var panel: TestPanel = _room.get_node("%Panel")
	_expect(panel.rumbles.map(func(cue: RumbleCue) -> String: return cue.resource_path.get_file().get_basename().to_pascal_case()),
			panel.get_node("%Rumbles").get_children().map(func(button: Node) -> String: return String(button.name)), "rumble: the cues in the order of the buttons")


func _test_powers() -> void:
	for kind: PowerKind in _room.game.get_node("%Items").kinds:
		_expect(_room.get_node("%Panel/%Powers").has_node(String(kind.id).to_pascal_case()), true, "powers: a button for %s" % kind.id)
	var walls: AiController = _room._red_ai
	_expect(walls.top_wall != null and walls.bottom_wall != null, true, "powers: the red AI of the room knows the walls")
	for side: int in [-1, 1]:
		_room.side = side
		for kind: String in ["Boost", "Magnet", "Grow", "Shield", "Freeze", "Mirror"]:
			_press("Powers/" + kind)
			await _ticks(8)
			var team := _room.team_of(-side if kind == "Freeze" else side)
			_expect(team.has_power(StringName(kind.to_lower())), true, "power: %s for %d" % [kind, side])
	_room.serve()
	await _until(func() -> bool: return _room.game.state == Match.State.PLAYING, 300)
	_press("Powers/Multiball")
	await _ticks(8)
	_expect(_room.game.active_balls().size(), 3, "power: more balls")


func _test_attacks() -> void:
	for side: int in [-1, 1]:
		_room.side = side
		for weapon: String in ["Cannon", "Mortar", "Ballista", "Dragon"]:
			await _until(_room.team_of(side).cart.is_working, 600)
			_room.is_unbreakable = true
			var sides: Dictionary[int, bool] = {}
			var note := func(node: Node) -> void:
				if node is Shot or node is FireZone:
					sides[node.cart.side] = true
			var shots: Shots = _room.game.get_node("%Shots")
			shots.child_entered_tree.connect(note)
			_press("Attacks/" + weapon)
			await _until(func() -> bool: return _room._cars.is_empty(), 700)
			shots.child_entered_tree.disconnect(note)
			_expect(sides.keys(), [side], "attack: %s only against %d" % [weapon, side])
			_expect(_room.team_of(side).cart.is_broken, false, "attack: a safe cart does not break")
	_room.is_unbreakable = false


func _test_train() -> void:
	var train := _room._train()
	_press("Trains/War")
	_expect(train.kind.has_weapons, true, "train: the war one")
	await _until(func() -> bool: return train.is_passing, 400)
	_expect(train.is_passing, true, "train: comes after its warning")
	await _ticks(2)
	_expect(train.has_calls, false, "train: only one")
	_press("Send")
	_expect(train.is_passing, false, "train: another one takes its place")
	var names := train.cars.filter(func(car: TrainCar) -> bool: return car.visible)
	names.sort_custom(func(a: TrainCar, b: TrainCar) -> bool: return a.position.y > b.position.y)
	_expect(names.map(func(car: TrainCar) -> int: return car.type), [0, 1, 2, 3], "train: the chosen cars, the first one behind the engine")


func _test_ball() -> void:
	_room.show_birth()
	await _ticks(300)
	_expect(_room.game.state, Match.State.SERVING, "ball: a birth waits")
	_room.has_goals = false
	_room.team_of(-1).cart._break()
	_room.serve()
	await _until(func() -> bool: return _room.game.state == Match.State.PLAYING, 300)
	_room.set_ball_speed(680.0)
	var ball: Ball = _room.game.get_node("%Ball")
	_expect(is_equal_approx(ball.velocity.length(), 680.0), true, "ball: its new speed")
	await _ticks(600)
	_expect(_room.game.score, [0, 0] as Array[int], "ball: no goals")
	_expect(ball.position.x > 60.0 and ball.position.x < 900.0, true, "ball: stays in the court")
	_room.has_goals = true


func _test_carts() -> void:
	_press("Break")
	_expect(_room.team_of(-1).cart.is_broken, true, "cart: breaks")
	_press("Repair")
	await _ticks(2)
	_expect(_room.team_of(-1).cart.is_broken, false, "cart: comes back")
	_room.set_ai(-1, true)
	_room.set_ai(1, true)
	_room.load_game()
	_expect(_room.game.get_node("%Ai").is_physics_processing() and _room._red_ai.is_physics_processing(), true, "cart: the AI stays after a reset")
	_room.set_ai(-1, false)
	_room.set_ai(1, false)


func _test_effects() -> void:
	for button in _room.get_node("%Panel/%Effects").get_children() + _room.get_node("%Panel/%Obstacles").get_children():
		button.pressed.emit()
	await _ticks(2)
	var effects := _room.game.get_node("%Effects")
	var count := func(layer: String) -> int: return effects.get_node(layer).get_child_count()
	_expect(_room.game.get_node("%Items").get_child_count(), 3, "effects: three obstacles")
	_expect(count.call("Floor"), 1, "effects: a crater")
	_expect(count.call("Middle") + count.call("Top") >= 7, true, "effects: the others")
	_room.clear()
	await _ticks(2)
	_expect(_room.game.get_node("%Items").get_child_count() + count.call("Floor") + count.call("Middle") + count.call("Top"), 0, "effects: all gone")


func _test_time() -> void:
	_root.get_tree().paused = true
	var ball: Ball = _room.game.get_node("%Ball")
	_launch_room(ball)
	var at := ball.position
	await _ticks(5)
	_expect(ball.position, at, "time: stopped")
	await _room.step()
	_expect(ball.position != at and _root.get_tree().paused, true, "time: one step")
	_root.get_tree().paused = false


func _launch_room(ball: Ball) -> void:
	ball.place(Vector2(300, 290), 1.0)
	ball.velocity = Vector2(400, 0)
	ball.set_physics_process(true)


func _test_maps() -> void:
	_expect(_room.get_node("%Panel/%Maps").get_child_count(), _room.game.maps.entries.size(), "maps: a button for each one")
	for button in _room.get_node("%Panel/%Maps").get_children():
		_expect(button.text, _room.game.maps.entries[button.get_index()].title, "maps: the name of the list")
		button.pressed.emit()
		await _ticks(2)
		var map: Node = _room.game.get_node("%Map").get_child(0)
		_expect(_room.get_node("%Panel/%Maps").get_children().filter(func(one: Button) -> bool: return one.button_pressed).size(), 1, "maps: one button lit")
		_expect(map.scene_file_path.get_file().get_basename(), String(button.name).to_lower(), "maps: the one of the button")
		_press("Attacks/Tower")
		await _ticks(4)
		var is_castle := button.name == &"Castle"
		_expect(_room.game.get_node("%Shots").get_child_count() > 0, is_castle, "maps: towers only in the castle")
		_room.day_night().hour = 0.3
		_expect(is_equal_approx(_room.day_night().hour, 0.3), true, "maps: the hour changes")

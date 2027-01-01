extends "res://tests/test_match.gd"
## Each effect of the match is drawn in its layer, whoever asks for it.

const AT := Vector2(300, 290)

var _effects: Effects


func _play() -> void:
	for test: Callable in [_test_middle, _test_top, _test_floor, _test_callers, _test_shots, _test_cart, _test_place, _test_unknown, _test_clear]:
		await _start(false)
		_effects = _game.get_node("%Effects")
		await test.call()
		await _stop()


func _test_middle() -> void:
	var extra: Ball = _game.ball_scene.instantiate()
	_game.get_node("%Balls").add_child(extra)
	for effect: StringName in [&"explosion", &"pickup", &"dust", &"splinters", &"rubble"]:
		var sprite := _added(_effects.play.bind(effect, AT))
		for under: Node in [_game.get_node("%Train"), _game.get_node("%Train").get_node("%Smoke"), _game.get_node("%CartRed"), _game.get_node("%CartBlue")]:
			_expect(_is_over(sprite, under), true, "middle: %s over %s" % [effect, under.name])
		for ball: Node in [_game.get_node("%Ball"), extra]:
			_expect(_is_over(ball, sprite), true, "middle: %s under the ball" % effect)


func _test_top() -> void:
	var ball := _game.get_node("%Ball")
	for effect: StringName in [&"parry", &"impact", &"muzzle"]:
		_expect(_is_over(_added(_effects.play.bind(effect, AT)), ball), true, "top: %s over the ball" % effect)
	for kind: StringName in [&"goal", &"hit", &"miss"]:
		_expect(_is_over(_added(_effects.blast.bind(kind, AT)), ball), true, "top: %s blast over the ball" % kind)


func _test_floor() -> void:
	var obstacle := _obstacle()
	var crater := _added(_effects.add_crater.bind(AT))
	for over: Node in [obstacle, _game.get_node("%Train"), _game.get_node("%CartRed")]:
		_expect(_is_over(over, crater), true, "floor: crater under %s" % over.name)


func _test_callers() -> void:
	var middle := _effects.get_node("Middle")
	_game.get_node("%Items").explode(AT)
	_expect(middle.get_child_count(), 1, "callers: the explosion of a car")
	_obstacle().break_apart()
	_expect(middle.get_child_count(), 2, "callers: an obstacle that breaks")
	_launch(AT, Vector2(400, 0))
	_game._on_goal_entered(_game.get_node("%Ball"), 1)
	_expect(_effects.get_node("Top").get_child_count(), 1, "callers: a goal")
	_expect(_game.get_node("%Items").find_children("*", "AnimatedSprite2D", false, false).size(), 0, "callers: nothing among the items")


func _test_shots() -> void:
	var shots: Shots = _game.get_node("%Shots")
	var shot := shots.add_shot(shots.shot_scene, _game.get_node("%CartRed"))
	shot.set_physics_process(false)
	shot.from = Vector2(480, 290)
	shot.to = Vector2(120, 450)
	shots.on_fired(shot)
	_expect(_count("Top"), 1, "shots: the muzzle")
	shots._on_arrived(shot)
	_expect([_count("Top"), _count("Floor")], [2, 1], "shots: a miss explodes and leaves a crater")
	shots._on_blocked(shot, _obstacle())
	_expect([_count("Top"), _count("Middle")], [3, 1], "shots: an obstacle stops it and breaks")


func _test_cart() -> void:
	var cart: Cart = _game.get_node("%CartRed")
	var items: Items = _game.get_node("%Items")
	var power_up: PowerUp = items.power_up_scene.instantiate()
	power_up.position = AT
	power_up.kind = load("res://assets/power_ups/kinds/boost.tres")
	items._on_taken(power_up, cart)
	power_up.free()
	_expect(_count("Middle"), 1, "cart: takes a power-up")
	_launch(cart.global_position + Vector2(60, 0), Vector2(-400, 0))
	await _until(func() -> bool: return _count("Top") > 0, 60)
	_expect(_count("Top"), 1, "cart: the ball hits it")


func _count(layer: String) -> int:
	return _effects.get_node(layer).get_child_count()


func _test_place() -> void:
	_expect(_added(_effects.play.bind(&"parry", Vector2(100.4, 200.6))).global_position, Vector2(100, 201), "place: whole pixels")


func _test_unknown() -> void:
	_expect(_added(_effects.play.bind(&"nothing", AT)), null, "unknown: no effect")
	_expect(_added(_effects.blast.bind(&"nothing", AT)), null, "unknown: no blast")


func _test_clear() -> void:
	_effects.play(&"dust", AT)
	_effects.play(&"parry", AT)
	_effects.add_crater(AT)
	_effects.clear()
	await _ticks(2)
	_expect(_all().size(), 0, "clear: nothing stays")


## What a call leaves in the layers, or null.
func _added(make: Callable) -> Node2D:
	var known := _all()
	make.call()
	for one in _all():
		if one not in known:
			return one
	return null


func _all() -> Array[Node]:
	var all: Array[Node] = []
	for layer in _effects.get_children():
		all.append_array(layer.get_children())
	return all


func _obstacle() -> Obstacle:
	var items: Items = _game.get_node("%Items")
	var obstacle: Obstacle = items.obstacle_scenes[0].instantiate()
	obstacle.position = AT
	items.add_child(obstacle)
	return obstacle


## By height, and by the order in the tree when it is the same.
func _is_over(one: Node, other: Node) -> bool:
	var heights := [_height(one), _height(other)]
	return one.is_greater_than(other) if heights[0] == heights[1] else heights[0] > heights[1]


func _height(node: Node) -> int:
	var height := 0
	while node is CanvasItem:
		height += node.z_index
		if not node.z_as_relative:
			break
		node = node.get_parent()
	return height

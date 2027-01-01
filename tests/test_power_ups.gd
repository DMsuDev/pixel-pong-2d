extends "res://tests/test_match.gd"
## Who gets a power-up, what each one does, and that everything goes back to normal.

const POWER_TICKS := 720

var _red: Team
var _blue: Team
var _items: Items
var _ball: Ball


func _play() -> void:
	for test: Callable in [_test_kinds, _test_taken, _test_lost, _test_speed, _test_grow, _test_shield, _test_shield_shot, _test_magnet, _test_multiball, _test_mirror, _test_mirror_break, _test_mirror_lost, _test_row]:
		await _start(false)
		_red = _game.get_node("%RedTeam")
		_blue = _game.get_node("%BlueTeam")
		_items = _game.get_node("%Items")
		_ball = _game.get_node("%Ball")
		_game.set_physics_process(false)
		await test.call()
		await _stop()


func _test_kinds() -> void:
	var ids: Array = _items.kinds.map(func(kind: PowerKind) -> StringName: return kind.id)
	_expect(ids, [&"boost", &"magnet", &"multiball", &"grow", &"shield", &"freeze", &"mirror"], "kinds: the seven of them")
	var frames: SpriteFrames = load("res://assets/power_ups/power_ups.tres")
	var row: Node = (load("res://scenes/match/power_row.tscn") as PackedScene).instantiate()
	for kind: PowerKind in _items.kinds:
		_expect(frames.has_animation(kind.id), true, "kinds: %s has its animation" % kind.id)
		# The balls get theirs at once, so there is nothing to show.
		if kind.target != PowerKind.Target.BALLS:
			_expect(row.has_node(String(kind.id).capitalize()), true, "kinds: %s has its icon" % kind.id)
	row.free()


func _test_taken() -> void:
	for kind: StringName in [&"boost", &"magnet", &"grow", &"shield", &"mirror"]:
		await _give(kind, -1)
		_expect(_red.has_power(kind), true, "taken: %s works for the player who takes it" % kind)
		_expect(_blue.has_power(kind), false, "taken: %s does not work for the rival" % kind)
	await _give(&"freeze", -1)
	_expect([_red.has_power(&"freeze"), _blue.has_power(&"freeze")], [false, true], "taken: freeze goes to the rival")
	await _ticks(POWER_TICKS + 10)
	for kind: PowerKind in _items.kinds:
		_expect(_red.has_power(kind.id) or _blue.has_power(kind.id), false, "taken: %s ends" % kind.id)


func _test_lost() -> void:
	_red.cart.position.y = 160.0
	var power_up := _items.add_power_up(&"boost", Vector2(200, 400), -1)
	power_up.velocity = Vector2(-120, 0)
	await _ticks(200)
	_expect(is_instance_valid(power_up), false, "lost: it leaves the court")
	_expect(_red.has_power(&"boost"), false, "lost: nobody gets it")


func _test_speed() -> void:
	_red.start_power(_items.kind_of(&"boost"))
	_blue.start_power(_items.kind_of(&"freeze"))
	for team: Team in [_red, _blue]:
		team.cart.position.y = team.cart.rail_top
	Input.action_press("p1_down")
	Input.action_press("p2_down")
	await _ticks(30)
	var fast := _red.cart.position.y - _red.cart.rail_top
	var slow := _blue.cart.position.y - _blue.cart.rail_top
	Input.action_release("p1_down")
	Input.action_release("p2_down")
	_expect(absf(fast / slow - 3.0) < 0.2, true, "speed: 1.5 against 0.5, got %.0f and %.0f px" % [fast, slow])


func _test_grow() -> void:
	var cart := _red.cart
	var height := cart.half_height()
	cart.position.y = cart.rail_bottom
	_red.start_power(_items.kind_of(&"grow"))
	await _ticks(3)
	_expect(cart.half_height() / height > 1.3, true, "grow: the cart is bigger")
	_expect(cart.position.y + cart.half_height() <= cart.rail_bottom + height + 0.1, true, "grow: it does not enter the wall")
	await _ticks(POWER_TICKS)
	_expect(cart.half_height(), height, "grow: goes back to its size")


func _test_shield() -> void:
	_red.start_power(_items.kind_of(&"shield"))
	_red.cart.position.y = 160.0
	_launch(Vector2(200, 400), Vector2(-400, 0))
	await _until(func() -> bool: return _ball.velocity.x > 0.0, 200)
	_expect(_ball.velocity.x > 0.0, true, "shield: the ball goes back")
	_expect(_game.score, [0, 0] as Array[int], "shield: no goal")
	_expect(_red.has_power(&"shield"), false, "shield: only works once")
	await _ticks(150)
	_expect(_red.shield_wall.visible, false, "shield: its pieces go away")
	_launch(Vector2(200, 400), Vector2(-400, 0))
	await _ticks(100)
	_expect(_game.score, [0, 1] as Array[int], "shield: the next one is a goal")


func _test_shield_shot() -> void:
	_red.start_power(_items.kind_of(&"shield"))
	var shots: Shots = _game.get_node("%Shots")
	var shot := shots.aim(-1)
	shot.aim(Vector2(480, 200))
	shot.fire()
	await _ticks(120)
	_expect(_red.cart.is_working(), true, "shield: stops a cannon ball")
	_expect(_red.has_power(&"shield"), false, "shield: and it is spent")


func _test_magnet() -> void:
	var places: Array[float] = []
	for has_magnet: bool in [false, true]:
		if has_magnet:
			_red.start_power(_items.kind_of(&"magnet"))
		_launch(Vector2(400, 350), Vector2(-400, 0))
		await _until(func() -> bool: return _ball.position.x < 200.0, 200)
		places.append(_ball.position.y)
	_expect(places[1] < places[0] - 8.0, true, "magnet: brings the ball closer, %s" % [places])


func _test_multiball() -> void:
	_launch(Vector2(400, 290), Vector2(400, 0))
	_ball.last_side = -1
	await _give(&"multiball", -1)
	_expect(_game.active_balls().size(), 3, "multiball: two more balls")
	for ball: Ball in _game.active_balls():
		_expect(is_equal_approx(ball.velocity.length(), 400.0), true, "multiball: with the same speed")
	_red.cart.position.y = 160.0
	_blue.cart.position.y = 160.0
	var goals := 0
	for ball: Ball in _game.active_balls():
		ball.position = Vector2(860, 400)
		ball.velocity = Vector2(400, 0)
		goals += 1
		await _until(func() -> bool: return _game.score[0] == goals, 100)
		_expect(_game.score[0], goals, "multiball: every goal counts")
		_expect(_game.state, Match.State.SERVING if goals == 3 else Match.State.PLAYING, "multiball: serves after the last ball")
	await _ticks(4)
	_expect(_root.get_tree().get_nodes_in_group(&"balls").size(), 1, "multiball: one ball for the serve")


func _test_mirror() -> void:
	var map: Arena = _game.get_node("%Map").get_child(0)
	_expect([_red.mirror_cart.is_working(), map.has_rail(-1)], [false, false], "mirror: the tavern has none")
	_red.cart.position.y = 200.0
	_red.start_power(_items.kind_of(&"mirror"))
	await _ticks(2)
	_expect([_red.mirror_cart.is_working(), map.has_rail(-1)], [true, true], "mirror: the cart and its rails come")
	_expect(_red.mirror_cart.position.y, 379.0, "mirror: opposite to the other one")
	Input.action_press("p1_down")
	await _ticks(20)
	Input.action_release("p1_down")
	await _ticks(60)
	_expect(is_equal_approx(_red.mirror_cart.position.y + _red.cart.position.y, 579.0), true, "mirror: moves the other way")
	_launch(Vector2(330, _red.mirror_cart.position.y), Vector2(-400, 0))
	await _ticks(20)
	_expect(_ball.velocity.x > 0.0, true, "mirror: it hits the ball")
	await _ticks(POWER_TICKS)
	_expect([_red.mirror_cart.is_working(), map.has_rail(-1)], [false, false], "mirror: both leave")


func _test_mirror_break() -> void:
	var longer: PowerKind = _items.kind_of(&"mirror").duplicate()
	longer.time = 60.0
	_red.start_power(longer)
	await _ticks(2)
	_red.cart.take_shot()
	Input.action_press("p1_down")
	await _ticks(60)
	Input.action_release("p1_down")
	_expect(_red.mirror_cart.position.y < 200.0, true, "mirror: still works with the other one broken")
	await _until(func() -> bool: return _red.cart.is_working(), 500)
	await _ticks(2)
	_expect(absf(_red.mirror_cart.position.y + _red.cart.position.y - 579.0) < 0.5, true, "mirror: comes back opposite to the other one")


## A cannon ball destroys the cart of the power-up and its rail, but never the rail of a map.
func _test_mirror_lost() -> void:
	var map: Arena = _game.get_node("%Map").get_child(0)
	_red.start_power(_items.kind_of(&"mirror"))
	await _ticks(2)
	_expect([map.has_rail(-1), map.has_rail(1)], [true, false], "mirror lost: only its player has the rail")
	_red.mirror_cart.take_shot()
	await _ticks(2)
	_expect([_red.has_power(&"mirror"), map.has_rail(-1)], [false, false], "mirror lost: the power-up ends")
	_expect(_red.mirror_cart.visible, true, "mirror lost: the pieces are seen")
	await _ticks(120)
	_expect(map.get_node("%MirrorRails").visible, false, "mirror lost: the rail has fallen apart")
	await _ticks(400)
	_expect(_red.mirror_cart.is_working(), false, "mirror lost: it does not come back")
	_red.start_power(_items.kind_of(&"mirror"))
	_expect(_red.mirror_cart.is_working(), true, "mirror lost: another power-up brings a new one")
	_blue.always_mirror = true
	_blue.mirror_cart.take_shot()
	await _until(_blue.mirror_cart.is_working, 600)
	_expect(_blue.mirror_cart.is_working(), true, "mirror lost: the one of a map comes back")


func _test_row() -> void:
	var row: PowerRow = _game.get_node("Hud/RedPowers")
	_red.start_power(_items.kind_of(&"grow"))
	_red.start_power(_items.kind_of(&"mirror"))
	await _root.get_tree().process_frame
	await _root.get_tree().process_frame
	var shown := row.get_children().filter(func(icon: Node2D) -> bool: return icon.visible)
	_expect(shown.map(func(icon: Node) -> String: return icon.name), ["Grow", "Mirror"], "row: shows what works")


## Throws a power-up straight at a cart.
func _give(kind: StringName, side: int) -> void:
	var team := _red if side < 0 else _blue
	var power_up := _items.add_power_up(kind, team.cart.position + Vector2(-side * 60, 0), side)
	power_up.velocity = Vector2(side * 120, 0)
	await _ticks(60)

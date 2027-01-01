extends RefCounted
## The rules of a match, played for real with the physics of the game.

const MATCH := "res://scenes/match/match.tscn"
## Simulated ticks for each real one. Each tick still lasts the same for the game.
const FAST := 20

var _errors: Array[String] = []
var _root: Window
var _game: Match
## Trains would get in the way of the tests that measure the ball.
var has_trains := false


func run(root: Node) -> Array[String]:
	_root = root as Window
	var ticks := Engine.physics_ticks_per_second
	var steps := Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = ticks * FAST
	Engine.max_physics_steps_per_frame = 400
	Engine.time_scale = FAST
	await _play()
	Engine.physics_ticks_per_second = ticks
	Engine.max_physics_steps_per_frame = steps
	Engine.time_scale = 1.0
	return _errors


func _play() -> void:
	await _test_cart()
	await _test_turning_back()
	await _test_angles()
	await _test_side_hit()
	await _test_limits()
	await _test_parry()
	await _test_goals()
	await _test_pause()
	await _test_players()
	await _test_court()
	_test_shared_scenes()


func _test_cart() -> void:
	await _start(false)
	var cart: Cart = _game.get_node("%CartRed")
	cart.position.y = cart.rail_top
	Input.action_press("p1_down")
	var from := cart.position.y
	await _ticks(12)
	_expect(cart.position.y - from < 15.0, true, "cart: has weight when it starts")
	await _ticks(30)
	Input.action_release("p1_down")
	from = cart.position.y
	await _ticks(60)
	_expect(absf(cart.position.y - from - 63.0) < 6.0, true, "cart: rolls about 60 px, got %.1f" % (cart.position.y - from))
	_expect(cart.is_skidding, false, "cart: rolling makes no sparks")
	Input.action_press("p1_down")
	await _ticks(200)
	_expect(cart.position.y, cart.rail_bottom, "cart: rests at the end of the rail")
	Input.action_release("p1_down")
	Input.action_press("p1_up")
	await _ticks(200)
	_expect(cart.position.y, cart.rail_top, "cart: rests at the top of the rail")
	Input.action_release("p1_up")
	_expect(_game.get_node("%CartBlue").position.y, 290.0, "cart: the other player does not move")
	await _stop()


func _test_turning_back() -> void:
	await _start(false)
	var cart: Cart = _game.get_node("%CartRed")
	for run_up: int in [8, 40]:
		cart.position.y = cart.rail_top
		Input.action_press("p1_down")
		await _ticks(run_up)
		Input.action_release("p1_down")
		Input.action_press("p1_up")
		await _ticks(3)
		_expect(cart.get_node("%Sparks").emitting, run_up == 40, "turn: sparks only when it is fast, %d ticks" % run_up)
		var from := cart.position.y
		await _ticks(20)
		_expect(cart.get_node("%Sparks").emitting, false, "turn: the sparks end")
		if run_up == 40:
			_expect(cart.position.y > from, true, "turn: slides before it goes back")
		Input.action_release("p1_up")
		await _ticks(60)
	# Released before the end, it bounces a little and never leaves the rail.
	cart.position.y = cart.rail_bottom - 80.0
	Input.action_press("p1_down")
	await _until(func() -> bool: return cart.position.y == cart.rail_bottom, 100)
	Input.action_release("p1_down")
	await _ticks(8)
	var back := cart.rail_bottom - cart.position.y
	_expect(back > 1.0 and back < 10.0, true, "end: a short bounce, got %.1f" % back)
	await _stop()


func _test_angles() -> void:
	await _start(false)
	var ball: Ball = _game.get_node("%Ball")
	for side: String in ["%CartRed", "%CartBlue"]:
		var cart: Cart = _game.get_node(side)
		for place: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var y := cart.position.y + place * (cart.half_height() + 8.0)
			_launch(Vector2(480, y), Vector2(cart.side, 0) * 380.0)
			var hit := [false]
			ball.cart_hit.connect(func(_cart: Cart, _parried: bool) -> void: hit[0] = true, CONNECT_ONE_SHOT)
			await _until(func() -> bool: return hit[0] or _game.score != [0, 0], 400)
			_expect(hit[0], true, "angle: %s returns a ball at %s" % [side, place])
			var angle := rad_to_deg(atan2(ball.velocity.y, -cart.side * ball.velocity.x))
			_expect(absf(angle - place * 55.0) < 3.0, true, "angle: %s at %s gives %.1f" % [side, place, angle])
			_expect(is_equal_approx(ball.speed, 399.0), true, "speed: 5 %% more, got %s" % ball.speed)
	await _stop()


## A cart that runs over the ball from above or below saves it, and the ball never gets stuck.
func _test_side_hit() -> void:
	await _start(false)
	var ball: Ball = _game.get_node("%Ball")
	var cart: Cart = _game.get_node("%CartRed")
	for x: float in [100.0, 115.0, 130.0, 145.0]:
		for from: float in [cart.rail_top, cart.rail_bottom]:
			var way := 1.0 if from == cart.rail_top else -1.0
			cart.position.y = 290.0 - way * 60.0
			Input.action_press("p1_down" if way > 0 else "p1_up")
			await _ticks(30)
			_launch(Vector2(x, cart.position.y + way * 41.0), Vector2(-380.0, 0.0))
			await _ticks(20)
			_expect(ball.velocity.x > 0.0, true, "side hit at %s, way %s: the ball goes back" % [x, way])
			await _ticks(60)
			_expect(ball.position.x > 200.0, true, "side hit at %s, way %s: the ball leaves the cart" % [x, way])
			Input.action_release("p1_down")
			Input.action_release("p1_up")
	await _stop()


## Thousands of points at full speed: the ball stays between the walls and never crosses a cart.
func _test_limits() -> void:
	await _start(false)
	var ball: Ball = _game.get_node("%Ball")
	var red: Cart = _game.get_node("%CartRed")
	for i in 60:
		var angle := deg_to_rad(randf_range(-55.0, 55.0))
		_launch(Vector2(480, randf_range(135.0, 445.0)), Vector2.from_angle(angle) * Vector2(-1, 1) * ball.max_speed)
		var inside := [true]
		for tick in 200:
			await _root.get_tree().physics_frame
			# The cart always covers the ball, so the ball must come back.
			red.position.y = clampf(ball.position.y, red.rail_top, red.rail_bottom)
			inside[0] = inside[0] and ball.position.y > 130.0 and ball.position.y < 450.0
			if ball.velocity.x > 0.0:
				break
		_expect(ball.velocity.x > 0.0, true, "limits: shot %d is returned at full speed" % i)
		_expect(inside[0], true, "limits: shot %d stays in the court" % i)
		_expect(ball.speed <= ball.max_speed, true, "limits: maximum speed")
	await _stop()


func _test_parry() -> void:
	await _start(false)
	var ball: Ball = _game.get_node("%Ball")
	var cart: Cart = _game.get_node("%CartRed")
	var parries: Array[bool] = []
	ball.cart_hit.connect(func(_cart: Cart, parried: bool) -> void: parries.append(parried))
	_launch(Vector2(200, 290), Vector2(-380, 0))
	await _ticks(5)
	cart.parry()
	await _until(func() -> bool: return not parries.is_empty(), 60)
	_expect(parries, [true] as Array[bool], "parry: hits in the window")
	_expect(is_equal_approx(ball.speed, 380.0 * (1.0 + ball.parry_gain)), true, "parry: faster, got %s" % ball.speed)
	_expect(cart.can_parry(), true, "parry: no wait after a good one")
	ball.place(Vector2(480, 290), 1.0)
	cart.parry()
	await _ticks(20)
	_expect(cart.can_parry(), false, "parry: a miss has to wait")
	await _ticks(64)
	_expect(cart.can_parry(), false, "parry: still waiting after 0.7 s")
	await _ticks(10)
	_expect(cart.can_parry(), true, "parry: ready after 0.75 s")
	parries.clear()
	cart.parry()
	await _ticks(20)
	_launch(Vector2(170, 290), Vector2(-380, 0))
	await _until(func() -> bool: return not parries.is_empty(), 60)
	_expect(parries, [false] as Array[bool], "parry: too early is a normal hit")
	await _stop()


func _is_playing(stream: AudioStream) -> bool:
	return stream != null and Audio.get_node("%Music").get_children().any(
		func(player: AudioStreamPlayer) -> bool: return player.playing and player.stream == stream)


func _test_goals() -> void:
	await _start(false)
	MatchSetup.goals = 3
	var ball: Ball = _game.get_node("%Ball")
	_launch(Vector2(200, 440), Vector2(-700, 0))
	_game.get_node("%CartRed").position.y = 160.0
	await _until(func() -> bool: return _game.score != [0, 0], 100)
	_expect(_game.score, [0, 1] as Array[int], "goal: the right player scores on the left")
	_expect(ball.position, Vector2(480, 290), "goal: the ball goes back to the middle")
	_expect(_game.get_node("%BlueScore/%Number").text, "1", "goal: the banner shows it")
	var number: Label = _game.get_node("%BlueScore/%Number")
	for goals in [7, 11, 10]:
		_game.get_node("%BlueScore").show_score(goals)
		_expect(number.get_minimum_size().x <= 50.0, true, "goal: %d fits in the banner" % goals)
	_game.get_node("%BlueScore").show_score(1)
	var waited := [0]
	await _until(func() -> bool:
		waited[0] += 1
		return _game.state == Match.State.PLAYING, 200)
	_expect(waited[0] < 120, true, "goal: serves again in less than a second, %d ticks" % waited[0])
	_expect(ball.velocity.x < 0.0, true, "goal: the player who conceded receives")
	_expect(is_equal_approx(ball.speed, 380.0), true, "goal: back to the starting speed")
	for i in 2:
		_game.get_node("%CartRed").position.y = 160.0
		_launch(Vector2(200, 440), Vector2(-700, 0))
		await _until(func() -> bool: return _game.score[1] == 2 + i, 100)
	_expect(_game.state, Match.State.OVER, "goal: three goals end the match")
	_expect(_is_playing(_game.victory_music), true, "end: the victory music plays")
	await _ticks(300)
	_expect(_game.score, [0, 3] as Array[int], "end: nobody scores any more")
	_expect(_game.get_node("%ResultMenu/%Winner").text, "Blue wins", "end: names the winner")
	_expect(_game.get_node("%ResultMenu/%FinalScore").text, "0 - 3", "end: shows the score")
	# The sign waits in frames, and a slow frame holds up to 400 ticks.
	await _until(func() -> bool: return _root.gui_get_focus_owner() != null, 4000)
	_expect(_root.gui_get_focus_owner() != null, true, "end: the sign answers to the keyboard")
	await _stop()


func _test_pause() -> void:
	await _start(false)
	var ball: Ball = _game.get_node("%Ball")
	_launch(Vector2(480, 290), Vector2(-380, 100))
	await _ticks(10)
	_root.get_tree().paused = true
	var at := ball.position
	await _ticks(100)
	_expect(ball.position, at, "pause: the ball stops")
	_root.get_tree().paused = false
	await _ticks(10)
	_expect(ball.position != at, true, "pause: the ball goes on")
	await _stop()


func _start(versus_ai: bool) -> void:
	seed(7)
	MatchSetup.versus_ai = versus_ai
	MatchSetup.goals = 7
	_game = load(MATCH).instantiate()
	_root.add_child(_game)
	_game.get_node("%Train").has_calls = has_trains
	await _ticks(2)


func _stop() -> void:
	_game.queue_free()
	MatchSetup.versus_ai = false
	MatchSetup.goals = 7
	await _ticks(2)


## Each cart takes its side, name, color and keys from its player.
func _test_players() -> void:
	await _start(false)
	var red: PlayerProfile = load("res://assets/match/player_red.tres")
	var blue: PlayerProfile = load("res://assets/match/player_blue.tres")
	_expect([red.side, red.title, red.color, red.prefix], [-1, "Red", Color("e8664c"), "p1"], "players: the red one")
	_expect([blue.side, blue.title, blue.color, blue.prefix], [1, "Blue", Color("58a8d8"), "p2"], "players: the blue one")
	var hints: Node = _game.get_node("%ControlsHints")
	var teams: Array[Team] = [_game.get_node("%RedTeam"), _game.get_node("%BlueTeam")]
	for i in 2:
		var player: PlayerProfile = [red, blue][i]
		_expect([teams[i].cart.profile, teams[i].mirror_cart.profile], [player, player], "players: both carts of %s" % player.title)
		_expect(teams[i].cart.side, player.side, "players: the side of %s" % player.title)
		for key: ControlKey in hints.get_child(i).find_children("*", "ControlKey"):
			_expect(String(key.action).begins_with(player.prefix + "_"), true, "players: the hint of %s" % player.title)
	_expect(_game.get_node("%ResultMenu").players, [red, blue] as Array[PlayerProfile], "players: the sign of the winner")
	var cart: Cart = teams[1].cart
	var from := cart.position.y
	Input.action_press("p2_down")
	await _ticks(12)
	Input.action_release("p2_down")
	_expect(cart.position.y > from, true, "players: the second one moves with its keys")
	await _stop()


## The AI reads where the walls are, so moving one is enough.
func _test_court() -> void:
	await _start(true)
	var ai: AiController = _game.get_node("%Ai")
	var radius: float = (_game.get_node("%Ball") as Ball).radius()
	_expect(ai.limits(radius), Vector2(132, 448), "court: the limits of the ball")
	ai.top_wall.position.y += 20.0
	_expect(ai.limits(radius), Vector2(152, 448), "court: they follow a wall")
	await _stop()


## A change in a base scene reaches both variants.
func _test_shared_scenes() -> void:
	for family: Array in [["cart/cart", "cart/cart_red", "cart/cart_blue"],
			["match/shield_wall", "match/shield_wall_red", "match/shield_wall_blue"],
			["match/score_banner", "match/score_banner_red", "match/score_banner_blue"],
			["obstacles/crystal", "obstacles/crystal_ice", "obstacles/crystal_violet"]]:
		for i in [1, 2]:
			var scene: PackedScene = load("res://scenes/%s.tscn" % family[i])
			var base := scene.get_state().get_node_instance(0)
			_expect("" if base == null else base.resource_path, "res://scenes/%s.tscn" % family[0], "scenes: %s has its base" % family[i])


## Puts the ball in play from any place.
func _launch(at: Vector2, velocity: Vector2) -> void:
	var ball: Ball = _game.get_node("%Ball")
	ball.place(at, signf(velocity.x))
	ball.speed = velocity.length()
	ball.velocity = velocity
	ball.set_physics_process(true)
	_game.state = Match.State.PLAYING


func _ticks(count: int) -> void:
	for i in count:
		await _root.get_tree().physics_frame


func _until(done: Callable, limit: int) -> int:
	for i in limit:
		if done.call():
			return i
		await _root.get_tree().physics_frame
	return limit


func _expect(actual: Variant, expected: Variant, what: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [what, expected, actual])

extends "res://tests/test_match.gd"
## Whole matches between two AIs. The better one has to win most of them.
func _play() -> void:
	var levels: Array[AiLevel] = []
	for level_name: String in ["easy", "normal", "hard"]:
		levels.append(load("res://assets/match/ai_%s.tres" % level_name))
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		await _start(true)
		MatchSetup.goals = 9
		_game.get_node("%PlayerOne").set_physics_process(false)
		var red: AiController = _game.get_node("%Ai").duplicate()
		red.cart = _game.get_node("%CartRed")
		red.ball = _game.get_node("%Ball")
		red.level = levels[pair.x]
		_game.add_child(red)
		_game.move_child(red, 0)
		_game.get_node("%Ai").level = levels[pair.y]
		var hits := [0]
		_game.get_node("%Ball").cart_hit.connect(func(_cart: Cart, _parried: bool) -> void: hits[0] += 1)
		var ticks := await _until(func() -> bool: return _game.state == Match.State.OVER, 120 * 60 * 12)
		_expect(_game.state, Match.State.OVER, "ai %s: the match ends" % pair)
		var points := _game.score[0] + _game.score[1]
		print("ai %s: %s, %.1f hits and %.1f s for each point" % [pair, _game.score, float(hits[0]) / points, ticks / 120.0 / points])
		if pair.x != pair.y:
			_expect(_game.score[1] > _game.score[0], true, "ai %s: the better one wins, %s" % [pair, _game.score])
		await _stop()

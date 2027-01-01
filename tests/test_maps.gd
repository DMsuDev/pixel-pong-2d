extends "res://tests/test_match.gd"
## Every map can be chosen and played, and the light of the day changes in all of them.

const NAMES: Array[String] = ["Tavern", "Dungeon", "Castle", "Cavern"]


func _play() -> void:
	for i in NAMES.size():
		MatchSetup.map = i
		await _start(false)
		_test_map(NAMES[i])
		await _test_prizes(NAMES[i])
		# Nobody plays, so the match could end before the towers shoot.
		_game.set_physics_process(false)
		await _test_clock(NAMES[i])
		if NAMES[i] == "Dungeon":
			await _test_chain()
		if NAMES[i] == "Castle":
			# On a busy computer the towers could already be shooting, so the match starts again.
			await _stop()
			await _start(false)
			await _test_towers()
		await _stop()
	MatchSetup.map = MatchSetup.RANDOM_MAP
	var seen: Dictionary[String, bool] = {}
	for i in 24:
		_game = load(MATCH).instantiate()
		_root.add_child(_game)
		seen[_map().name] = true
		await _stop()
	_expect(seen.size(), 4, "random: every map comes sooner or later")
	MatchSetup.map = 0


func _test_map(map_name: String) -> void:
	_expect(_map().name, StringName(map_name), "%s: it is the chosen map" % map_name)
	_expect(_is_playing(_game.maps.music_of(NAMES.find(map_name))), true, "%s: it has its music" % map_name)
	_expect(_game.get_node("%Map").get_child_count(), 1, "%s: it is the only one" % map_name)
	var has_mirror := map_name == "Dungeon"
	_expect(_map().rails == Arena.Rails.TWO, has_mirror, "%s: mirror rails" % map_name)
	for team: Team in [_game.get_node("%RedTeam"), _game.get_node("%BlueTeam")]:
		_expect(team.mirror_cart.is_working(), has_mirror, "%s: mirror cart" % map_name)
	_expect(_map().find_children("*", "Tower").size(), 4 if map_name == "Castle" else 0, "%s: towers" % map_name)
	_expect(_map().find_children("*", "Crystal").size(), 4 if map_name == "Cavern" else 0, "%s: crystals" % map_name)
	# Nobody has an advantage: turned half around, the crystals are the same.
	for crystal: Crystal in _map().find_children("*", "Crystal"):
		var twin := Vector2(960, 580) - crystal.position
		_expect(_is_clear_of_mirror_carts(crystal), true, "crystals: the second cart passes beside them")
		_expect(_map().find_children("*", "Crystal").any(func(other: Crystal) -> bool: return other.position == twin), true, "crystals: fair for both")


## The biggest second cart and a ball fit between its rails and the crystal.
## The second cart is only a prize where it is not already there.
func _test_prizes(map_name: String) -> void:
	var items: Items = _game.get_node("%Items")
	for side: int in [-1, 1]:
		for i in 60:
			items.scatter(Vector2(480, 290), side)
		await _ticks(1)
		var seen: Dictionary[StringName, bool] = {}
		for power_up: PowerUp in items.find_children("*", "PowerUp", true, false):
			seen[power_up.kind.id] = true
			power_up.free()
		_expect(seen.has(&"mirror"), map_name != "Dungeon", "%s: mirror prize for %d" % [map_name, side])
		_expect(seen.size(), items.kinds.size() - int(map_name == "Dungeon"), "%s: every other prize for %d" % [map_name, side])


func _is_clear_of_mirror_carts(crystal: Crystal) -> bool:
	for team: Team in [_game.get_node("%RedTeam"), _game.get_node("%BlueTeam")]:
		if absf(crystal.position.x - team.mirror_cart.global_position.x) < 37.0 + 17.0 + 24.0:
			return false
	return true


func _test_clock(map_name: String) -> void:
	var day_night: DayNight = _map().get_node("%DayNight")
	var from := day_night.hour
	_expect(absf(from - _map().first_hour()) < 0.05, true, "%s: it starts at the hour of the map" % map_name)
	_expect(_map().starts_at, Arena.Start.SUNSET, "%s: it starts before the night" % map_name)
	for i in 20:
		await _root.get_tree().process_frame
	_expect(day_night.hour != from, true, "%s: the time goes by" % map_name)
	day_night.is_running = false
	var brightness: Array[float] = []
	var torches: Array[float] = []
	for hour: float in [0.25, 0.75]:
		day_night.hour = hour
		brightness.append(day_night.color.get_luminance())
		torches.append(_root.get_tree().get_first_node_in_group(&"torch_lights").steady_energy)
	if map_name == "Cavern":
		_expect([brightness[0], torches[0]], [brightness[1], torches[1]], "Cavern: the sun never comes in")
	else:
		_expect(brightness[0] > brightness[1], true, "%s: the day is brighter" % map_name)
		_expect(torches[0] < torches[1], true, "%s: the torches light more at night" % map_name)
	# The day never jumps, not even from the end to the start.
	day_night.hour = 1.0
	var last := day_night.color
	day_night.hour = 0.0
	_expect(day_night.color.is_equal_approx(last), true, "%s: the next day starts where this one ends" % map_name)


## The chain goes with the main cart, and with the other one while the main one is broken.
func _test_chain() -> void:
	var team: Team = _game.get_node("%BlueTeam")
	team.cart.position.y = 200.0
	team.mirror_cart.position.y = 379.0
	await _ticks(2)
	var from := team.chain_travel
	team.cart.position.y += 30.0
	await _ticks(2)
	_expect(is_equal_approx(team.chain_travel - from, 30.0), true, "chain: it follows the cart")
	team.cart.take_shot()
	await _ticks(2)
	_expect(is_equal_approx(team.chain_travel - from, 30.0), true, "chain: it stays when the cart breaks")
	team.mirror_cart.position.y -= 20.0
	await _ticks(2)
	_expect(is_equal_approx(team.chain_travel - from, 50.0), true, "chain: it follows the second cart")


## Every tower shoots at the player of the other side and gets ready for the next time.
func _test_towers() -> void:
	var sides: Array[int] = []
	_game.get_node("%Shots").child_entered_tree.connect(func(node: Node) -> void:
		if node is Shot:
			sides.append(node.cart.side))
	var towers := _map().find_children("*", "Tower")
	for tower: Tower in towers:
		tower.time_left = 0.1
	await _ticks(120)
	_expect(sides.count(-1), 2, "towers: two shoot at the left player")
	_expect(sides.count(1), 2, "towers: two shoot at the right player")
	for tower: Tower in towers:
		_expect(tower.time_left >= tower.min_wait - 1.5, true, "towers: they load again")


func _map() -> Arena:
	return _game.get_node("%Map").get_child(0)

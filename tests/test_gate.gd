extends RefCounted
## Every change of screen goes through the gate, once, and leaves the game ready to play.

const SCREEN := "res://scenes/menu/backdrop.tscn"

var _errors: Array[String] = []
var _root: Window
var _changes := 0


func run(root: Node) -> Array[String]:
	_root = root as Window
	_root.get_tree().scene_changed.connect(func() -> void: _changes += 1)
	await _test_change()
	await _test_leaves()
	await _test_warmup()
	await _test_missing_scene()
	await _test_first_screen()
	return _errors


func _test_change() -> void:
	var button := Button.new()
	var presses: Array[int] = []
	button.pressed.connect(func() -> void: presses.append(1))
	_root.add_child(button)
	button.grab_focus()
	_root.get_tree().paused = true
	Gate.go_to(SCREEN, "Tavern", "First to 7")
	Gate.go_to(SCREEN)
	_expect(Gate.get_node("%Title").text, "Tavern", "change: a second order is ignored")
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	await _wait(0.2)
	_press_accept()
	_expect(presses.size(), 0, "change: keys do nothing behind the gate")
	await _until_free()
	_expect(_changes, 1, "change: only one")
	_expect(_root.get_tree().current_scene.scene_file_path, SCREEN, "change: the screen that was asked for")
	_expect(_root.get_tree().paused, false, "change: the pause ends")
	_expect(Gate.visible, false, "change: the gate goes away")
	_press_accept()
	_expect(presses.size(), 1, "change: keys work again")
	button.queue_free()


## The castle and the cavern have their own gate. The other maps use the default one.
func _test_leaves() -> void:
	var maps: MapList = load("res://assets/match/maps.tres")
	for map: int in [MatchSetup.RANDOM_MAP, 0, 1, 2, 3, 99]:
		var expected := &"CastleLeaves" if map in [1, 2, 3] else &"TavernLeaves"
		Gate.next_leaves = maps.gate_of(map)
		Gate.go_to(SCREEN, "", "", 3.0)
		_expect(_leaves().name, expected, "leaves: map %d" % map)
		Gate.next_leaves = null
		_expect(_leaves().name, expected, "leaves: map %d, they do not change while it is shut" % map)
		await _until_free()
		var shut: Array[float] = [0.0, 454.0 if map in [1, 2, 3] else 480.0]
		_leaves().part(0.0)
		_expect([_leaves().get_node("%Red").position.x, _leaves().get_node("%Blue").position.x], shut, "leaves: map %d, shut place" % map)
		for leaf: Sprite2D in [_leaves().get_node("%Red"), _leaves().get_node("%Blue")]:
			_leaves().part(_leaves().travel)
			var seen := leaf.transform * leaf.get_rect()
			_expect(seen.position.x >= 960.0 or seen.end.x <= 0.0, true, "leaves: map %d, %s leaves the screen" % [map, leaf.name])


func _leaves() -> GateLeaves:
	return Gate.get_node("%Leaves").get_child(0)


## The leaves do not move until every shader of the match has been drawn.
func _test_warmup() -> void:
	for path: String in ["res://scenes/match/match.tscn", "res://scenes/menu/main_menu.tscn"]:
		Gate.go_to(path, "", "", 3.0)
		await _root.get_tree().scene_changed
		_expect(_root.get_tree().get_nodes_in_group(ShaderWarmup.GROUP).size(), 1, "shaders: %s prepares them" % path)
		var is_early := false
		var limit := Time.get_ticks_msec() + 8000
		while Gate.is_busy and Time.get_ticks_msec() < limit:
			if _root.get_tree().get_first_node_in_group(ShaderWarmup.GROUP) != null:
				is_early = is_early or not Gate._is_blocking
			await _root.get_tree().process_frame
		_expect(is_early, false, "shaders: %s waits for them" % path)
		_expect(_root.get_tree().get_nodes_in_group(ShaderWarmup.GROUP).size(), 0, "shaders: %s leaves nothing" % path)


func _test_missing_scene() -> void:
	var before := _root.get_tree().current_scene
	Gate.go_to("res://scenes/nothing.tscn")
	await _until_free()
	_expect(_root.get_tree().current_scene, before, "missing: the current screen stays")
	_expect(Gate.visible, false, "missing: the gate opens again")


func _test_first_screen() -> void:
	_root.get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")
	await _root.get_tree().scene_changed
	_expect([Gate.visible, _leaves().get_node("%Red").position.x], [true, 0.0], "first screen: starts behind the gate")
	await _until_free()
	_expect(Gate.visible, false, "first screen: the gate opens")
	_root.get_tree().unload_current_scene()
	Audio.stop_music(0.0)
	await _wait(0.1)


func _until_free() -> void:
	var limit := Time.get_ticks_msec() + 8000
	while Gate.is_busy and Time.get_ticks_msec() < limit:
		await _root.get_tree().process_frame
	_expect(Gate.is_busy, false, "the gate ends its work")


func _press_accept() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		_root.push_input(event)


func _wait(seconds: float) -> void:
	await _root.get_tree().create_timer(seconds).timeout


func _expect(actual: Variant, expected: Variant, what: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [what, expected, actual])

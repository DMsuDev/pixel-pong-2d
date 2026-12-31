extends "res://tests/test_match.gd"
## The controls appear when a player needs them, hold the first serve and leave on their own.

const PATH := "user://test_hint.cfg"

var _hints: ControlsHints


func _play() -> void:
	var old_path: String = Settings.save_path
	var old_settings: GameSettings = Settings.current
	Settings.save_path = PATH
	ControlsHints.is_off = false
	for test: Callable in [_test_first_time, _test_against_ai, _test_choices, _test_learning, _test_devices, _test_keys, _test_pause]:
		Settings.current = GameSettings.new()
		Controls.apply()
		await test.call()
	ControlsHints.is_off = true
	Settings.save_path = old_path
	Settings.current = old_settings
	Controls.apply()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _open(versus_ai: bool) -> void:
	await _start(versus_ai)
	_hints = _game.get_node("%ControlsHints")


func _shown() -> Array[bool]:
	return [_hint(0).is_open, _hint(1).is_open]


func _seconds(time: float) -> void:
	await _ticks(roundi(time * ProjectSettings.get_setting("physics/common/physics_ticks_per_second")))


func _hint(player: int) -> PlayerHint:
	return _hints.get_child(player)


func _key(player: int, control: String) -> ControlKey:
	return _hint(player).find_children("*", "ControlKey").filter(
			func(key: ControlKey) -> bool: return key.control == StringName(control))[0]


func _key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	return event


func _push_key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.pressed = pressed
		_root.push_input(event)


func _test_first_time() -> void:
	await _open(false)
	_expect(_shown(), [true, true] as Array[bool], "first time: both players see them")
	await _seconds(_hints.time_limit - 0.5)
	_expect(_game.state, Match.State.SERVING, "first time: the ball waits")
	await _seconds(1.0)
	_expect(_shown(), [false, false] as Array[bool], "first time: they leave on their own")
	await _seconds(_game.first_serve_wait)
	_expect(_game.state, Match.State.PLAYING, "first time: then the ball leaves")
	await _stop()
	var stored := GameSettings.new()
	stored.load_from(PATH)
	_expect([stored.p1_knows_controls, stored.p2_knows_controls], [true, true], "first time: it is saved")
	await _open(false)
	_expect(_shown(), [false, false] as Array[bool], "second time: nobody sees them")
	await _seconds(_game.first_serve_wait + 0.2)
	_expect(_game.state, Match.State.PLAYING, "second time: the ball does not wait")
	await _stop()


func _test_against_ai() -> void:
	await _open(true)
	_expect(_shown(), [true, false] as Array[bool], "ai: only the person sees them")
	await _seconds(_hints.time_limit + 0.2)
	await _stop()
	await _open(false)
	_expect(_shown(), [false, true] as Array[bool], "ai: a second person still has to see them")
	await _stop()


func _test_choices() -> void:
	Settings.current.p1_knows_controls = true
	Settings.current.p2_knows_controls = true
	Settings.current.always_show_controls = true
	await _open(false)
	_expect(_shown(), [true, true] as Array[bool], "always: the settings bring them back")
	await _stop()
	_game = load(MATCH).instantiate()
	_game.get_node("%ControlsHints").show_mode = ControlsHints.ShowMode.NEVER
	_root.add_child(_game)
	_hints = _game.get_node("%ControlsHints")
	_expect(_shown(), [false, false] as Array[bool], "never: wins over the settings")
	await _stop()


func _test_learning() -> void:
	await _open(true)
	_push_key(KEY_W)
	_push_key(KEY_S)
	await _seconds(1.0)
	_expect(_key(0, "up").is_tried and not _key(0, "parry").is_tried, true, "learning: only the keys that were pressed light up")
	_expect(_hint(0).is_open, true, "learning: it waits for the third one")
	_push_key(KEY_D)
	_expect(_hint(0).is_open, true, "learning: the last light can be seen")
	await _seconds(_hints.learned_time + 0.2)
	_expect(_hint(0).is_open, false, "learning: it leaves early")
	await _seconds(_game.first_serve_wait + 0.2)
	_expect(_game.state, Match.State.PLAYING, "learning: and the ball comes early")
	await _stop()


func _test_devices() -> void:
	await _open(false)
	var icon: Sprite2D = _key(1, "parry").get_node("%Icon")
	_push_key(KEY_LEFT)
	_expect(icon.frame_coords, Vector2i(3, 1), "devices: an arrow key shows its arrow")
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.device = 1
	event.pressed = true
	_root.push_input(event)
	_expect(icon.frame_coords.x, Controls.button_icons[JOY_BUTTON_A], "devices: a gamepad shows its button")
	_expect(_key(0, "up").get_node("%Cap").visible, true, "devices: the other player keeps the keyboard")
	_push_key(KEY_UP)
	_expect(icon.frame_coords.x, 3, "devices: back to the keyboard")
	await _stop()


func _test_keys() -> void:
	Controls.rebind(&"p1_parry", _key_event(KEY_SPACE))
	await _open(false)
	var parry := _key(0, "parry")
	_expect(parry.get_node("%Letter").text, Controls.name_of(&"p1_parry", Controls.Device.KEYBOARD), "keys: the name of the changed key")
	var cap: Control = parry.get_node("%Cap")
	_expect(parry.get_node("%Letter").get_minimum_size().x < cap.size.x, true, "keys: a long name fits")
	_expect(_hint(0).get_node("%Spark").visible, false, "keys: the spark leaves its place to a wide key")
	var place: float = parry.global_position.x + cap.position.x
	_expect(place - _game.get_node("%CartRed").position.x >= 43.0, true, "keys: a wide key does not cover the cart")
	await _stop()


func _test_pause() -> void:
	await _open(false)
	_root.get_tree().paused = true
	await _seconds(_hints.time_limit + 0.2)
	_expect(_shown(), [true, true] as Array[bool], "pause: the time stops too")
	Controls.rebind(&"p1_up", _key_event(KEY_I))
	_root.get_tree().paused = false
	await _ticks(2)
	_expect(_key(0, "up").get_node("%Letter").text, "I", "pause: a key changed in the settings")
	await _stop()

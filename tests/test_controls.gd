extends RefCounted
## The game follows the device that each player uses, and a gamepad button can change without losing another one.

const PATH := "user://test_controls.cfg"
const KEYBOARD := 0
const GAMEPAD := 1

var _errors: Array[String] = []
var _root: Window
var _changes := 0


func run(root: Node) -> Array[String]:
	_root = root as Window
	var old_path: String = Settings.save_path
	var old_settings: GameSettings = Settings.current
	Settings.save_path = PATH
	Controls.changed.connect(_count)
	for test: Callable in [_test_pads, _test_device, _test_players, _test_forced, _test_buttons, _test_swaps, _test_saved, _test_page, _test_waiting, _test_menu_stick]:
		Settings.current = GameSettings.new()
		Controls.start_match(false)
		_push(_key(KEY_SHIFT))
		await test.call()
	Controls.changed.disconnect(_count)
	Settings.save_path = old_path
	Settings.current = old_settings
	Controls.apply()
	DirAccess.remove_absolute(PATH)
	return _errors


func _count() -> void:
	_changes += 1


func _test_pads() -> void:
	for case: Array in [[[], 0, [0, 1]], [[], 1, [0, 1]], [[0], 0, [0, 1]], [[0], 1, [1, 0]], [[3], 0, [3, 0]],
			[[3], 1, [0, 3]], [[0, 1], 1, [0, 1]], [[2, 5, 6], 0, [2, 5]]]:
		var connected: Array[int] = []
		connected.assign(case[0])
		_expect(Array(Controls.pads_for(connected, case[1])), case[2], "pads: %s for player %d" % [case[0], case[1] + 1])
	InputBindings.apply(Settings.current, [1, 0])
	_expect([_button(JOY_BUTTON_A, 0).is_action(&"p1_parry"), _button(JOY_BUTTON_A, 0).is_action(&"p2_parry")], [false, true], "pads: player 2 has the first one")
	_expect([_stick(-1.0, 0).is_action(&"p1_up"), _stick(-1.0, 0).is_action(&"p2_up")], [false, true], "pads: its stick too")
	_expect(_button(JOY_BUTTON_START, 0).is_action(&"pause") and _button(JOY_BUTTON_START, 1).is_action(&"pause"), true, "pads: both can pause")


func _test_device() -> void:
	_expect(Controls.device, KEYBOARD, "device: starts with the keyboard")
	_changes = 0
	_push(_stick(0.2, 0))
	_expect([Controls.device, _changes], [KEYBOARD, 0], "device: a stick at rest does not count")
	_push(_stick(0.9, 0))
	_expect([Controls.device, _changes], [GAMEPAD, 1], "device: a stick that moves does")
	_push(_stick(0.95, 0))
	_expect(_changes, 1, "device: it is said once")
	_push(_mouse(1.0))
	_expect(Controls.device, GAMEPAD, "device: a mouse that shakes does not count")
	_push(_mouse(20.0))
	_expect(Controls.device, KEYBOARD, "device: a mouse that moves does")
	_push(_button(JOY_BUTTON_B, 1))
	_expect(Controls.device, GAMEPAD, "device: any gamepad")


func _test_players() -> void:
	_push(_button(JOY_BUTTON_A, 1))
	_expect([Controls.device_of(0), Controls.device_of(1)], [KEYBOARD, GAMEPAD], "players: each one has its own")
	_push(_key(KEY_W))
	_expect(Controls.device_of(1), GAMEPAD, "players: the keys of one do not change the other")
	_push(_key(KEY_UP))
	_expect(Controls.device_of(1), KEYBOARD, "players: their own keys do")
	_push(_button(JOY_BUTTON_A, 1))
	Controls.start_match(true)
	_expect(Controls.device_of(0), GAMEPAD, "players: who plays alone keeps the device of the menu")
	Input.joy_connection_changed.emit(0, false)
	_expect([Controls.device, Controls.device_of(0)], [KEYBOARD, KEYBOARD], "players: without a gamepad, the keyboard")


func _test_forced() -> void:
	Controls.forced_device = Controls.Forced.GAMEPAD
	_push(_key(KEY_W))
	_expect([Controls.device, Controls.device_of(0)], [GAMEPAD, GAMEPAD], "forced: always the same")
	Controls.forced_device = Controls.Forced.NONE
	_expect(Controls.device, KEYBOARD, "forced: and back")


func _test_buttons() -> void:
	Controls.rebind(&"p1_parry", _button(JOY_BUTTON_X, 1))
	_expect([_button(JOY_BUTTON_X, 0).is_action(&"p1_parry"), _button(JOY_BUTTON_A, 0).is_action(&"p1_parry")], [true, false], "buttons: the new one works and the old one stops")
	_expect(InputBindings.button_of(&"p2_parry"), JOY_BUTTON_A, "buttons: the other player keeps theirs")
	_expect(InputBindings.key_of(&"p1_parry"), KEY_D, "buttons: the key stays")
	_expect(Controls.icon_of(&"p1_parry", GAMEPAD), Controls.button_icons[JOY_BUTTON_X], "buttons: its icon")
	_expect(Controls.name_of(&"pause", GAMEPAD), "Start", "buttons: without an icon, its name")
	Controls.rebind(&"p1_up", _button(JOY_BUTTON_Y, 0))
	_expect(_stick(-1.0, 0).is_action(&"p1_up"), true, "buttons: the stick always moves")
	Controls.rebind(&"p1_parry", _key(KEY_Q))
	_expect([InputBindings.key_of(&"p1_parry"), InputBindings.button_of(&"p1_parry")], [KEY_Q, JOY_BUTTON_X], "buttons: a new key leaves the button")


func _test_swaps() -> void:
	Controls.rebind(&"p1_parry", _button(JOY_BUTTON_DPAD_UP, 0))
	_expect(_buttons(), [JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_START], "swaps: only in the same gamepad")
	Settings.current = GameSettings.new()
	Controls.apply()
	# The pause leaves its button to one player, and cannot take the one of the other.
	Controls.rebind(&"p1_parry", _button(JOY_BUTTON_START, 0))
	_expect(_buttons(), [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_START, JOY_BUTTON_A], "swaps: with the pause")
	Controls.rebind(&"pause", _button(JOY_BUTTON_START, 0))
	_expect(Settings.current.button_bindings.is_empty(), true, "swaps: default buttons are not stored")


func _test_saved() -> void:
	Controls.rebind(&"p2_parry", _button(JOY_BUTTON_LEFT_SHOULDER, 1))
	Settings.current.gamepad_player = 1
	Settings.current.save_to(PATH)
	var loaded := GameSettings.new()
	loaded.load_from(PATH)
	_expect([loaded.button_bindings, loaded.gamepad_player], [Settings.current.button_bindings, 1], "saved: the buttons and who has the gamepad")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string('[game]\ngamepad_player=7\n[gamepad]\np1_parry="A"\np1_up=99\np1_down=3\n')
	file.close()
	loaded = GameSettings.new()
	loaded.load_from(PATH)
	_expect([loaded.button_bindings, loaded.gamepad_player], [{&"p1_down": 3} as Dictionary[StringName, int], 0], "saved: bad values are left out")


func _test_page() -> void:
	var screen := await _open_page()
	var parry := _key_button(screen, &"p1_parry")
	var up := _key_button(screen, &"p1_up")
	_expect([parry.text, parry.get_node("Icon").visible, up.get_node("Stick").visible], ["D", false, false], "page: the keys")
	_push(_stick(0.9, 1))
	_expect([parry.text, parry.get_node("Icon").visible, parry.get_node("Icon").frame_coords.x], ["", true, 7], "page: the buttons at once")
	_expect([up.get_node("Stick").visible, parry.get_node("Stick").visible], [true, false], "page: the stick next to what it does")
	_expect(_key_button(screen, &"pause").text, "Start", "page: a button with a name")
	_push(_key(KEY_SHIFT))
	_expect(parry.text, "D", "page: back to the keys")
	_expect(screen.get_node("%SingleGamepad").focus_mode, Control.FOCUS_NONE, "page: without a gamepad there is nothing to choose")
	await _close_page(screen)


func _test_waiting() -> void:
	var screen := await _open_page()
	var parry := _key_button(screen, &"p1_parry")
	_push(_stick(0.9, 0))
	parry.pressed.emit()
	_push(_stick(-0.9, 0))
	_expect(parry.text, "...", "waiting: a stick is not a button")
	_push(_button(JOY_BUTTON_B, 1))
	_expect(InputBindings.button_of(&"p1_parry"), JOY_BUTTON_B, "waiting: takes even the one that goes back")
	_expect(screen.state, HangingRig.State.HANGING, "waiting: which does nothing else")
	parry.pressed.emit()
	_push(_key(KEY_Q))
	_expect([InputBindings.key_of(&"p1_parry"), InputBindings.button_of(&"p1_parry")], [KEY_D, JOY_BUTTON_B], "waiting: a key cancels")
	_expect(parry.text, "D", "waiting: and the page shows the keys")
	parry.pressed.emit()
	_push(_button(JOY_BUTTON_Y, 0))
	_expect([InputBindings.button_of(&"p1_parry"), parry.get_node("Icon").visible], [JOY_BUTTON_B, true], "waiting: a button cancels a key")
	await _close_page(screen)


## The time goes by hand, so that it does not depend on the frames.
func _test_menu_stick() -> void:
	var stick: MenuStick = Controls.get_node("MenuStick")
	stick.set_process(false)
	var screen := await _open_page()
	screen.show_page(1)
	var music: SettingRow = screen.find_child("Music", true, false)
	var steps := [0]
	music.changed.connect(func(_value: float) -> void: steps[0] += 1)
	music.show_value(0.5)
	music.grab_focus()
	_tilt(stick, JOY_AXIS_LEFT_X, [0.2, 0.5, 0.7, 0.9, 1.0, 0.98, 1.0])
	_expect(steps[0], 1, "menu stick: one push is one step")
	_tilt(stick, JOY_AXIS_LEFT_X, [0.52, 0.48, 0.61, 0.4, 0.62])
	_expect(steps[0], 1, "menu stick: a stick that shakes is still the same push")
	_tilt(stick, JOY_AXIS_LEFT_X, [0.1, 0.9])
	_expect(steps[0], 2, "menu stick: it counts again after it comes back")
	stick._process(stick.repeat_delay - 0.05)
	_expect(steps[0], 2, "menu stick: held, it waits")
	stick._process(0.06)
	stick._process(stick.repeat_interval)
	_expect(steps[0], 4, "menu stick: and then repeats")
	_tilt(stick, JOY_AXIS_LEFT_X, [0.0])
	var moves := [0]
	var count := func(_control: Control) -> void: moves[0] += 1
	_root.gui_focus_changed.connect(count)
	_tilt(stick, JOY_AXIS_LEFT_X, [0.5])
	_tilt(stick, JOY_AXIS_LEFT_Y, [0.4, 0.8, 1.0, 0.55, 0.45, 0.55, 0.9])
	_expect([moves[0], steps[0]], [1, 4], "menu stick: a diagonal only moves the longer way")
	_tilt(stick, JOY_AXIS_LEFT_X, [0.0])
	_tilt(stick, JOY_AXIS_LEFT_Y, [0.0])
	_root.gui_focus_changed.disconnect(count)
	screen.show_page(2)
	var parry := _key_button(screen, &"p1_parry")
	_push(_button(JOY_BUTTON_Y, 0))
	parry.pressed.emit()
	_tilt(stick, JOY_AXIS_LEFT_Y, [1.0, 0.0])
	_expect(parry.text, "...", "menu stick: it does not cancel the wait for a button")
	await _close_page(screen)
	stick.set_process(true)


## Moves a real stick, as the game reads it.
func _tilt(stick: MenuStick, axis: JoyAxis, values: Array) -> void:
	for value: float in values:
		var event := _stick(value, 0)
		event.axis = axis
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		stick._process(0.001)


func _open_page() -> SettingsScreen:
	var screen: SettingsScreen = load("res://scenes/settings/settings_screen.tscn").instantiate()
	_root.add_child(screen)
	await _root.get_tree().process_frame
	screen.open()
	screen.settle()
	screen.show_page(2)
	return screen


func _close_page(screen: Node) -> void:
	screen.queue_free()
	await _root.get_tree().process_frame


func _key_button(screen: Node, action: StringName) -> KeyButton:
	return screen.find_children("*", "KeyButton", true, false).filter(
			func(key: KeyButton) -> bool: return key.action == action)[0]


func _buttons() -> Array:
	return InputBindings.ACTIONS.map(func(action: StringName) -> int: return InputBindings.button_of(action))


func _push(event: InputEvent) -> void:
	_root.push_input(event)


func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	return event


func _button(button: JoyButton, pad: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = pad
	event.pressed = true
	return event


func _stick(value: float, pad: int) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	event.device = pad
	return event


func _mouse(distance: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.screen_relative = Vector2(distance, 0)
	return event


func _expect(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [label, expected, actual])

extends RefCounted
## Every action needs a key, a gamepad button and a way to change the key without losing another one.

const PATH := "user://test_input.cfg"
const DEFAULT_KEYS: Dictionary[StringName, int] = {
	&"p1_up": KEY_W, &"p1_down": KEY_S, &"p1_parry": KEY_D,
	&"p2_up": KEY_UP, &"p2_down": KEY_DOWN, &"p2_parry": KEY_LEFT,
	&"pause": KEY_ESCAPE,
}

var _errors: Array[String] = []


func run(_root: Node) -> Array[String]:
	var settings := GameSettings.new()
	InputBindings.apply(settings)
	_expect(InputBindings.ACTIONS, DEFAULT_KEYS.keys(), "action list")
	_expect_keys(DEFAULT_KEYS, "defaults")
	_test_gamepads()

	InputBindings.rebind(settings, &"p1_up", KEY_I)
	_expect(InputBindings.key_of(&"p1_up"), KEY_I, "changed key")
	_expect(_key(KEY_W).is_action(&"p1_up"), false, "the old key stops working")
	_expect(_key(KEY_I).is_action(&"p1_up"), true, "the new key works")
	_test_gamepads()

	settings.save_to(PATH)
	InputBindings.apply(GameSettings.new())
	_expect_keys(DEFAULT_KEYS, "defaults are back")
	var loaded := GameSettings.new()
	loaded.load_from(PATH)
	InputBindings.apply(loaded)
	_expect(InputBindings.key_of(&"p1_up"), KEY_I, "key after a restart")
	DirAccess.remove_absolute(PATH)

	var swapped := GameSettings.new()
	InputBindings.apply(swapped)
	InputBindings.rebind(swapped, &"p1_up", KEY_S)
	_expect(InputBindings.key_of(&"p1_up"), KEY_S, "key taken from another action")
	_expect(InputBindings.key_of(&"p1_down"), KEY_W, "the other action gets the old key")
	InputBindings.rebind(swapped, &"p1_up", KEY_W)
	_expect_keys(DEFAULT_KEYS, "swapped back")
	_expect(swapped.key_bindings.is_empty(), true, "default keys are not stored")
	return _errors


func _test_gamepads() -> void:
	for player in 2:
		for other in 2:
			var works := player == other
			var prefix := "p%d_" % (player + 1)
			_expect(_button(JOY_BUTTON_A, other).is_action(prefix + "parry"), works, prefix + "parry on gamepad %d" % other)
			_expect(_button(JOY_BUTTON_DPAD_UP, other).is_action(prefix + "up"), works, prefix + "up on gamepad %d" % other)
			_expect(_stick(-1.0, other).is_action(prefix + "up"), works, prefix + "stick up on gamepad %d" % other)
			_expect(_stick(1.0, other).is_action(prefix + "down"), works, prefix + "stick down on gamepad %d" % other)
			_expect(_button(JOY_BUTTON_START, other).is_action(&"pause"), true, "pause on gamepad %d" % other)


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode as Key
	event.pressed = true
	return event


func _button(button: JoyButton, device: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = device
	event.pressed = true
	return event


func _stick(value: float, device: int) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	event.device = device
	return event


func _expect_keys(keys: Dictionary[StringName, int], label: String) -> void:
	for action in keys:
		_expect(InputBindings.key_of(action), keys[action], "%s: %s" % [label, action])


func _expect(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [label, expected, actual])

class_name InputBindings
extends Object
## Changes the key and the gamepad button of each action. The stick always stays as it is in the Input Map.

const ACTIONS: Array[StringName] = [
	&"p1_up", &"p1_down", &"p1_parry", &"p2_up", &"p2_down", &"p2_parry", &"pause",
]


## Physical keycode that the action uses now.
static func key_of(action: StringName) -> int:
	return _find_key(InputMap.action_get_events(action))


static func button_of(action: StringName) -> int:
	return _find_button(InputMap.action_get_events(action))


## Way of the stick that does the same as the action: -1 up, 1 down and 0 none.
static func stick_of(action: StringName) -> float:
	for event: InputEvent in _default_events(action):
		if event is InputEventJoypadMotion:
			return signf(event.axis_value)
	return 0.0


## If another action already uses the key, the two actions swap their keys.
static func rebind(settings: GameSettings, action: StringName, keycode: int) -> void:
	for other in ACTIONS:
		if other != action and key_of(other) == keycode:
			_store(settings.key_bindings, other, key_of(action), _find_key(_default_events(other)))
	_store(settings.key_bindings, action, keycode, _find_key(_default_events(action)))
	apply(settings)


## The same, but each player has a gamepad. The pause is in both, so a swap with it can reach the other player.
static func rebind_button(settings: GameSettings, action: StringName, button: int) -> void:
	var old := _chosen_button(settings, action)
	if button == old:
		return
	_store(settings.button_bindings, action, button, _find_button(_default_events(action)))
	for other in ACTIONS:
		if other != action and _share_gamepad(action, other) and _chosen_button(settings, other) == button:
			rebind_button(settings, other, old)
	apply(settings)


## Pads: number of the gamepad of each player.
static func apply(settings: GameSettings, pads: Array[int] = [0, 1]) -> void:
	for action in ACTIONS:
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = settings.key_bindings.get(action, _find_key(_default_events(action))) as Key
		InputMap.action_add_event(action, key)
		for original: InputEvent in _default_events(action):
			if original is InputEventKey:
				continue
			var event: InputEvent = original.duplicate()
			if event is InputEventJoypadButton:
				event.button_index = _chosen_button(settings, action)
			# The pause answers to every gamepad.
			if action != &"pause":
				event.device = pads[0 if action.begins_with("p1") else 1]
			InputMap.action_add_event(action, event)


static func _share_gamepad(one: StringName, other: StringName) -> bool:
	return one == &"pause" or other == &"pause" or one.left(2) == other.left(2)


static func _chosen_button(settings: GameSettings, action: StringName) -> int:
	return settings.button_bindings.get(action, _find_button(_default_events(action)))


static func _store(bindings: Dictionary[StringName, int], action: StringName, code: int, default_code: int) -> void:
	if code == default_code:
		bindings.erase(action)
	else:
		bindings[action] = code


static func _default_events(action: StringName) -> Array:
	return ProjectSettings.get_setting("input/" + action)["events"]


static func _find_key(events: Array) -> int:
	for event: InputEvent in events:
		if event is InputEventKey:
			return (event as InputEventKey).physical_keycode
	return KEY_NONE


static func _find_button(events: Array) -> int:
	for event: InputEvent in events:
		if event is InputEventJoypadButton:
			return (event as InputEventJoypadButton).button_index
	return JOY_BUTTON_INVALID

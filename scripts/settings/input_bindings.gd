class_name InputBindings
extends Object
## Changes the key of each action. Gamepad buttons always stay as they are in the Input Map.

const ACTIONS: Array[StringName] = [
	&"p1_up", &"p1_down", &"p1_parry", &"p2_up", &"p2_down", &"p2_parry", &"pause",
]


## Physical keycode that the action uses now.
static func key_of(action: StringName) -> int:
	return _find_key(InputMap.action_get_events(action))


## If another action already uses the key, the two actions swap their keys.
static func rebind(settings: GameSettings, action: StringName, keycode: int) -> void:
	for other in ACTIONS:
		if other != action and key_of(other) == keycode:
			_store(settings, other, key_of(action))
	_store(settings, action, keycode)
	apply(settings)


static func apply(settings: GameSettings) -> void:
	for action in ACTIONS:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var key := InputEventKey.new()
		key.physical_keycode = settings.key_bindings.get(action, _default_key(action)) as Key
		InputMap.action_add_event(action, key)


static func _store(settings: GameSettings, action: StringName, keycode: int) -> void:
	if keycode == _default_key(action):
		settings.key_bindings.erase(action)
	else:
		settings.key_bindings[action] = keycode


static func _default_key(action: StringName) -> int:
	return _find_key(ProjectSettings.get_setting("input/" + action)["events"])


static func _find_key(events: Array) -> int:
	for event: InputEvent in events:
		if event is InputEventKey:
			return (event as InputEventKey).physical_keycode
	return KEY_NONE

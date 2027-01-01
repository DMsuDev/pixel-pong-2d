extends Node
## Autoload "Controls": knows which device is in use, and how to show and change what each action does on it.

## The device, a gamepad or what an action does has changed.
signal changed

enum Device { KEYBOARD, GAMEPAD }
enum Forced { NONE, KEYBOARD, GAMEPAD }

const PLAYERS: Array[String] = ["p1", "p2"]

## Shows always the same device, for recordings.
@export var forced_device := Forced.NONE
@export_group("Detection")
## A stick that moves less than this is only resting.
@export_range(0.1, 1.0, 0.05) var stick_threshold := 0.5
## A mouse that moves less than this in one step was only shaken.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var mouse_threshold := 3.0
@export_group("Icons")
## Column of the sheet of icons for each key. The other keys show their name.
@export var key_icons: Dictionary[Key, int] = {KEY_UP: 1, KEY_DOWN: 2, KEY_LEFT: 3, KEY_RIGHT: 4}
@export var button_icons: Dictionary[JoyButton, int] = {
	JOY_BUTTON_A: 7, JOY_BUTTON_B: 8, JOY_BUTTON_X: 9, JOY_BUTTON_Y: 10,
	JOY_BUTTON_DPAD_UP: 11, JOY_BUTTON_DPAD_DOWN: 12, JOY_BUTTON_DPAD_LEFT: 13, JOY_BUTTON_DPAD_RIGHT: 14,
}
## For the buttons without an icon. A button that is in neither list cannot be chosen.
@export var button_names: Dictionary[JoyButton, String] = {
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
@export var stick_up_icon := 5
@export var stick_down_icon := 6

## Last device that anybody used.
var device := Device.KEYBOARD:
	get:
		return device if forced_device == Forced.NONE else (forced_device - 1) as Device

var _player_devices: Array[Device] = [Device.KEYBOARD, Device.KEYBOARD]
var _pads: Array[int] = [0, 1]
var _is_alone := false


func _ready() -> void:
	# The pause menu needs it too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.changed.connect(apply)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	apply()


func _input(event: InputEvent) -> void:
	notice(event)


## For who keeps an event to itself, so that the device is known anyway.
func notice(event: InputEvent) -> void:
	var used := _device_of_event(event)
	if used == -1 or forced_device != Forced.NONE:
		return
	var has_changed: bool = used != device
	device = used as Device
	for player in PLAYERS.size():
		if _player_devices[player] != used and _is_of_player(event, player):
			_player_devices[player] = used as Device
			has_changed = true
	if has_changed:
		changed.emit()


## Puts the keys and buttons of the settings in the Input Map.
func apply() -> void:
	var owner_of_one := 0 if _is_alone else Settings.current.gamepad_player
	_pads = pads_for(Input.get_connected_joypads(), owner_of_one)
	InputBindings.apply(Settings.current, _pads)
	changed.emit()


## Nobody has moved a cart yet: who plays alone keeps the device of the menu, and the rest get their gamepad.
func start_match(versus_ai: bool) -> void:
	_is_alone = versus_ai
	apply()
	for player in PLAYERS.size():
		_player_devices[player] = device if versus_ai else (Device.GAMEPAD if has_pad(player) else Device.KEYBOARD)
	changed.emit()


## Player 0 or 1.
func device_of(player: int) -> Device:
	return _player_devices[player] if forced_device == Forced.NONE else device


## Number of the gamepad of a player, connected or not.
func pad_of(player: int) -> int:
	return _pads[player]


func has_pad(player: int) -> bool:
	return _pads[player] in Input.get_connected_joypads()


func has_single_pad() -> bool:
	return Input.get_connected_joypads().size() == 1


## Gamepad of each player. The one of who has none is a number that nobody uses.
static func pads_for(connected: Array[int], owner_of_one: int) -> Array[int]:
	if connected.size() > 1:
		return [connected[0], connected[1]]
	var only: int = connected[0] if connected.size() == 1 else owner_of_one
	var free := 1 if only == 0 else 0
	if owner_of_one == 0:
		return [only, free]
	return [free, only]


## Column of the icon of an action, or -1 if it has to be written.
func icon_of(action: StringName, on: Device) -> int:
	if on == Device.GAMEPAD:
		return button_icons.get(InputBindings.button_of(action), -1)
	return key_icons.get(InputBindings.key_of(action), -1)


## The stick that does the same as an action, or -1.
func stick_icon_of(action: StringName) -> int:
	var way := InputBindings.stick_of(action)
	return -1 if way == 0.0 else (stick_up_icon if way < 0.0 else stick_down_icon)


## The player reads the letter of their own keyboard, whatever its layout is.
func name_of(action: StringName, on: Device) -> String:
	if on == Device.GAMEPAD:
		return button_names.get(InputBindings.button_of(action), "?")
	var physical := InputBindings.key_of(action) as Key
	var keycode := DisplayServer.keyboard_get_keycode_from_physical(physical)
	return OS.get_keycode_string(keycode if keycode != KEY_NONE else physical)


## Whether an event can be the new key or button of an action on this device.
func is_choice(event: InputEvent, on: Device) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	if on == Device.GAMEPAD:
		return event is InputEventJoypadButton and (event.button_index in button_icons or event.button_index in button_names)
	return event is InputEventKey


func rebind(action: StringName, event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		InputBindings.rebind_button(Settings.current, action, event.button_index)
	else:
		InputBindings.rebind(Settings.current, action, (event as InputEventKey).physical_keycode)
	apply()


## -1 when the event does not say which device is in use.
func _device_of_event(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		return Device.GAMEPAD
	if event is InputEventJoypadMotion and absf(event.axis_value) >= stick_threshold:
		return Device.GAMEPAD
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		return Device.KEYBOARD
	if event is InputEventMouseMotion and event.screen_relative.length() >= mouse_threshold:
		return Device.KEYBOARD
	return -1


func _is_of_player(event: InputEvent, player: int) -> bool:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device == _pads[player]
	return InputBindings.ACTIONS.any(func(action: StringName) -> bool:
		return action.begins_with(PLAYERS[player]) and event.is_action(action))


func _on_joy_connection_changed(_pad: int, _is_connected: bool) -> void:
	apply()
	for player in PLAYERS.size():
		if not has_pad(player):
			_player_devices[player] = Device.KEYBOARD
	if Input.get_connected_joypads().is_empty():
		device = Device.KEYBOARD
	changed.emit()

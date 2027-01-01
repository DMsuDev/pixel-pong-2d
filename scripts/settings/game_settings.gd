class_name GameSettings
extends Resource
## The player's settings, with their limits and how they are stored.

enum WindowMode { WINDOWED, BORDERLESS, EXCLUSIVE }
enum Scaling { PIXEL_PERFECT, FILL }

const FILE_VERSION := 1
const FPS_LIMITS: Array[int] = [0, 60, 120, 144, 240]
## Windows of 16:9, like the game.
const WINDOW_HEIGHTS: Array[int] = [540, 720, 900, 1080, 1440, 2160]
const CONTROLS_SECTION := "controls"
const GAMEPAD_SECTION := "gamepad"

## Where each value goes in the file.
const SECTIONS: Dictionary[String, Array] = {
	"display": ["window_mode", "window_height", "scaling", "vsync", "max_fps"],
	"audio": ["master_volume", "music_volume", "sfx_volume", "ui_volume"],
	"game": ["camera_shake", "vibration", "always_show_controls", "p1_knows_controls", "p2_knows_controls", "gamepad_player"],
}

@export_group("Display")
@export var window_mode := WindowMode.WINDOWED
## Height of the window. The largest one that fits is used.
@export_enum("960x540:540", "1280x720:720", "1600x900:900", "1920x1080:1080", "2560x1440:1440", "3840x2160:2160") var window_height: int = 1080
## Only for the whole screen: a window is always filled.
@export var scaling := Scaling.PIXEL_PERFECT
@export var vsync := true
## Frames per second. 0 means no limit.
@export var max_fps: int = 0

@export_group("Audio")
@export_range(0.0, 1.0) var master_volume := 1.0
@export_range(0.0, 1.0) var music_volume := 0.7
@export_range(0.0, 1.0) var sfx_volume := 1.0
@export_range(0.0, 1.0) var ui_volume := 0.8

@export_group("Game")
@export_range(0.0, 1.0) var camera_shake := 1.0
## Of the gamepad.
@export_range(0.0, 1.0) var vibration := 1.0
## Shows the controls before every match, not only the first time.
@export var always_show_controls := false
## Each player sees the controls once.
@export var p1_knows_controls := false
@export var p2_knows_controls := false

@export_group("Controls")
## Player that has the gamepad when there is only one.
@export_enum("Player 1", "Player 2") var gamepad_player: int = 0
## Physical keycode of each action whose key was changed.
@export var key_bindings: Dictionary[StringName, int] = {}
## The same for the buttons of the gamepad.
@export var button_bindings: Dictionary[StringName, int] = {}


func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	file.set_value("meta", "version", FILE_VERSION)
	for section in SECTIONS:
		for property: String in SECTIONS[section]:
			file.set_value(section, property, get(property))
	for action in key_bindings:
		file.set_value(CONTROLS_SECTION, action, key_bindings[action])
	for action in button_bindings:
		file.set_value(GAMEPAD_SECTION, action, button_bindings[action])
	return file.save(path)


## Values that are missing or not valid keep what they had.
func load_from(path: String) -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for section in SECTIONS:
		for property: String in SECTIONS[section]:
			var value: Variant = file.get_value(section, property, get(property))
			if _is_valid(property, value):
				set(property, value)
	if file.has_section(CONTROLS_SECTION):
		for action in file.get_section_keys(CONTROLS_SECTION):
			var keycode: Variant = file.get_value(CONTROLS_SECTION, action)
			if keycode is int and keycode > 0:
				key_bindings[StringName(action)] = keycode
	if file.has_section(GAMEPAD_SECTION):
		for action in file.get_section_keys(GAMEPAD_SECTION):
			var button: Variant = file.get_value(GAMEPAD_SECTION, action)
			if button is int and button >= 0 and button < JOY_BUTTON_SDL_MAX:
				button_bindings[StringName(action)] = button


func _is_valid(property: String, value: Variant) -> bool:
	match property:
		"window_mode":
			return value is int and value in WindowMode.values()
		"scaling":
			return value is int and value in Scaling.values()
		"window_height":
			return value is int and value in WINDOW_HEIGHTS
		"max_fps":
			return value is int and value in FPS_LIMITS
		"gamepad_player":
			return value is int and value in [0, 1]
		"vsync", "always_show_controls", "p1_knows_controls", "p2_knows_controls":
			return value is bool
	# Only volumes, camera shake and vibration are left. A comparison with NaN is always false.
	return (value is float or value is int) and value >= 0.0 and value <= 1.0

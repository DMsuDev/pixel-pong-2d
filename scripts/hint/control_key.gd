class_name ControlKey
extends Node2D
## One control of a player, drawn as its key or as its place on a gamepad. It lights up when the player tries it.

## Columns of the sheet of icons. The first five are keys: an empty one and the four arrows.
enum PadIcon { STICK_UP = 5, STICK_DOWN = 6, BUTTON = 7 }

const ARROWS: Dictionary[int, int] = {KEY_UP: 1, KEY_DOWN: 2, KEY_LEFT: 3, KEY_RIGHT: 4}

## End of the name of the action, after p1_ or p2_.
@export var control := &"up"
@export var pad_icon := PadIcon.STICK_UP
## Space for the letters at both sides together. A long name makes the key wider.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var letter_margin := 16.0

var action: StringName
var is_tried := false:
	set(value):
		is_tried = value
		%Icon.frame_coords.y = int(value)
		%Cap.region_rect.position.y = %Cap.region_rect.size.y * int(value)


## Reads the key again, because the player can change it in the settings.
func refresh(on_gamepad: bool) -> void:
	var key := InputBindings.key_of(action)
	var has_letter := not on_gamepad and key not in ARROWS
	%Cap.visible = has_letter
	%Icon.visible = not has_letter
	if has_letter:
		%Letter.text = KeyButton.key_name(key)
		%Cap.size.x = maxf(%Cap.region_rect.size.x, 2.0 * ceilf((%Letter.get_minimum_size().x + letter_margin) / 2.0))
		%Cap.position.x = -%Cap.size.x / 2.0
	else:
		%Icon.frame_coords.x = pad_icon if on_gamepad else ARROWS[key]


## How much wider than an empty key it is, at each side.
func extra_width() -> float:
	return (%Cap.size.x - %Cap.region_rect.size.x) / 2.0 if %Cap.visible else 0.0

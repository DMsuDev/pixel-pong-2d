class_name KeyButton
extends Button
## Shows the key of an action and waits for a new one.

@export var action: StringName


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative and not has_focus():
		grab_focus()


func show_key() -> void:
	text = key_name(InputBindings.key_of(action))


func show_waiting() -> void:
	text = "..."


## The player reads the letter of their own keyboard, whatever its layout is.
static func key_name(physical: int) -> String:
	var keycode := DisplayServer.keyboard_get_keycode_from_physical(physical as Key)
	return OS.get_keycode_string(keycode if keycode != KEY_NONE else physical as Key)

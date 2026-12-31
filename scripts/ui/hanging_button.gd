@tool
class_name HangingButton
extends HangingSign
## A sign that the player can choose.

signal pressed

@export var text := "":
	set(value):
		text = value
		if is_node_ready():
			%Button.text = text


func _ready() -> void:
	%Button.text = text
	if not Engine.is_editor_hint():
		%Button.pressed.connect(pressed.emit)
		%Button.gui_input.connect(_on_button_input)


## Only a mouse that moves chooses. A sign may also fall or sway under a mouse at rest.
func _on_button_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative and not %Button.has_focus():
		%Button.grab_focus()


## A sign that is leaving no longer answers.
func set_active(active: bool) -> void:
	%Button.focus_mode = Control.FOCUS_ALL if active else Control.FOCUS_NONE
	%Button.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE

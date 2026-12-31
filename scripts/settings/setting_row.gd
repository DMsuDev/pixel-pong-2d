@tool
class_name SettingRow
extends PanelContainer
## One line of the settings screen. Left and right change its value.

signal changed(value: Variant)

## Name of the value in GameSettings.
@export var property: StringName
@export var title := "":
	set(value):
		title = value
		if is_node_ready():
			%Title.text = title


func _ready() -> void:
	%Title.text = title
	if Engine.is_editor_hint():
		return
	focus_entered.connect(set.bind(&"theme_type_variation", &"SettingRowFocus"))
	focus_exited.connect(set.bind(&"theme_type_variation", &""))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative and focus_mode == Control.FOCUS_ALL and not has_focus():
		grab_focus()
	for direction: int in [-1, 1]:
		if event.is_action_pressed(&"ui_left" if direction < 0 else &"ui_right", true):
			accept_event()
			adjust(direction)


## Shows a value without announcing it as a change.
func show_value(_value: Variant) -> void:
	pass


func adjust(_direction: int) -> void:
	pass


func set_available(available: bool) -> void:
	focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE
	modulate.a = 1.0 if available else 0.4

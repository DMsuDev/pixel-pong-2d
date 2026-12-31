class_name KeyButton
extends Button
## Shows the key or the gamepad button of an action and waits for a new one.

@export var action: StringName


func _ready() -> void:
	focus_entered.connect(_light)
	focus_exited.connect(_light)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative and not has_focus():
		grab_focus()


## An icon brings its own key, so it takes the place of the button.
func show_face(device: Controls.Device) -> void:
	var icon_column: int = Controls.icon_of(action, device)
	var stick_column: int = Controls.stick_icon_of(action)
	text = Controls.name_of(action, device) if icon_column == -1 else ""
	self_modulate.a = 1.0 if icon_column == -1 else 0.0
	$Icon.visible = icon_column != -1
	$Icon.frame_coords.x = maxi(icon_column, 0)
	$Stick.visible = device == Controls.Device.GAMEPAD and stick_column != -1
	$Stick.frame_coords.x = maxi(stick_column, 0)


func show_waiting() -> void:
	text = "..."
	self_modulate.a = 1.0
	$Icon.hide()


func _light() -> void:
	$Icon.frame_coords.y = int(has_focus())

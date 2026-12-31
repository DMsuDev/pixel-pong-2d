class_name ControlKey
extends Node2D
## One control of a player, drawn as its key or as its place on a gamepad. It lights up when the player tries it.

## End of the name of the action, after p1_ or p2_.
@export var control := &"up"
## Space for the letters at both sides together. A long name makes the key wider.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var letter_margin := 16.0

var action: StringName
var is_tried := false:
	set(value):
		is_tried = value
		%Icon.frame_coords.y = int(value)
		%Cap.region_rect.position.y = %Cap.region_rect.size.y * int(value)


## Reads the key or button again, because the player can change it in the settings.
func refresh(device: Controls.Device) -> void:
	var icon: int = Controls.stick_icon_of(action) if device == Controls.Device.GAMEPAD else -1
	if icon == -1:
		icon = Controls.icon_of(action, device)
	%Cap.visible = icon == -1
	%Icon.visible = icon != -1
	if icon == -1:
		%Letter.text = Controls.name_of(action, device)
		%Cap.size.x = maxf(%Cap.region_rect.size.x, 2.0 * ceilf((%Letter.get_minimum_size().x + letter_margin) / 2.0))
		%Cap.position.x = -%Cap.size.x / 2.0
	else:
		%Icon.frame_coords.x = icon


## How much wider than an empty key it is, at each side.
func extra_width() -> float:
	return (%Cap.size.x - %Cap.region_rect.size.x) / 2.0 if %Cap.visible else 0.0

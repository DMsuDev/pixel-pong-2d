@tool
class_name OptionRow
extends SettingRow
## Chooses one of several values.

@export var names: PackedStringArray
@export var values: Array = []

var _index := 0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	%Previous.pressed.connect(adjust.bind(-1))
	%Next.pressed.connect(adjust.bind(1))


func set_options(new_names: PackedStringArray, new_values: Array) -> void:
	names = new_names
	values = new_values


func show_value(value: Variant) -> void:
	_index = maxi(values.find(value), 0)
	%Value.text = names[_index]


func adjust(direction: int) -> void:
	if focus_mode == Control.FOCUS_NONE or values.size() < 2:
		return
	show_value(values[posmod(_index + direction, values.size())])
	changed.emit(values[_index])

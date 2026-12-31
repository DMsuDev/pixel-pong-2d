@tool
class_name SliderRow
extends SettingRow
## A value from 0 to 100 %.

@export_range(0.01, 0.25, 0.01) var step := 0.05


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	%Slider.step = step
	%Slider.value_changed.connect(_on_slider_moved)


func show_value(value: Variant) -> void:
	%Slider.set_value_no_signal(value)
	_show_percent()


func adjust(direction: int) -> void:
	%Slider.value += direction * step


func _on_slider_moved(value: float) -> void:
	_show_percent()
	changed.emit(value)


func _show_percent() -> void:
	%Percent.text = "%d%%" % roundi(%Slider.value * 100.0)

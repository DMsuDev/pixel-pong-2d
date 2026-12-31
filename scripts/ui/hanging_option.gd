@tool
class_name HangingOption
extends HangingButton
## A sign with a value that changes with left and right, or with a click on either half.

signal changed

@export var label := "":
	set(value):
		label = value
		_show_value()
@export var options: PackedStringArray = []:
	set(value):
		options = value
		_show_value()
## Place of the chosen value in the list.
@export var index := 0:
	set(value):
		index = value
		_show_value()

var _click_step := 1


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		pressed.connect(func() -> void: _change(_click_step))


func value() -> String:
	return options[index]


func _on_button_input(event: InputEvent) -> void:
	super(event)
	_click_step = 1
	if event is InputEventMouseButton and event.position.x < %Button.size.x / 2.0:
		_click_step = -1
	for step: int in [-1, 1]:
		if event.is_action_pressed(&"ui_left" if step < 0 else &"ui_right", true):
			%Button.accept_event()
			_change(step)


func _change(step: int) -> void:
	index = wrapi(index + step, 0, options.size())
	changed.emit()


func _show_value() -> void:
	if index < options.size():
		text = "<  %s %s  >" % [label, options[index]]

extends CanvasLayer
## Stops the match. Works in any scene that contains it.

@export_file("*.tscn") var menu_scene: String
## Below 1, the gate closes slower than for a match.
@export_range(0.5, 2.0, 0.05) var leave_haste := 0.8


func _ready() -> void:
	%Shade.hide()
	%Resume.pressed.connect(_resume)
	%Settings.pressed.connect(_open_settings)
	%MainMenu.pressed.connect(_leave)


func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_pause()
	elif %Menu.state == HangingRig.State.HANGING and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_resume()


func _pause() -> void:
	# The signs of the last pause may still be going up.
	get_tree().paused = true
	%Shade.show()
	%Menu.open(true)


func _resume() -> void:
	%Menu.close()
	await %Menu.hoisted
	%Shade.hide()
	get_tree().paused = false


func _open_settings() -> void:
	%Menu.close()
	await %Menu.hoisted
	%SettingsScreen.open()
	await %SettingsScreen.closed
	%Menu.open(false)


func _leave() -> void:
	%Menu.close()
	Gate.go_to(menu_scene, "", "", leave_haste)

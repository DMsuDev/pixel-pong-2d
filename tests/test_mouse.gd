extends RefCounted
## What the mouse can press has to be what the player sees, no more and no less.

const GRID := 6

var _errors: Array[String] = []
var _root: Window


func run(root: Node) -> Array[String]:
	_root = root as Window
	await _test_main_menu()
	await _test_setup()
	await _test_settings()
	await _test_confirm()
	_test_small_window()
	return _errors


func _test_main_menu() -> void:
	var scene: Node = await _add("res://scenes/menu/main_menu.tscn")
	var menu: HangingMenu = scene.get_node("%Menu")
	menu.set_process(false)
	menu.open(true)
	for i in 20:
		menu.step(1.0 / 60.0)
	_expect(menu.signs[4].folded, true, "menu: the last sign is still behind the title")
	_move(menu.signs[0].at + Vector2(0, 100))
	_expect(_hovered() is Button, false, "menu: a hidden sign does not take the mouse")
	var pressed: Array[String] = []
	for button in menu.buttons:
		button.pressed.connect(func() -> void: pressed.append(button.name))
	_click(menu.signs[0].at + Vector2(0, 100))
	_expect(pressed, [] as Array[String], "menu: a click on the title presses nothing")
	_expect(menu.is_unfolded(), true, "menu: a click skips the fall")
	for tilt: float in [0.0, menu.motion.max_tilt, -menu.motion.max_tilt]:
		for hanging in menu.signs:
			hanging.tilt = tilt
			hanging.show_motion()
		_compare_areas(menu.buttons.map(func(sign: HangingButton) -> Control: return sign.get_node("%Button")), "menu, tilt %s" % tilt)
	menu.settle()
	_move(menu.signs[3].at + Vector2(100, 20))
	_expect(_root.gui_get_focus_owner().owner.name, "Settings", "menu: the mouse chooses the sign below it")
	_click(menu.signs[3].at + Vector2(100, 20))
	_expect(pressed, ["Settings"] as Array[String], "menu: a click presses the sign below it")
	await _remove(scene)


func _test_setup() -> void:
	var menu: SetupMenu = await _add("res://scenes/menu/setup_vs_ai.tscn")
	menu.set_process(false)
	menu.open(true)
	menu.settle()
	_compare_areas(menu.buttons.map(func(sign: HangingButton) -> Control: return sign.get_node("%Button")), "setup")
	var goals: HangingOption = menu.get_node("%Goals")
	_click(goals.at + Vector2(100, 20))
	_expect(goals.value(), "9", "setup: a click on the right half goes on")
	_click(goals.at + Vector2(-100, 20))
	_click(goals.at + Vector2(-100, 20))
	_expect(goals.value(), "5", "setup: a click on the left half goes back")
	await _remove(menu)


func _test_settings() -> void:
	var screen: SettingsScreen = await _add("res://scenes/settings/settings_screen.tscn")
	screen.open()
	screen.settle()
	screen.set_process(false)
	for i in 3:
		screen.show_page(i)
		await _wait(0.05)
		var buttons: Array = screen.get_node("%Content").find_children("*", "Button", true, false).filter(
			func(button: Button) -> bool: return button.is_visible_in_tree())
		_compare_areas(buttons, "settings, page %d" % i)
	for button: Button in [screen.get_node("%Reset"), screen.get_node("%Back"), screen.get_node("%Tabs").get_child(1)]:
		_move(_middle(button))
		_expect(_root.gui_get_focus_owner(), button, "settings: %s answers to the mouse" % button.name)
	_click(_middle(screen.get_node("%Tabs").get_child(1)))
	await _wait(0.05)
	var music: SliderRow = screen.get_node("%Pages").find_child("Music", true, false)
	var slider: HSlider = music.get_node("%Slider")
	for ratio: float in [0.0, 0.25, 0.5, 1.0]:
		var grabber := float(slider.get_theme_icon(&"grabber").get_width())
		_click(slider.get_global_transform() * Vector2(grabber / 2 + (slider.size.x - grabber) * ratio, slider.size.y / 2))
		_expect(is_equal_approx(slider.value, ratio), true, "settings: a click on %s of the bar gives %s" % [ratio, slider.value])
	_expect(is_equal_approx(Settings.current.music_volume, 1.0), true, "settings: the bar changes the volume")
	screen.show_page(0)
	await _wait(0.05)
	var vsync: OptionRow = screen.get_node("%Pages").find_child("Vsync", true, false)
	var before: bool = Settings.current.vsync
	_click(_middle(vsync.get_node("%Next")))
	_expect(Settings.current.vsync, not before, "settings: the arrow changes the value")
	Settings.current = Settings.defaults.duplicate(true)
	Settings.apply()
	await _remove(screen)


func _test_confirm() -> void:
	var screen: SettingsScreen = await _add("res://scenes/settings/settings_screen.tscn")
	screen.open()
	screen.settle()
	screen.set_process(false)
	screen.get_node("%Reset").pressed.emit()
	var confirm: HangingMenu = screen.get_node("%Confirm")
	confirm.set_process(false)
	confirm.settle()
	_compare_areas(confirm.buttons.map(func(sign: HangingButton) -> Control: return sign.get_node("%Button")), "confirm")
	await _remove(screen)


## The editor and the player can make the window smaller than the game.
func _test_small_window() -> void:
	_expect(Settings.stretch_for(GameSettings.Scaling.PIXEL_PERFECT, Vector2i(881, 496)), Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "a small window shrinks the game")
	_expect(Settings.stretch_for(GameSettings.Scaling.PIXEL_PERFECT, Vector2i(960, 540)), Window.CONTENT_SCALE_STRETCH_INTEGER, "pixel perfect from 960x540 up")
	_expect(Settings.stretch_for(GameSettings.Scaling.FILL, Vector2i(1920, 1080)), Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "fill")


## Goes over the whole screen. Each point has to give the button that is drawn there, or none.
func _compare_areas(buttons: Array, where: String) -> void:
	var wrong := 0
	var first := ""
	for y in range(1, 540, GRID):
		for x in range(1, 960, GRID):
			var point := Vector2(x, y)
			var drawn: Control = null
			for button: Control in buttons:
				if _is_drawn_at(button, point):
					drawn = button
			_move(point)
			var hovered := _hovered() as Button
			# The art has a transparent edge of a pixel or two, which may answer too.
			if hovered != drawn and not (drawn == null and _is_drawn_at(hovered, point, 2.0)):
				wrong += 1
				if first.is_empty():
					first = "%s sees %s, not %s" % [point, hovered, drawn]
	_expect(wrong, 0, "%s: %s" % [where, first])


## Uses the opaque pixels of the art, not the size of the control.
func _is_drawn_at(button: Control, point: Vector2, margin: float = 0.0) -> bool:
	var local := button.get_global_transform().affine_inverse() * point
	var style := button.get_theme_stylebox(&"normal") as StyleBoxTexture
	if style == null:
		return Rect2(Vector2.ZERO, button.size).grow(margin).has_point(local)
	var used := style.texture.get_image().get_used_rect()
	var end := button.size - Vector2(style.texture.get_size()) + Vector2(used.end)
	return Rect2(used.position, end - Vector2(used.position)).grow(margin).has_point(local)


func _middle(control: Control) -> Vector2:
	return control.get_global_transform() * (control.size / 2)


func _hovered() -> Control:
	return _root.gui_get_hovered_control()


func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _root.get_final_transform() * point
	event.global_position = event.position
	event.relative = Vector2(2, 0)
	_root.push_input(event)


func _click(point: Vector2) -> void:
	_move(point)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = _root.get_final_transform() * point
		event.global_position = event.position
		_root.push_input(event)


func _add(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	_root.add_child(scene)
	await _wait(0.05)
	return scene


func _remove(scene: Node) -> void:
	scene.queue_free()
	Audio.stop_music(0.0)
	await _wait(0.05)


func _wait(seconds: float) -> void:
	await _root.get_tree().create_timer(seconds).timeout


func _expect(actual: Variant, expected: Variant, what: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [what, expected, actual])

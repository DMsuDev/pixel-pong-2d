extends RefCounted
## Settings must survive a restart, and a damaged file must never stop the game.

const PATH := "user://test_settings.cfg"
const MANAGER := "res://scenes/settings/settings_manager.tscn"

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	_test_round_trip()
	_test_missing_file()
	_test_damaged_file()
	_test_bad_values()
	_test_old_file()
	_delete_file()
	_test_fitting_size()
	_test_remember()
	_test_choice_of_fit()
	_test_quality(root)
	_test_apply(root)
	_delete_file()
	return _errors


func _test_round_trip() -> void:
	var saved := GameSettings.new()
	saved.window_size = Vector2i(1300, 800)
	saved.window_maximized = true
	saved.fullscreen = true
	saved.quality = GameSettings.Quality.LOW
	saved.music_volume = 0.25
	saved.vibration = 0.4
	saved.key_bindings = {&"p1_up": KEY_I}
	_expect(saved.save_to(PATH), OK, "save result")
	var loaded := _load()
	_expect(loaded.window_size, Vector2i(1300, 800), "saved window size")
	_expect(loaded.window_maximized, true, "saved maximized window")
	_expect(loaded.fullscreen, true, "saved whole screen")
	_expect(loaded.quality, GameSettings.Quality.LOW, "saved quality")
	_expect(loaded.music_volume, 0.25, "saved music volume")
	_expect(loaded.vibration, 0.4, "saved vibration")
	_expect(loaded.key_bindings, saved.key_bindings, "saved keys")


func _test_missing_file() -> void:
	_delete_file()
	_expect_defaults(_load(), "missing file")


func _test_damaged_file() -> void:
	_write("[display\nwindow_size=")
	_expect_defaults(_load(), "damaged file")


func _test_bad_values() -> void:
	_write('[display]\nwindow_size=Vector2i(-5, 700)\nfullscreen=1\nquality=7\nmax_fps=7\nvsync=false\n[audio]\nmusic_volume="loud"\nsfx_volume=nan\n'
		+ '[controls]\np1_up="W"\np1_down=73\n')
	var loaded := _load()
	_expect(loaded.window_size, Vector2i.ZERO, "window size that is not valid")
	_expect(loaded.fullscreen, false, "whole screen of the wrong type")
	_expect(loaded.quality, GameSettings.Quality.HIGH, "unknown quality")
	_expect(loaded.max_fps, 0, "unknown frame limit")
	_expect(loaded.music_volume, 0.7, "volume of the wrong type")
	_expect(loaded.sfx_volume, 1.0, "volume that is not a number")
	_expect(loaded.vsync, false, "good value next to bad ones")
	_expect(loaded.key_bindings, {&"p1_down": KEY_I} as Dictionary[StringName, int], "good key next to a bad one")


## Before the version 2 there were three window modes.
func _test_old_file() -> void:
	for mode: int in [0, 1, 2]:
		_write("[meta]\nversion=1\n[display]\nwindow_mode=%d\nwindow_height=720\n" % mode)
		_expect([_load().fullscreen, _load().window_size], [mode > 0, Vector2i.ZERO], "old window mode %d" % mode)
	_write('[meta]\nversion=1\n[display]\nwindow_mode="big"\n')
	_expect(_load().fullscreen, false, "old window mode that is not valid")


func _test_fitting_size() -> void:
	var manager: GDScript = load("res://scripts/settings/settings_manager.gd")
	_expect(manager.fitting_size(Vector2i.ZERO, Vector2i(1920, 973)), Vector2i(960, 540), "first window on a 1080p screen")
	_expect(manager.fitting_size(Vector2i.ZERO, Vector2i(2560, 1333)), Vector2i(1920, 1080), "first window on a 1440p screen")
	_expect(manager.fitting_size(Vector2i.ZERO, Vector2i(800, 553)), Vector2i(800, 540), "first window on a tiny screen")
	_expect(manager.fitting_size(Vector2i(1300, 800), Vector2i(1920, 973)), Vector2i(1300, 800), "remembered window")
	_expect(manager.fitting_size(Vector2i(2500, 1300), Vector2i(1280, 613)), Vector2i(1280, 613), "remembered window after lowering the resolution")


## The choice only means something on a screen where the two pictures are different.
func _test_choice_of_fit() -> void:
	var manager: GDScript = load("res://scripts/settings/settings_manager.gd")
	var screens: Dictionary[Vector2i, bool] = {
		Vector2i(1920, 1080): false, Vector2i(3840, 2160): false, Vector2i(1920, 1200): false, Vector2i(800, 600): false,
		Vector2i(2560, 1440): true, Vector2i(1366, 768): true}
	for size in screens:
		_expect(manager.has_choice_of_fit(size), screens[size], "screen fit on a screen of %s" % size)


func _test_remember() -> void:
	var manager: Node = (load(MANAGER) as PackedScene).instantiate()
	manager.current = GameSettings.new()
	manager.current.window_size = Vector2i(2500, 1300)
	manager._given_size = Vector2i(1280, 613)
	manager.remember_window(Window.MODE_WINDOWED, Vector2i(1280, 613))
	_expect(manager.current.window_size, Vector2i(2500, 1300), "a size from the game is not remembered")
	manager.remember_window(Window.MODE_WINDOWED, Vector2i(1100, 600))
	_expect(manager.current.window_size, Vector2i(1100, 600), "a size from the player is remembered")
	manager.remember_window(Window.MODE_WINDOWED, Vector2i(1280, 613))
	_expect(manager.current.window_size, Vector2i(1280, 613), "the player can go back to the first size")
	manager.remember_window(Window.MODE_MAXIMIZED, Vector2i(1920, 1020))
	manager.remember_window(Window.MODE_FULLSCREEN, Vector2i(1920, 1080))
	_expect([manager.current.window_maximized, manager.current.window_size], [true, Vector2i(1280, 613)], "maximized, it keeps the size for later")
	_expect(manager.current.fullscreen, true, "Alt+Enter turns the setting on")
	manager.remember_window(Window.MODE_WINDOWED, Vector2i(1280, 613))
	_expect(manager.current.fullscreen, false, "Alt+Enter turns the setting off")
	manager.free()


## A light that the quality leaves out goes off at once, also if it appears later.
func _test_quality(root: Node) -> void:
	var old: GameSettings.Quality = Settings.current.quality
	var lights: Dictionary[StringName, PointLight2D] = {&"": null, &"high_lights": null}
	for group in lights:
		lights[group] = PointLight2D.new()
		if group:
			lights[group].add_to_group(group)
		root.add_child(lights[group])
	var expected: Array[Array] = [[true, false], [true, true]]
	for quality: int in GameSettings.Quality.values():
		Settings.current.quality = quality
		Settings.apply()
		_expect(lights.values().map(func(light: PointLight2D) -> bool: return light.enabled), expected[quality], "lights of quality %d" % quality)
	Settings.current.quality = GameSettings.Quality.LOW
	Settings.apply()
	var late := PointLight2D.new()
	late.add_to_group(&"high_lights")
	root.add_child(late)
	_expect(late.enabled, false, "a light that appears later")
	late.free()
	for light: PointLight2D in lights.values():
		light.free()
	Settings.current.quality = old
	Settings.apply()


func _test_apply(root: Node) -> void:
	var window := root.get_window()
	var old_fps := Engine.max_fps
	var old_stretch := window.content_scale_stretch
	var old_size := window.size
	var old_volumes: Array[float] = []
	for bus in AudioServer.bus_count:
		old_volumes.append(AudioServer.get_bus_volume_linear(bus))
	for bus_name: StringName in [&"Music", &"SFX", &"UI"]:
		var bus := AudioServer.get_bus_index(bus_name)
		_expect(bus > 0, true, "bus %s exists" % bus_name)
		if bus > 0:
			_expect(AudioServer.get_bus_send(bus), &"Master", "bus %s output" % bus_name)

	var manager: Node = (load(MANAGER) as PackedScene).instantiate()
	manager.save_path = PATH
	root.add_child(manager)
	var changes := [0]
	manager.changed.connect(func() -> void: changes[0] += 1)
	var settings: GameSettings = manager.current
	settings.master_volume = 0.0
	settings.max_fps = 120
	window.size = Vector2i(1500, 900)
	settings.scaling = GameSettings.Scaling.PIXEL_PERFECT
	manager.apply()
	_expect(window.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "a window is always filled")
	settings.fullscreen = true
	manager.apply()
	for size: Vector2i in [Vector2i(700, 500), Vector2i(1500, 900)]:
		window.size = size
		manager.propagate_notification(Node.NOTIFICATION_PROCESS)
		var stretch := Window.CONTENT_SCALE_STRETCH_FRACTIONAL if size.x < 960 else Window.CONTENT_SCALE_STRETCH_INTEGER
		_expect(window.content_scale_stretch, stretch, "the player drags the window to %s" % size)
	settings.scaling = GameSettings.Scaling.FILL
	manager.apply()
	_expect(AudioServer.is_bus_mute(0), true, "volume 0 mutes the bus")
	_expect(Engine.max_fps, 120, "frame limit")
	_expect(window.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "fill the screen")
	_expect(changes[0], 3, "changed signal")
	settings.master_volume = 0.5
	settings.scaling = GameSettings.Scaling.PIXEL_PERFECT
	manager.apply()
	_expect(AudioServer.is_bus_mute(0), false, "raising the volume unmutes the bus")
	_expect(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), true, "half volume")
	_expect(window.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_INTEGER, "pixel perfect")
	settings.music_volume = 0.1
	manager.reset()
	_expect(manager.current.music_volume, 0.7, "reset music volume")
	_expect(_load().music_volume, 0.7, "reset is saved")
	_expect(manager.defaults.master_volume, 1.0, "defaults are not changed")
	manager.free()

	Engine.max_fps = old_fps
	window.size = old_size
	window.content_scale_stretch = old_stretch
	for bus in old_volumes.size():
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_linear(bus, old_volumes[bus])


func _load() -> GameSettings:
	var settings := GameSettings.new()
	settings.load_from(PATH)
	return settings


func _expect_defaults(settings: GameSettings, label: String) -> void:
	var defaults := GameSettings.new()
	for property in GameSettings.new().get_script().get_script_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE:
			_expect(settings.get(property.name), defaults.get(property.name), "%s: %s" % [label, property.name])


func _write(text: String) -> void:
	FileAccess.open(PATH, FileAccess.WRITE).store_string(text)


func _delete_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _expect(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [label, expected, actual])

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
	_delete_file()
	_test_fitting_height()
	_test_apply(root)
	_delete_file()
	return _errors


func _test_round_trip() -> void:
	var saved := GameSettings.new()
	saved.window_height = 720
	saved.music_volume = 0.25
	saved.vibration = 0.4
	saved.key_bindings = {&"p1_up": KEY_I}
	_expect(saved.save_to(PATH), OK, "save result")
	var loaded := _load()
	_expect(loaded.window_height, 720, "saved window size")
	_expect(loaded.music_volume, 0.25, "saved music volume")
	_expect(loaded.vibration, 0.4, "saved vibration")
	_expect(loaded.key_bindings, saved.key_bindings, "saved keys")


func _test_missing_file() -> void:
	_delete_file()
	_expect_defaults(_load(), "missing file")


func _test_damaged_file() -> void:
	_write("[display\nwindow_height=")
	_expect_defaults(_load(), "damaged file")


func _test_bad_values() -> void:
	_write('[display]\nwindow_height=99\nmax_fps=7\nvsync=false\n[audio]\nmusic_volume="loud"\nsfx_volume=nan\n'
		+ '[controls]\np1_up="W"\np1_down=73\n')
	var loaded := _load()
	_expect(loaded.window_height, 1080, "unknown window size")
	_expect(loaded.max_fps, 0, "unknown frame limit")
	_expect(loaded.music_volume, 0.7, "volume of the wrong type")
	_expect(loaded.sfx_volume, 1.0, "volume that is not a number")
	_expect(loaded.vsync, false, "good value next to bad ones")
	_expect(loaded.key_bindings, {&"p1_down": KEY_I} as Dictionary[StringName, int], "good key next to a bad one")


func _test_fitting_height() -> void:
	var manager: GDScript = load("res://scripts/settings/settings_manager.gd")
	_expect(manager.fitting_height(2160, Vector2i(1920, 1000)), 900, "window on a 1080p screen")
	_expect(manager.fitting_height(1080, Vector2i(2560, 1400)), 1080, "window on a 1440p screen")
	_expect(manager.fitting_height(1080, Vector2i(1366, 690)), 540, "the title bar has to fit too")
	_expect(manager.fitting_height(720, Vector2i(800, 600)), 540, "window on a tiny screen")


func _test_apply(root: Node) -> void:
	var window := root.get_window()
	var old_fps := Engine.max_fps
	var old_stretch := window.content_scale_stretch
	var old_size := window.size
	# A window smaller than the game is never pixel perfect.
	window.size = Vector2i(960, 540)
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
	settings.scaling = GameSettings.Scaling.FILL
	manager.apply()
	_expect(AudioServer.is_bus_mute(0), true, "volume 0 mutes the bus")
	_expect(Engine.max_fps, 120, "frame limit")
	_expect(window.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "fill the screen")
	_expect(changes[0], 1, "changed signal")
	settings.master_volume = 0.5
	settings.scaling = GameSettings.Scaling.PIXEL_PERFECT
	manager.apply()
	_expect(window.content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "a window is always filled")
	settings.window_mode = GameSettings.WindowMode.BORDERLESS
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

extends RefCounted
## Settings must survive a restart, and a damaged file must never stop the game.

const PATH := "user://test_settings.cfg"

var _errors: Array[String] = []


func run(_root: Node) -> Array[String]:
	_test_round_trip()
	_test_missing_file()
	_test_damaged_file()
	_test_bad_values()
	_delete_file()
	return _errors


func _test_round_trip() -> void:
	var saved := GameSettings.new()
	saved.window_scale = 3
	saved.music_volume = 0.25
	saved.key_bindings = {&"p1_up": KEY_I}
	_expect(saved.save_to(PATH), OK, "save result")
	var loaded := _load()
	_expect(loaded.window_scale, 3, "saved window scale")
	_expect(loaded.music_volume, 0.25, "saved music volume")
	_expect(loaded.key_bindings, saved.key_bindings, "saved keys")


func _test_missing_file() -> void:
	_delete_file()
	_expect_defaults(_load(), "missing file")


func _test_damaged_file() -> void:
	_write("[display\nwindow_scale=")
	_expect_defaults(_load(), "damaged file")


func _test_bad_values() -> void:
	_write('[display]\nwindow_scale=99\nmax_fps=7\nvsync=false\n[audio]\nmusic_volume="loud"\nsfx_volume=nan\n'
		+ '[controls]\np1_up="W"\np1_down=73\n')
	var loaded := _load()
	_expect(loaded.window_scale, 2, "window scale out of range")
	_expect(loaded.max_fps, 0, "unknown frame limit")
	_expect(loaded.music_volume, 0.7, "volume of the wrong type")
	_expect(loaded.sfx_volume, 1.0, "volume that is not a number")
	_expect(loaded.vsync, false, "good value next to bad ones")
	_expect(loaded.key_bindings, {&"p1_down": KEY_I} as Dictionary[StringName, int], "good key next to a bad one")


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

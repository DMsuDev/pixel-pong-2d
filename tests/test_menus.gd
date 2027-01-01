extends RefCounted
## Every screen has to answer to a keyboard or a gamepad alone, at once and also while its signs fall.

const SAVE_PATH := "user://settings.cfg"

var _errors: Array[String] = []
var _root: Window
var _saved := PackedByteArray()


func run(root: Node) -> Array[String]:
	_root = root as Window
	# Closing the settings saves them, so the player's own file is put back at the end.
	_saved = FileAccess.get_file_as_bytes(SAVE_PATH)
	Settings.reset()
	await _test_main_menu()
	await _test_setup()
	await _test_map_list()
	await _test_map_preview()
	await _test_settings()
	await _test_keys()
	await _test_confirm()
	await _test_pause()
	await _test_gamepad()
	Settings.reset()
	_restore_file()
	return _errors


func _test_main_menu() -> void:
	var menu: Node = await _add("res://scenes/menu/main_menu.tscn")
	await _wait(0.6)
	_expect(_focus_owner(), "TwoPlayers", "main menu: first sign has the focus")
	# A sign that falls under a mouse that nobody moves.
	menu.get_node("%Quit/Button").mouse_entered.emit()
	_expect(_focus_owner(), "TwoPlayers", "main menu: a still mouse chooses nothing")
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_expect(version, "1.0.0", "version: the one of the project")
	_expect(menu.get_node("%Version").text, "v" + version, "version: shown in the main menu")
	_expect(FileAccess.get_file_as_string("res://README.md").contains("version-%s-" % version), true, "version: the badge of the README")
	_press("ui_down")
	await _wait(0.05)
	_expect(_focus_owner(), "VsAi", "main menu: down goes to the next sign")
	_expect(menu.get_node("%Menu").is_unfolded(), true, "main menu: a key skips the fall")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3, 0)
	motion.position = _root.get_final_transform() * Vector2(480, 395)
	motion.global_position = motion.position
	_root.push_input(motion)
	await _wait(0.05)
	_expect(_focus_owner(), "Quit", "main menu: moving the mouse over a sign chooses it")
	_press("ui_up")
	_press("ui_accept")
	await _wait(1.2)
	_expect(menu.get_node("%SettingsScreen").state, HangingRig.State.HANGING, "main menu: settings open")
	_press("ui_cancel")
	await _wait(1.2)
	_expect(_focus_owner(), "Settings", "main menu: the focus comes back to the settings sign")
	_expect(menu.get_node("%Menu").signs.any(func(sign: HangingSign) -> bool: return sign.is_cut), false,
		"main menu: the signs that fell are back")
	await _remove(menu)


func _test_setup() -> void:
	for path: String in ["two_players", "vs_ai"]:
		var menu: SetupMenu = await _add("res://scenes/menu/setup_%s.tscn" % path)
		menu.open(true)
		menu.settle()
		_expect(_focus_owner(), "Play", "%s: ready to play at once" % path)
		await _press("ui_up")
		_expect(_focus_owner(), "Goals", "%s: goals above" % path)
		_expect(menu.get_node("%Goals").value(), "7", "%s: 7 goals at first" % path)
		await _press("ui_right")
		_expect(menu.get_node("%Goals").value(), "9", "%s: right changes the goals" % path)
		await _press("ui_left")
		await _press("ui_left")
		_expect(menu.get_node("%Goals").value(), "5", "%s: left goes back" % path)
		_expect(_focus_owner(), "Goals", "%s: the focus stays on the sign" % path)
		if menu.versus_ai:
			await _press("ui_up")
			_expect(_focus_owner(), "Difficulty", "difficulty above")
			_expect(menu.get_node("%Difficulty").value(), "Normal", "normal at first")
			await _press("ui_accept")
			_expect(menu.get_node("%Difficulty").value(), "Hard", "accept also changes it")
		await _press("ui_up")
		_expect(_focus_owner(), "Map", "%s: map above" % path)
		_expect(menu.get_node("%Map").value(), "Tavern", "%s: the tavern at first" % path)
		var seen: Array[int] = []
		menu.map_changed.connect(func(map: int) -> void: seen.append(map))
		await _press("ui_left")
		_expect(menu.get_node("%Map").value(), "Random", "%s: random is the last map" % path)
		_expect(seen, [MatchSetup.RANDOM_MAP] as Array[int], "%s: the menu tells which map to show" % path)
		var ends: Array[String] = []
		menu.started.connect(func() -> void: ends.append("started"))
		menu.cancelled.connect(func() -> void: ends.append("cancelled"))
		await _press("ui_cancel")
		await _wait(1.5)
		_expect(ends, ["cancelled"] as Array[String], "%s: cancel goes back" % path)
		menu.open(true)
		menu.settle()
		await _press("ui_accept")
		await _wait(2.0)
		_expect(ends, ["cancelled", "started"] as Array[String], "%s: play starts" % path)
		_expect([MatchSetup.versus_ai, MatchSetup.goals], [menu.versus_ai, 5], "%s: the match knows the choices" % path)
		_expect(MatchSetup.map, MatchSetup.RANDOM_MAP, "%s: the match knows the map" % path)
		await _remove(menu)
		MatchSetup.goals = 7
		MatchSetup.map = 0
	_expect(MatchSetup.difficulty, 2, "the match knows the difficulty")
	MatchSetup.difficulty = 1
	MatchSetup.versus_ai = false


## The menu takes the names from the list of maps, so a new map only needs its place there.
func _test_map_list() -> void:
	var menu: SetupMenu = (load("res://scenes/menu/setup_two_players.tscn") as PackedScene).instantiate()
	var titles := menu.maps.titles()
	_expect(titles, PackedStringArray(["Tavern", "Dungeon", "Castle", "Cavern"]), "list: the maps by name")
	for entry: MapInfo in menu.maps.entries:
		_expect(entry.scene != null and entry.music != null, true, "list: %s is complete" % entry.title)
	var extra := MapInfo.new()
	extra.title = "Forge"
	var longer := MapList.new()
	longer.entries = menu.maps.entries.duplicate()
	longer.entries.append(extra)
	menu.maps = longer
	_root.add_child(menu)
	_expect(menu.get_node("%Map").options, titles + PackedStringArray(["Forge", "Random"]), "list: the menu shows a new map")
	await _remove(menu)


func _test_map_preview() -> void:
	var backdrop: Node2D = await _add("res://scenes/menu/backdrop.tscn")
	var game: Match = (load("res://scenes/match/match.tscn") as PackedScene).instantiate()
	_expect(backdrop.maps, game.maps, "preview: the same maps as in the match")
	game.free()
	var holder: Node2D = backdrop.get_node("%Map")
	# Faster than the change of light: only the last one counts.
	for map: int in [1, 3, 2]:
		backdrop.show_map(map)
		await _wait(0.05)
	await _wait(0.6)
	_expect(holder.get_child_count(), 1, "preview: one map at a time")
	_expect(holder.get_child(0).name, &"Castle", "preview: the last chosen map")
	_expect(holder.modulate, Color.WHITE, "preview: the light comes back")
	backdrop.show_map(MatchSetup.RANDOM_MAP)
	await _wait(0.6)
	_expect(holder.get_child(0).name, &"Cavern", "preview: random goes to the next map")
	await _wait(2.0)
	_expect(holder.get_child(0).name, &"Tavern", "preview: random keeps changing")
	backdrop.keep_map()
	await _wait(2.6)
	_expect(holder.get_child(0).name, &"Tavern", "preview: it stays when the player goes back")
	await _remove(backdrop)


func _test_settings() -> void:
	var screen: SettingsScreen = await _add("res://scenes/settings/settings_screen.tscn")
	screen.open()
	for i in 3:
		screen.show_page(i)
		await _wait(0.05)
		var page: Control = screen.get_node("%Pages").get_child(i)
		_expect(page.is_ancestor_of(_root.gui_get_focus_owner()), true, "settings: page %d has the focus" % i)
	for row: SettingRow in screen.get_node("%Pages").find_children("*", "SettingRow", true, false):
		_expect(row.property in Settings.current, true, "settings: %s exists" % row.name)
	var vibration: SliderRow = screen.get_node("%Pages").find_child("Vibration", true, false)
	_expect(vibration != null and vibration.property == &"vibration", true, "settings: the vibration can be chosen")
	var size_row: OptionRow = screen.get_node("%WindowSize")
	_expect(size_row.values, GameSettings.WINDOW_HEIGHTS.filter(func(height: int) -> bool: return height <= Settings.largest_height()), "settings: every window size that fits")
	_expect(screen.get_node("%Scaling").focus_mode, Control.FOCUS_NONE, "settings: a window is always filled")
	screen.show_page(1)
	var music: SliderRow = screen.get_node("%Pages").find_child("Music", true, false)
	music.grab_focus()
	var before: float = Settings.current.music_volume
	_press("ui_left")
	await _wait(0.05)
	_expect(is_equal_approx(Settings.current.music_volume, before - 0.05), true, "settings: left lowers the music")
	var bus := AudioServer.get_bus_index(&"Music")
	_expect(is_equal_approx(AudioServer.get_bus_volume_linear(bus), before - 0.05), true, "settings: the bus follows")
	screen.close()
	var stored := GameSettings.new()
	stored.load_from(SAVE_PATH)
	_expect(is_equal_approx(stored.music_volume, before - 0.05), true, "settings: closing saves")
	await _remove(screen)


func _test_keys() -> void:
	var screen: SettingsScreen = await _add("res://scenes/settings/settings_screen.tscn")
	screen.open()
	screen.show_page(2)
	var key: KeyButton = screen.get_node("%Pages").get_child(2).find_child("First", true, false)
	key.pressed.emit()
	_press_key(KEY_ESCAPE)
	await _wait(0.05)
	_expect(InputBindings.key_of(key.action), KEY_ESCAPE, "keys: escape can be chosen")
	_expect(screen.state, HangingRig.State.HANGING, "keys: the chosen key does nothing else")
	key.pressed.emit()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_root.push_input(click)
	await _wait(0.05)
	_press_key(KEY_K)
	_expect(InputBindings.key_of(key.action), KEY_ESCAPE, "keys: a click cancels")
	screen.key_time = 0.1
	key.pressed.emit()
	await _wait(0.3)
	_press_key(KEY_K)
	_expect(InputBindings.key_of(key.action), KEY_ESCAPE, "keys: the wait has an end")
	await _remove(screen)
	Settings.reset()


func _test_confirm() -> void:
	var screen: SettingsScreen = await _add("res://scenes/settings/settings_screen.tscn")
	screen.open()
	var row: OptionRow = screen.get_node("%Pages").find_child("WindowMode", true, false)
	row.grab_focus()
	_press("ui_right")
	await _wait(0.1)
	_expect(Settings.current.window_mode, GameSettings.WindowMode.BORDERLESS, "window mode: it changes at once")
	_expect(_root.gui_get_focus_owner(), row, "window mode: nothing is asked")
	_expect(screen.get_node("%Scaling").modulate.a, 1.0, "window mode: the whole screen can choose its scaling")
	Settings.current.camera_shake = 0.2
	screen.get_node("%Reset").grab_focus()
	screen.get_node("%Reset").pressed.emit()
	await _wait(0.1)
	_expect(_focus_owner(), "No", "confirm: the safe answer has the focus")
	for i in 4:
		_press("ui_down")
	_expect(screen.get_node("%Confirm").is_ancestor_of(_root.gui_get_focus_owner()), true, "confirm: keeps the focus inside")
	_press("ui_cancel")
	await _wait(0.8)
	_expect(Settings.current.camera_shake, 0.2, "confirm: no changes nothing")
	_expect(_root.gui_get_focus_owner(), screen.get_node("%Reset"), "confirm: the focus returns")
	screen.get_node("%Reset").pressed.emit()
	await _wait(0.1)
	_press("ui_up")
	_press("ui_accept")
	await _wait(0.1)
	_expect(Settings.current.camera_shake, 1.0, "confirm: yes resets")
	await _remove(screen)


func _test_pause() -> void:
	var game: Node = await _add("res://scenes/match/match.tscn")
	_press("pause")
	await _wait(0.1)
	_expect(_root.get_tree().paused, true, "pause: stops the match")
	_expect(_focus_owner(), "Resume", "pause: resume has the focus")
	_press("pause")
	await _wait(0.8)
	_expect(_root.get_tree().paused, false, "pause: the same key resumes")
	_root.get_tree().paused = false
	await _remove(game)


func _test_gamepad() -> void:
	var game: Node = await _add("res://scenes/match/match.tscn")
	_press_button(JOY_BUTTON_START)
	await _wait(0.1)
	_press_button(JOY_BUTTON_DPAD_DOWN)
	_press_button(JOY_BUTTON_A)
	await _wait(1.0)
	var settings: HangingRig = game.get_node("PauseMenu/%SettingsScreen")
	_expect(settings.state, HangingRig.State.HANGING, "gamepad: A chooses")
	_press_button(JOY_BUTTON_B)
	await _wait(1.0)
	_expect(_focus_owner(), "Settings", "gamepad: B goes back")
	_press_button(JOY_BUTTON_B)
	await _wait(0.8)
	_expect(_root.get_tree().paused, false, "gamepad: B resumes")
	_root.get_tree().paused = false
	await _remove(game)


func _press_button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		# The second gamepad has to work too.
		event.device = 1
		event.pressed = pressed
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


## The name of the sign or the row that has the focus.
func _focus_owner() -> String:
	var focused := _root.gui_get_focus_owner()
	if focused == null:
		return "nothing"
	return focused.owner.name if focused.name == "Button" else focused.name


func _press(action: StringName) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			_press_key(event.physical_keycode if event.physical_keycode else event.keycode)
			return
	_errors.append("%s has no key" % action)


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		_root.push_input(event)


func _restore_file() -> void:
	if _saved.is_empty():
		DirAccess.remove_absolute(SAVE_PATH)
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_buffer(_saved)


func _expect(actual: Variant, expected: Variant, what: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [what, expected, actual])

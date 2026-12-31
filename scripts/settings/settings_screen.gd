class_name SettingsScreen
extends HangingRig
## The board with every setting. Changes apply at once and are saved on closing.

signal closed

const RISKY: Array[StringName] = [&"window_mode", &"window_height"]

@export var move_cue: SoundCue
@export var back_cue: SoundCue

@export_group("Times")
## Time to keep a new window mode before it goes back.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var keep_time := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var key_time := 5.0

var _rows: Array[SettingRow] = []
var _keys: Array[KeyButton] = []
var _waiting: KeyButton
var _wait_left := 0.0
var _is_asking := false


func _ready() -> void:
	super()
	_rows.assign(%Pages.find_children("*", "SettingRow", true, false))
	_keys.assign(%Pages.find_children("*", "KeyButton", true, false))
	for row in _rows:
		row.changed.connect(_on_changed.bind(row))
	for key in _keys:
		key.pressed.connect(_wait_for_key.bind(key))
	for i in %Tabs.get_child_count():
		%Tabs.get_child(i).pressed.connect(show_page.bind(i))
	for button: Button in %Tabs.get_children() + [%Reset, %Back]:
		button.gui_input.connect(_on_button_input.bind(button))
	%Reset.pressed.connect(_reset)
	%Back.pressed.connect(close)
	_set_active(false)


func _process(delta: float) -> void:
	super(delta)
	if _waiting != null:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_stop_waiting()


## While it waits for a key, that key does nothing else.
func _input(event: InputEvent) -> void:
	if _waiting == null:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		InputBindings.rebind(Settings.current, _waiting.action, event.physical_keycode)
		_stop_waiting()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.is_pressed()):
		_stop_waiting()
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.HANGING and not _is_asking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_set_active(true)
	_refresh()
	drop(false)
	show_page(0)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func close() -> void:
	if state != State.HANGING:
		return
	_stop_waiting()
	get_viewport().gui_focus_changed.disconnect(_on_focus_changed)
	_set_active(false)
	Settings.save()
	_play(back_cue)
	hoist()
	await hoisted
	closed.emit()


func show_page(index: int) -> void:
	_stop_waiting()
	for i in %Pages.get_child_count():
		%Pages.get_child(i).visible = i == index
	var tab: Button = %Tabs.get_child(index)
	tab.button_pressed = true
	var first := _first_control(%Pages.get_child(index))
	for other: Button in %Tabs.get_children():
		other.focus_neighbor_bottom = other.get_path_to(first)
	first.focus_neighbor_top = first.get_path_to(tab)
	first.grab_focus()


func _first_control(page: Node) -> Control:
	for node: Control in page.find_children("*", "Control", true, false):
		if node.focus_mode == Control.FOCUS_ALL:
			return node
	return %Back


func _set_active(active: bool) -> void:
	%Content.focus_behavior_recursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if active else Control.FOCUS_BEHAVIOR_DISABLED)
	%Content.mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if active else Control.MOUSE_BEHAVIOR_DISABLED)


func _refresh() -> void:
	_list_window_sizes()
	for row in _rows:
		row.show_value(Settings.current.get(row.property))
	for key in _keys:
		key.show_key()
	var is_windowed := Settings.current.window_mode == GameSettings.WindowMode.WINDOWED
	%WindowSize.set_available(is_windowed)
	%Scaling.set_available(not is_windowed)


## Only the sizes that fit on this screen.
func _list_window_sizes() -> void:
	var names := PackedStringArray()
	var heights: Array = []
	var largest: int = Settings.largest_height()
	for height in GameSettings.WINDOW_HEIGHTS:
		if height <= largest:
			names.append("%d x %d" % [height * 16 / 9, height])
			heights.append(height)
	%WindowSize.set_options(names, heights)
	# The saved size may come from a larger screen.
	Settings.current.window_height = mini(Settings.current.window_height, largest)


func _on_changed(value: Variant, row: SettingRow) -> void:
	var before: Variant = Settings.current.get(row.property)
	Settings.current.set(row.property, value)
	Settings.apply()
	_play(move_cue)
	if row.property in RISKY:
		_refresh()
		if not await _ask("Keep these settings?", keep_time):
			Settings.current.set(row.property, before)
			Settings.apply()
			_refresh()


func _reset() -> void:
	if await _ask("Reset every setting?"):
		Settings.reset()
		_refresh()


func _ask(question: String, seconds: float = 0.0) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	_is_asking = true
	_set_active(false)
	var yes: bool = await %Confirm.ask(question, seconds)
	_set_active(true)
	_is_asking = false
	if focused != null:
		focused.grab_focus()
	return yes


func _on_button_input(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseMotion and event.relative and not button.has_focus():
		button.grab_focus()


func _wait_for_key(key: KeyButton) -> void:
	_waiting = key
	_wait_left = key_time
	key.show_waiting()


func _stop_waiting() -> void:
	_waiting = null
	for key in _keys:
		key.show_key()


func _on_focus_changed(_control: Control) -> void:
	if not _is_asking:
		_play(move_cue)

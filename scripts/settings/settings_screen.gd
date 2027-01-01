class_name SettingsScreen
extends HangingRig
## The board with every setting. Changes apply at once and are saved on closing.

signal closed

@export var move_cue: SoundCue
@export var back_cue: SoundCue
## What the gamepad does to show the chosen strength.
@export var preview_rumble: RumbleCue

@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var key_time := 5.0

var _rows: Array[SettingRow] = []
var _keys: Array[KeyButton] = []
var _waiting: KeyButton
var _waiting_device := Controls.Device.KEYBOARD
var _wait_left := 0.0
var _is_asking := false


func _ready() -> void:
	super()
	_rows.assign(%Pages.find_children("*", "SettingRow", true, false))
	# A row that both players share has a button without an action.
	_keys.assign(%Pages.find_children("*", "KeyButton", true, false).filter(
			func(key: KeyButton) -> bool: return key.action != &""))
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
	Controls.changed.connect(_show_controls)
	_set_active(false)


func _process(delta: float) -> void:
	super(delta)
	if _waiting != null:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_stop_waiting()


## While it waits for a key or a button, that one does nothing else. Any other device cancels.
func _input(event: InputEvent) -> void:
	if _waiting == null:
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if Controls.is_choice(event, _waiting_device):
		var action := _waiting.action
		_stop_waiting()
		Controls.rebind(action, event)
	elif event.is_pressed() and not (event is InputEventJoypadMotion or event is InputEventAction) and not event.is_echo():
		_stop_waiting()
	Controls.notice(event)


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
	_show_controls()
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
	Settings.current.set(row.property, value)
	Settings.apply()
	_play(move_cue)
	if row.property == &"vibration" and Controls.device == Controls.Device.GAMEPAD:
		Rumble.preview(preview_rumble)
	if row.property == &"window_mode":
		_refresh()


func _reset() -> void:
	if await _ask("Reset every setting?"):
		Settings.reset()
		_refresh()


func _ask(question: String) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	_is_asking = true
	_set_active(false)
	var yes: bool = await %Confirm.ask(question)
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
	_waiting_device = Controls.device
	_wait_left = key_time
	key.show_waiting()


func _stop_waiting() -> void:
	_waiting = null
	_show_controls()


## The page follows the device in use.
func _show_controls() -> void:
	for key in _keys:
		if key != _waiting:
			key.show_face(Controls.device)
	var can_choose: bool = Controls.has_single_pad()
	# The gamepad can be unplugged while its row is chosen.
	if %SingleGamepad.has_focus() and not can_choose:
		%Back.grab_focus()
	%SingleGamepad.set_available(can_choose)


func _on_focus_changed(_control: Control) -> void:
	if not _is_asking:
		_play(move_cue)

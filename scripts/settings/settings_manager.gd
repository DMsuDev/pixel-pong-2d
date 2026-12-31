extends Node
## Autoload "Settings": loads the player's settings, applies them and saves them.

signal changed

const WINDOW_MODES: Dictionary[GameSettings.WindowMode, Window.Mode] = {
	GameSettings.WindowMode.WINDOWED: Window.MODE_WINDOWED,
	GameSettings.WindowMode.BORDERLESS: Window.MODE_FULLSCREEN,
	GameSettings.WindowMode.EXCLUSIVE: Window.MODE_EXCLUSIVE_FULLSCREEN,
}

@export var defaults: GameSettings
@export var save_path := "user://settings.cfg"

var current: GameSettings

var _applied_mode := -1
var _applied_height := 0


func _ready() -> void:
	current = _copy_defaults()
	current.load_from(save_path)
	apply()
	get_tree().root.size_changed.connect(_fit_picture)


func apply() -> void:
	Engine.max_fps = current.max_fps
	_apply_window()
	_set_volume(&"Master", current.master_volume)
	_set_volume(&"Music", current.music_volume)
	_set_volume(&"SFX", current.sfx_volume)
	_set_volume(&"UI", current.ui_volume)
	InputBindings.apply(current)
	changed.emit()


func save() -> Error:
	var error := current.save_to(save_path)
	if error != OK:
		push_warning("Settings were not saved: %s" % error_string(error))
	return error


func reset() -> void:
	current = _copy_defaults()
	_applied_height = 0
	apply()
	save()


## Largest window, up to the wanted one, that fits in the free part of the screen.
static func fitting_height(wanted: int, free: Vector2i) -> int:
	var best := GameSettings.WINDOW_HEIGHTS[0]
	for height in GameSettings.WINDOW_HEIGHTS:
		if height <= wanted and height <= free.y and _window_size(height).x <= free.x:
			best = height
	return best


## Largest window size that fits on the screen where the game is.
func largest_height() -> int:
	return fitting_height(GameSettings.WINDOW_HEIGHTS[-1], _free_rect().size)


## Pixel perfect cannot go below the size of the viewport: it would cut the picture.
static func stretch_for(scaling: GameSettings.Scaling, window_size: Vector2i) -> Window.ContentScaleStretch:
	var base := _viewport_size()
	if scaling == GameSettings.Scaling.FILL or window_size.x < base.x or window_size.y < base.y:
		return Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	return Window.CONTENT_SCALE_STRETCH_INTEGER


static func _window_size(height: int) -> Vector2i:
	return Vector2i(height * _viewport_size().x / _viewport_size().y, height)


static func _viewport_size() -> Vector2i:
	return Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))


func _copy_defaults() -> GameSettings:
	return defaults.duplicate(true)


## Part of the screen without the taskbar and the title bar of the window.
func _free_rect() -> Rect2i:
	var window := get_tree().root
	var free := DisplayServer.screen_get_usable_rect(window.current_screen)
	var title_bar := window.get_size_with_decorations().y - window.size.y
	return free.grow_side(SIDE_TOP, -title_bar)


func _apply_window() -> void:
	var window := get_tree().root
	_fit_picture()
	# The editor owns the window of an embedded game.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if current.vsync else DisplayServer.VSYNC_DISABLED)
	# Changing a volume must not touch a window that the player has moved or stretched.
	if current.window_mode == _applied_mode and current.window_height == _applied_height:
		return
	_applied_mode = current.window_mode
	_applied_height = current.window_height
	var mode := WINDOW_MODES[current.window_mode]
	if window.mode != mode:
		window.mode = mode
	if mode == Window.MODE_WINDOWED:
		var free := _free_rect()
		var size := _window_size(fitting_height(current.window_height, free.size))
		window.size = size
		window.position = free.position + (free.size - size) / 2


func _fit_picture() -> void:
	var window := get_tree().root
	var is_windowed := current.window_mode == GameSettings.WindowMode.WINDOWED
	var scaling := GameSettings.Scaling.FILL if is_windowed else current.scaling
	var stretch := stretch_for(scaling, window.size)
	if window.content_scale_stretch != stretch:
		window.content_scale_stretch = stretch


func _set_volume(bus_name: StringName, volume: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		push_error("No audio bus named %s" % bus_name)
		return
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	if volume > 0.0:
		AudioServer.set_bus_volume_linear(bus, volume)

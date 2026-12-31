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
	apply()
	save()


## Largest multiple of the viewport, up to the wanted one, that fits in the usable screen.
static func fitting_scale(wanted: int, usable: Vector2i) -> int:
	var fits := usable / _viewport_size()
	return maxi(1, mini(wanted, mini(fits.x, fits.y)))


## Largest window size that fits on the screen where the game is.
func largest_scale() -> int:
	var screen := get_tree().root.current_screen
	return fitting_scale(GameSettings.MAX_WINDOW_SCALE, DisplayServer.screen_get_usable_rect(screen).size)


## Pixel perfect cannot go below the size of the viewport: it would cut the picture.
static func stretch_for(scaling: GameSettings.Scaling, window_size: Vector2i) -> Window.ContentScaleStretch:
	var base := _viewport_size()
	if scaling == GameSettings.Scaling.FILL or window_size.x < base.x or window_size.y < base.y:
		return Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	return Window.CONTENT_SCALE_STRETCH_INTEGER


static func _viewport_size() -> Vector2i:
	return Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))


func _copy_defaults() -> GameSettings:
	return defaults.duplicate(true)


func _apply_window() -> void:
	var window := get_tree().root
	_fit_picture()
	# The editor owns the window of an embedded game.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if current.vsync else DisplayServer.VSYNC_DISABLED)
	var mode := WINDOW_MODES[current.window_mode]
	if window.mode != mode:
		window.mode = mode
	if mode == Window.MODE_WINDOWED:
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		var size := _viewport_size() * fitting_scale(current.window_scale, usable.size)
		# Changing a volume must not move a window the player has placed.
		if window.size != size:
			window.size = size
			window.position = usable.position + (usable.size - size) / 2


func _fit_picture() -> void:
	var window := get_tree().root
	var stretch := stretch_for(current.scaling, window.size)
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

extends Node
## Autoload "Settings": loads the player's settings, applies them and saves them.

signal changed

## Lights of this group are only on at high quality. The others always are.
const HIGH_LIGHTS := &"high_lights"

@export var defaults: GameSettings
@export var save_path := "user://settings.cfg"
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var smallest_window := Vector2i(480, 270)
## How often it looks whether the resolution of the screen has changed.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var screen_check_time := 1.0

var current: GameSettings

## Whether the window is ready, and if it fills the screen.
var _is_placed := false
var _is_full := false
## Size that the game gave to the window. Any other one is from the player.
var _given_size := Vector2i.ZERO
## Number and size of the screen where the window is.
var _screen: Array = []
var _screen_wait := 0.0
## Size of the window for which the picture was fitted.
var _fitted_size := Vector2i.ZERO


func _ready() -> void:
	current = _copy_defaults()
	current.load_from(save_path)
	if _owns_window():
		get_tree().root.min_size = smallest_window
	apply()
	get_tree().node_added.connect(_fit_light)


## The size_changed signal of the window only tells when the viewport changes, and the one of the game never does.
func _process(delta: float) -> void:
	var window := get_tree().root
	if window.size != _fitted_size:
		_fit_picture()
		# The test room makes the window wider for its panel.
		if _owns_window() and window.content_scale_size == _viewport_size():
			remember_window(window.mode, window.size)
			# Godot changes the window by itself with Alt+Enter.
			if current.fullscreen != _is_full:
				apply()
	_screen_wait -= delta
	if _screen_wait <= 0.0 and _owns_window():
		_screen_wait = screen_check_time
		_check_screen()


func _exit_tree() -> void:
	if _owns_window():
		save()


## Keeps what the player does with the window, and not the sizes that the game gives to it.
func remember_window(mode: Window.Mode, size: Vector2i) -> void:
	if mode == Window.MODE_FULLSCREEN or mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		current.fullscreen = true
	elif mode != Window.MODE_MINIMIZED and current.fullscreen:
		# The size that it has now is not from the player either.
		current.fullscreen = false
	elif mode == Window.MODE_MAXIMIZED:
		current.window_maximized = true
	elif mode == Window.MODE_WINDOWED:
		current.window_maximized = false
		if size != _given_size:
			current.window_size = size
			_given_size = Vector2i.ZERO


func apply() -> void:
	Engine.max_fps = current.max_fps
	_apply_window()
	get_tree().call_group(HIGH_LIGHTS, &"set_enabled", current.quality == GameSettings.Quality.HIGH)
	_set_volume(&"Master", current.master_volume)
	_set_volume(&"Music", current.music_volume)
	_set_volume(&"SFX", current.sfx_volume)
	_set_volume(&"UI", current.ui_volume)
	changed.emit()


func save() -> Error:
	var error := current.save_to(save_path)
	if error != OK:
		push_warning("Settings were not saved: %s" % error_string(error))
	return error


func reset() -> void:
	current = _copy_defaults()
	_is_placed = false
	apply()
	save()


## Size for a window in the free part of the screen. Without a wanted one, the largest exact size.
static func fitting_size(wanted: Vector2i, free: Vector2i) -> Vector2i:
	if wanted == Vector2i.ZERO:
		var times := free / _viewport_size()
		wanted = _viewport_size() * maxi(mini(times.x, times.y), 1)
	return wanted.min(free)


## Whether pixel perfect and fill look different on a whole screen of this size.
static func has_choice_of_fit(screen: Vector2i) -> bool:
	var times := Vector2(screen) / Vector2(_viewport_size())
	var zoom := minf(times.x, times.y)
	return zoom > 1.0 and not is_equal_approx(zoom, roundf(zoom))


## Pixel perfect cannot go below the size of the viewport: it would cut the picture.
static func stretch_for(scaling: GameSettings.Scaling, window_size: Vector2i, base := _viewport_size()) -> Window.ContentScaleStretch:
	if scaling == GameSettings.Scaling.FILL or window_size.x < base.x or window_size.y < base.y:
		return Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	return Window.CONTENT_SCALE_STRETCH_INTEGER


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
	if not _owns_window():
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if current.vsync else DisplayServer.VSYNC_DISABLED)
	# Changing a volume must not touch a window that the player has moved or stretched.
	if _is_placed and current.fullscreen == _is_full:
		return
	_is_placed = true
	_is_full = current.fullscreen
	if current.fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	_place_window()
	if current.window_maximized:
		window.mode = Window.MODE_MAXIMIZED


func _place_window() -> void:
	var window := get_tree().root
	var free := _free_rect()
	_given_size = fitting_size(current.window_size, free.size)
	window.size = _given_size
	window.position = free.position + (free.size - _given_size) / 2


## A lower resolution can leave the window bigger than its screen. Moving it to another screen changes nothing.
func _check_screen() -> void:
	var window := get_tree().root
	var screen := [window.current_screen, DisplayServer.screen_get_size(window.current_screen)]
	var has_changed: bool = not _screen.is_empty() and screen[0] == _screen[0] and screen[1] != _screen[1]
	_screen = screen
	if has_changed and window.mode == Window.MODE_WINDOWED:
		_place_window()


## The editor owns the window of an embedded game.
func _owns_window() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func _fit_picture() -> void:
	var window := get_tree().root
	_fitted_size = window.size
	# The test room is wider than the game.
	var base := window.content_scale_size if window.content_scale_size != Vector2i.ZERO else _viewport_size()
	var scaling := current.scaling if current.fullscreen else GameSettings.Scaling.FILL
	var stretch := stretch_for(scaling, window.size, base)
	if window.content_scale_stretch != stretch:
		window.content_scale_stretch = stretch


func _fit_light(node: Node) -> void:
	if node is PointLight2D and node.is_in_group(HIGH_LIGHTS):
		node.enabled = current.quality == GameSettings.Quality.HIGH


func _set_volume(bus_name: StringName, volume: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		push_error("No audio bus named %s" % bus_name)
		return
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	if volume > 0.0:
		AudioServer.set_bus_volume_linear(bus, volume)

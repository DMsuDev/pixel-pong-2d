extends CanvasLayer
## Autoload "Gate": the only one that changes scenes. Two leaves shut over the screen, and the next one loads behind.

## Leaves for the places that do not ask for others, and for the start of the game.
@export var default_leaves: PackedScene

@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var close_time := 0.36
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var open_time := 0.5
## Time to read the sign with the gate shut. Without a sign it stays shut for bare_time.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var read_time := 0.9
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var bare_time := 0.4
## Time that the fire burns before the gate opens.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var burn_time := 0.15

@export_group("Slam")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var rebound := 7.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var rebound_time := 0.12
## Up to 8, which is what the leaves have to spare above and below the screen.
@export_range(0.0, 8.0, 1.0, "suffix:px") var shake := 5.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var shake_time := 0.25

@export_group("Lock")
## Size of the ember when the load starts and when it ends.
@export var ember_radius := Vector2(9.0, 18.0)
## Size of the fire and of its white core. It is bigger than the ball of the match.
@export var fire_radius := Vector2(20.0, 10.0)

@export_group("Sounds")
@export var slam_cue: SoundCue
@export var open_cue: SoundCue

var is_busy := false
## Leaves for the next time that it closes. Null for the default ones.
var next_leaves: PackedScene

## Keys and mouse do nothing until the gate starts to open.
var _is_blocking := false


func _ready() -> void:
	hide()
	_put_leaves(default_leaves)
	var shader := %Fire.material as ShaderMaterial
	shader.set_shader_parameter("head_radius", fire_radius.x)
	shader.set_shader_parameter("core_radius", fire_radius.y)


func _input(_event: InputEvent) -> void:
	if _is_blocking:
		get_viewport().set_input_as_handled()


## A higher haste makes everything quicker. Without a title there is no sign.
func go_to(path: String, title: String = "", detail: String = "", haste: float = 1.0) -> void:
	if is_busy:
		return
	is_busy = true
	_is_blocking = true
	%Title.text = title
	%Detail.text = detail
	await _close(haste)
	var shut_since := Time.get_ticks_msec()
	var scene := await _load(path)
	if scene != null:
		var wait := (read_time if title else bare_time) / haste - (Time.get_ticks_msec() - shut_since) / 1000.0
		if wait > 0.0:
			await _wait(wait)
		%Fire.ignite(Vector2.UP)
		await _wait(burn_time / haste)
		get_tree().paused = false
		get_tree().change_scene_to_packed(scene)
		await get_tree().scene_changed
	await _open(haste)


## For the start of the game: the boot picture is this same gate.
func start_closed() -> void:
	if is_busy:
		return
	is_busy = true
	_is_blocking = true
	show_shut()
	await _wait(bare_time)
	%Fire.ignite(Vector2.UP)
	await _wait(burn_time)
	await _open(1.0)


func show_shut() -> void:
	show()
	_move_leaves(0.0)
	%Lock.show()
	%Fire.rest(Vector2.ZERO)
	%Fire.born = 1.0
	_grow_ember(1.0)


func _close(haste: float) -> void:
	_put_leaves(next_leaves if next_leaves != null else default_leaves)
	show()
	%Lock.hide()
	if %Title.text:
		%Board.drop(false)
	var tween := _new_tween()
	tween.tween_method(_move_leaves, _leaves().travel, 0.0, close_time / haste).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tween.finished
	Audio.play(slam_cue)
	%Dust.restart()
	%Sparks.restart()
	_new_tween().tween_method(_shake, 1.0, 0.0, shake_time)
	tween = _new_tween()
	tween.tween_method(_move_leaves, 0.0, rebound, rebound_time * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_move_leaves, rebound, 0.0, rebound_time * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	%Lock.show()
	%Fire.rest(Vector2.ZERO)
	_grow_ember(0.0)


func _open(haste: float) -> void:
	# The first frames of a new screen are slow. They stay behind the gate.
	for i in 3:
		await get_tree().process_frame
	while get_tree().get_first_node_in_group(ShaderWarmup.GROUP) != null:
		await get_tree().process_frame
	_is_blocking = false
	Audio.play(open_cue)
	%Sparks.restart()
	%Lock.hide()
	%Board.hoist()
	var tween := _new_tween()
	tween.tween_method(_move_leaves, 0.0, _leaves().travel, open_time / haste).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	hide()
	is_busy = false


## Null if the scene cannot be loaded.
func _load(path: String) -> PackedScene:
	if not ResourceLoader.exists(path, "PackedScene") or ResourceLoader.load_threaded_request(path) != OK:
		push_error("Gate: there is no scene at '%s'" % path)
		return null
	var progress: Array = []
	while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_grow_ember(progress[0])
		await get_tree().process_frame
	_grow_ember(1.0)
	return ResourceLoader.load_threaded_get(path)


## Gap between the middle of the screen and each leaf.
func _move_leaves(gap: float) -> void:
	_leaves().part(gap)


func _leaves() -> GateLeaves:
	return %Leaves.get_child(0)


func _put_leaves(scene: PackedScene) -> void:
	if _leaves().scene_file_path == scene.resource_path:
		return
	_leaves().free()
	%Leaves.add_child(scene.instantiate())


func _shake(strength: float) -> void:
	offset.y = roundf(randf_range(-shake, shake) * strength * Settings.current.camera_shake)


func _grow_ember(progress: float) -> void:
	(%Fire.material as ShaderMaterial).set_shader_parameter("ember_radius", lerpf(ember_radius.x, ember_radius.y, progress))


## The test room changes the speed of the time, and the gate does not follow it.
func _new_tween() -> Tween:
	return create_tween().set_ignore_time_scale()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout

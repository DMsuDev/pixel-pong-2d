class_name HangingRig
extends Node2D
## Signs that hang one from another. They fall in, sway and go up again. Keep it at the top of the screen.

signal landed(sign: HangingSign, force: float)
signal hoisted

enum State { AWAY, HANGING, GOING }

const MAX_STEP := 1.0 / 240.0
const LINK_HEIGHT := 9.0
## Part of its pull that a chain gives back to the sign above.
const PULL_BACK := 0.16
## Speed at which landing counts as a full hit.
const FULL_HIT := 700.0

@export var motion: HangingMotion
@export var chain_link: Texture2D
## Higher makes the signs fall faster. The pause uses it.
@export_range(0.5, 4.0, 0.1) var haste := 1.0

@export_group("Sounds")
@export var drop_cue: SoundCue
@export var land_cue: SoundCue
@export var hoist_cue: SoundCue

## From top to bottom.
var signs: Array[HangingSign] = []
var state := State.AWAY

var _time := 0.0
## How far the winch has pulled the whole rig up.
var _wound := 0.0


func _ready() -> void:
	signs.assign(find_children("*", "HangingSign", false, false))
	for i in signs.size():
		signs[i].rest = signs[i].position
		# The upper signs hide the folded ones. The chains stay behind all of them.
		signs[i].z_index = signs.size() - i
	visible = false


func _process(delta: float) -> void:
	step(delta)


## With fold, the signs start behind the first one and come out as each one lands.
func drop(fold: bool) -> void:
	state = State.HANGING
	visible = true
	_wound = 0.0
	var above_screen := _height() + 30.0
	for i in signs.size():
		signs[i].reset(signs[i].rest - Vector2(0.0, above_screen))
		signs[i].folded = fold and i > 0
	if fold:
		signs[0].at.y = -signs[0].size.y - 30.0
	_play(drop_cue)


func hoist() -> void:
	if state != State.HANGING:
		return
	state = State.GOING
	_play(hoist_cue)


## Puts every sign in its place at once, for a player who does not want to wait.
func settle() -> void:
	for hanging in signs:
		hanging.reset(hanging.rest)
		hanging.is_taut = true


func is_unfolded() -> bool:
	return state == State.HANGING and signs.all(func(hanging: HangingSign) -> bool: return not hanging.folded)


func cut(index: int) -> void:
	signs[index].folded = false
	signs[index].is_cut = true
	signs[index].velocity.y = -120.0
	signs[index].tilt_velocity = randf_range(-0.5, 0.5)


func nudge(hanging: HangingSign, force: float = 1.0) -> void:
	hanging.velocity += Vector2(randf_range(-12.0, 12.0), -70.0 * force)
	hanging.tilt_velocity += 0.18 * force * (1.0 if randf() < 0.5 else -1.0)


## The train shakes the signs while it passes.
func tremble(delta: float) -> void:
	for hanging in signs:
		if randf() < delta * 14.0:
			hanging.velocity.y += randf_range(-34.0, 34.0)
			hanging.tilt_velocity += randf_range(-0.05, 0.05)


func step(delta: float) -> void:
	if state == State.AWAY:
		return
	var count := ceili(delta / MAX_STEP)
	for i in count:
		_step(delta / count)
	if state == State.GOING and _wound > _height() + 60.0:
		state = State.AWAY
		visible = false
		hoisted.emit()
	for hanging in signs:
		hanging.show_motion()
	queue_redraw()


func _step(delta: float) -> void:
	_time += delta
	if state == State.GOING:
		_wound += motion.hoist_speed * delta
	var pulls := _chain_forces()
	for i in signs.size():
		_move(i, pulls[i], delta)


## A chain pulls when it is stretched and does nothing when it is loose.
func _chain_forces() -> PackedFloat32Array:
	var forces := PackedFloat32Array()
	forces.resize(signs.size())
	forces.fill(motion.gravity * haste)
	for i in signs.size():
		var hanging := signs[i]
		if hanging.folded or hanging.is_cut:
			continue
		var stretch := hanging.at.y - _rest_height(i)
		if stretch > 0.0:
			var pull := (motion.stiffness * haste * stretch
				+ motion.damping * sqrt(haste) * (hanging.velocity.y - _speed_above(i)))
			forces[i] -= pull
			if i > 0:
				forces[i - 1] += pull * PULL_BACK
			if not hanging.is_taut:
				_land(i)
		elif stretch < -14.0:
			hanging.is_taut = false
	return forces


func _land(index: int) -> void:
	var hanging := signs[index]
	hanging.is_taut = true
	var force := clampf(hanging.velocity.y / FULL_HIT, 0.0, 1.0)
	if state != State.HANGING or force < 0.15:
		return
	var side := 1.0 if index % 2 else -1.0
	hanging.tilt_velocity += side * randf_range(0.25, 0.5) * force * 280.0 / hanging.size.x
	hanging.velocity.x += side * randf_range(16.0, 34.0) * force
	_play(land_cue, 1.25 - hanging.size.x / 1100.0 + index * 0.05)
	landed.emit(hanging, force)
	if index + 1 < signs.size() and signs[index + 1].folded:
		signs[index + 1].folded = false
		signs[index + 1].velocity.y = 60.0


func _move(index: int, force: float, delta: float) -> void:
	var hanging := signs[index]
	if hanging.folded:
		var above := signs[index - 1]
		hanging.at = above.at + Vector2(0.0, above.size.y - hanging.size.y - 4.0)
		hanging.velocity.y = above.velocity.y
		return
	hanging.velocity.y += force * delta
	if hanging.is_cut:
		hanging.at += hanging.velocity * delta
		hanging.tilt += hanging.tilt_velocity * delta
		return
	# A row of springs works like a whip, so the way up has a limit.
	var fastest := motion.hoist_speed * 1.3 if state == State.GOING else motion.max_rebound
	hanging.velocity.y = maxf(hanging.velocity.y, -fastest)
	hanging.at.y += hanging.velocity.y * delta
	var lowest := _rest_height(index) + motion.max_stretch
	if hanging.at.y > lowest:
		hanging.at.y = lowest
		hanging.velocity.y = minf(hanging.velocity.y, _speed_above(index))
	# Each sign follows only part of the sway above it, or the last one would swing wildly.
	var follow := (signs[index - 1].at.x - signs[index - 1].rest.x) * 0.6 if index else 0.0
	var offset := hanging.at.x - hanging.rest.x
	var wind := motion.wind * (sin(_time * 0.9 - index * 0.7) + 0.36 * sin(_time * 2.3 + index))
	hanging.velocity.x += (wind - motion.sway_speed ** 2 * (offset - follow)
		- motion.sway_damping * hanging.velocity.x) * delta
	hanging.at.x += hanging.velocity.x * delta
	hanging.tilt_velocity -= (motion.tilt_speed ** 2 * hanging.tilt
		+ motion.tilt_damping * hanging.tilt_velocity) * delta
	hanging.tilt += hanging.tilt_velocity * delta
	if absf(hanging.tilt) > motion.max_tilt:
		hanging.tilt = signf(hanging.tilt) * motion.max_tilt
		hanging.tilt_velocity *= -0.4


func _height() -> float:
	var last: HangingSign = signs.back()
	return last.rest.y + last.size.y


## Height where the sign would rest now, given where the one above is.
func _rest_height(index: int) -> float:
	if index == 0:
		return signs[0].rest.y - _wound
	return signs[index - 1].at.y + signs[index].rest.y - signs[index - 1].rest.y


func _speed_above(index: int) -> float:
	if index > 0:
		return signs[index - 1].velocity.y
	return -motion.hoist_speed if state == State.GOING else 0.0


func _draw() -> void:
	if chain_link == null:
		return
	for i in signs.size():
		var hanging := signs[i]
		if hanging.folded or hanging.is_cut or hanging.chain_spread == 0.0:
			continue
		for side: float in [-hanging.chain_spread, hanging.chain_spread]:
			var top := Vector2(hanging.rest.x + side, -12.0)
			if i > 0:
				var above := signs[i - 1]
				top = above.at + Vector2(side, above.size.y - 4.0 + side * above.tilt)
			_draw_chain(top, hanging.at + Vector2(side, 4.0 + side * hanging.tilt))


func _draw_chain(from: Vector2, to: Vector2) -> void:
	var count := ceili((to.y - from.y) / LINK_HEIGHT)
	for i in count:
		var at := Vector2(lerpf(from.x, to.x, float(i) / count), from.y + i * LINK_HEIGHT)
		draw_texture(chain_link, (at - Vector2(chain_link.get_width() / 2.0, 0.0)).round())


func _play(cue: SoundCue, pitch: float = 1.0) -> void:
	if cue != null:
		Audio.play(cue, pitch)

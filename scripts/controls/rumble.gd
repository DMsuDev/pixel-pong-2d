extends Node
## Autoload "Rumble": shakes the gamepad of the player that something happens to.

## A gamepad got a cue.
signal shook(player: int, cue: RumbleCue)

## When each gamepad stops, and how strong it shakes until then.
var _until: Array[int] = [0, 0]
var _force: Array[float] = [0.0, 0.0]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		stop()


## Side -1 is the red player, 1 the blue one and 0 both.
func play(cue: RumbleCue, side: int) -> void:
	if cue == null:
		return
	for player in 2:
		if side == 0 or player == (0 if side < 0 else 1):
			_shake(player, cue)


func is_shaking(player: int) -> bool:
	return Time.get_ticks_msec() < _until[player]


func stop() -> void:
	for player in 2:
		_until[player] = 0
		Input.stop_joy_vibration(Controls.pad_of(player))


## To feel a cue out of a match, on every gamepad.
func preview(cue: RumbleCue) -> void:
	for pad in Input.get_connected_joypads():
		_send(pad, cue)


func _shake(player: int, cue: RumbleCue) -> void:
	var is_ai := MatchSetup.versus_ai and player == 1
	if is_ai or Controls.device_of(player) != Controls.Device.GAMEPAD or Settings.current.vibration <= 0.0:
		return
	var force := maxf(cue.weak, cue.strong)
	# A new shake takes the place of the old one, so a weak one waits for a strong one to end.
	if is_shaking(player) and force < _force[player]:
		return
	_force[player] = force
	_until[player] = Time.get_ticks_msec() + int(cue.time * 1000.0)
	_send(Controls.pad_of(player), cue)
	shook.emit(player, cue)


func _send(pad: int, cue: RumbleCue) -> void:
	var amount := Settings.current.vibration
	Input.start_joy_vibration(pad, cue.weak * amount, cue.strong * amount, cue.time)

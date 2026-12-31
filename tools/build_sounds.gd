## Generates the sounds and the menu music, always with the same result.
## Run: godot --headless --path . --script tools/build_sounds.gd -- <output folder>
extends SceneTree

const RATE := 44100
const SEED := 7

## Partials of each material: [frequency ratio, volume, seconds to fade].
const WOOD: Array[Vector3] = [Vector3(1.0, 1.0, 0.05), Vector3(2.57, 0.5, 0.025), Vector3(4.7, 0.25, 0.012)]
const IRON: Array[Vector3] = [
	Vector3(1.0, 1.0, 0.45), Vector3(2.76, 0.6, 0.3), Vector3(5.4, 0.35, 0.16), Vector3(8.93, 0.18, 0.08)]

const EIGHTH := 0.15
## Menu theme in D dorian, one bar of six eighths per row. 0 lets the last note ring.
const THEME_A: Array[Array] = [
	[74, 0, 69, 74, 76, 77], [76, 0, 72, 69, 0, 0], [74, 0, 69, 74, 76, 77], [79, 77, 76, 74, 0, 0],
	[77, 0, 74, 77, 79, 81], [79, 0, 76, 72, 0, 0], [74, 76, 77, 76, 74, 72], [74, 0, 0, 74, 0, 0]]
const THEME_B: Array[Array] = [
	[81, 0, 81, 79, 77, 76], [77, 0, 74, 69, 0, 0], [79, 0, 79, 77, 76, 74], [76, 0, 72, 67, 0, 0],
	[77, 0, 77, 76, 74, 72], [74, 0, 69, 65, 0, 0], [67, 69, 71, 72, 74, 76], [74, 0, 0, 74, 0, 0]]
## Chord of each bar: root and whether it is major.
const CHORDS_A: Array[Vector2i] = [
	Vector2i(50, 0), Vector2i(48, 1), Vector2i(50, 0), Vector2i(48, 1),
	Vector2i(53, 1), Vector2i(48, 1), Vector2i(45, 0), Vector2i(50, 0)]
const CHORDS_B: Array[Vector2i] = [
	Vector2i(53, 1), Vector2i(50, 0), Vector2i(48, 1), Vector2i(48, 1),
	Vector2i(53, 1), Vector2i(50, 0), Vector2i(55, 1), Vector2i(50, 0)]

var _random := RandomNumberGenerator.new()


func _initialize() -> void:
	var folder := "res://assets/audio" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var failed := false
	for sound: String in ["ui_move", "ui_confirm", "ui_back", "ball_hit", "wall_hit", "parry", "goal",
			"train_warning", "cannon_aim", "cannon_lock", "cannon_shot", "shot_miss", "bolt_shot", "fire_breath",
			"explosion", "fuse", "cart_break", "cart_back", "obstacle_land", "obstacle_hit", "obstacle_break",
			"crystal", "pickup", "power_end", "shield",
			"sign_drop", "sign_land", "sign_hoist", "gate_slam", "gate_open"]:
		_random.seed = SEED
		failed = not _save(call("_" + sound), folder.path_join("sfx/%s.wav" % sound), 0.8) or failed
	_random.seed = SEED
	failed = not _save(_menu_theme(), folder.path_join("music/menu.wav"), 0.7) or failed
	quit(1 if failed else 0)


func _ui_move() -> PackedFloat32Array:
	return _strike(880.0, WOOD, 0.09)


func _ui_confirm() -> PackedFloat32Array:
	var sound := _silence(0.45)
	_mix(sound, _pluck(74, 0.3), 0.0, 0.8)
	_mix(sound, _pluck(81, 0.36), 0.08, 1.0)
	return sound


func _ui_back() -> PackedFloat32Array:
	var sound := _silence(0.4)
	_mix(sound, _pluck(69, 0.25), 0.0, 0.8)
	_mix(sound, _pluck(62, 0.32), 0.07, 1.0)
	return sound


func _ball_hit() -> PackedFloat32Array:
	var sound := _silence(0.24)
	_mix(sound, _strike(210.0, WOOD, 0.24), 0.0, 1.0)
	_mix(sound, _strike(520.0, WOOD, 0.12), 0.0, 0.5)
	_mix(sound, _noise(0.24, 0.12, 0.06), 0.0, 0.7)
	return sound


func _wall_hit() -> PackedFloat32Array:
	var sound := _silence(0.16)
	_mix(sound, _strike(340.0, WOOD, 0.16), 0.0, 0.8)
	_mix(sound, _noise(0.08, 0.35, 0.012), 0.0, 0.8)
	return sound


## Iron against the ball, brighter than a normal hit.
func _parry() -> PackedFloat32Array:
	var sound := _silence(0.7)
	_mix(sound, _strike(210.0, WOOD, 0.2), 0.0, 0.6)
	_mix(sound, _strike(740.0, IRON, 0.7), 0.0, 1.0)
	_mix(sound, _strike(1110.0, IRON, 0.5), 0.03, 0.6)
	_mix(sound, _noise(0.1, 0.4, 0.015), 0.0, 0.6)
	return sound


func _goal() -> PackedFloat32Array:
	var sound := _silence(1.6)
	_mix(sound, _strike(294.0, IRON, 1.6), 0.0, 0.8)
	var notes: Array[int] = [62, 69, 74, 78, 81]
	for i in notes.size():
		_mix(sound, _pluck(notes[i], 0.9), 0.07 * i, 0.7)
	return sound


## Two strokes of the signal bell and a steam whistle.
func _train_warning() -> PackedFloat32Array:
	var sound := _silence(1.9)
	_mix(sound, _strike(740.0, IRON, 0.9), 0.0, 0.6)
	_mix(sound, _strike(740.0, IRON, 0.9), 0.3, 0.6)
	var whistle := _silence(1.2)
	var phases: Array[float] = [0.0, 0.0, 0.0]
	var chord: Array[float] = [370.0, 440.0, 554.0]
	for i in whistle.size():
		var t := float(i) / RATE
		var bend := 0.94 + 0.06 * minf(t / 0.12, 1.0)
		var level := minf(t / 0.06, 1.0) * minf((1.2 - t) / 0.3, 1.0)
		for voice in chord.size():
			phases[voice] += TAU * chord[voice] * bend / RATE
			whistle[i] += (sin(phases[voice]) + 0.25 * sin(2.0 * phases[voice])) * level * 0.3
	_mix(sound, whistle, 0.65, 0.6)
	_mix(sound, _noise(1.1, 0.5, 0.6), 0.65, 0.12)
	return sound


## Lasts exactly as long as the aiming, with ticks that come faster and faster.
func _cannon_aim() -> PackedFloat32Array:
	var sound := _silence(1.0)
	var hiss := 0.0
	var crackle := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		if _random.randf() < 0.0012:
			crackle = 1.0
		crackle *= 0.995
		var white := _random.randf_range(-1.0, 1.0)
		hiss += (white - hiss) * 0.5
		sound[i] = (white - hiss) * (0.18 + 0.12 * t + 0.6 * crackle) * minf((1.0 - t) / 0.02, 1.0)
	for time: float in [0.0, 0.3, 0.54, 0.72, 0.85, 0.94]:
		_mix(sound, _strike(620.0 + 260.0 * time, WOOD, 0.06), time, 0.7)
	return sound


func _cannon_lock() -> PackedFloat32Array:
	var sound := _silence(0.4)
	for time: float in [0.0, 0.13, 0.26]:
		_mix(sound, _strike(1180.0, IRON, 0.13), time, 0.8)
	return sound


func _cannon_shot() -> PackedFloat32Array:
	var sound := _silence(1.0)
	var phase := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		phase += TAU * (42.0 + 90.0 * exp(-t * 18.0)) / RATE
		sound[i] = tanh(2.2 * sin(phase)) * exp(-t * 5.5)
	_mix(sound, _noise(0.9, 0.08, 0.2), 0.0, 1.4)
	_mix(sound, _noise(0.05, 0.8, 0.01), 0.0, 0.7)
	return sound


## The shot buries itself in the floor.
func _shot_miss() -> PackedFloat32Array:
	var sound := _silence(0.35)
	_mix(sound, _strike(95.0, WOOD, 0.3), 0.0, 1.0)
	_mix(sound, _noise(0.3, 0.2, 0.06), 0.0, 0.9)
	return sound


## The string of a ballista hits its frame.
func _bolt_shot() -> PackedFloat32Array:
	var sound := _silence(0.5)
	_mix(sound, _pluck(43, 0.45), 0.0, 1.0)
	_mix(sound, _strike(150.0, WOOD, 0.2), 0.0, 1.0)
	_mix(sound, _noise(0.25, 0.6, 0.07), 0.02, 0.5)
	return sound


func _fire_breath() -> PackedFloat32Array:
	var sound := _silence(1.3)
	var low := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		low += (_random.randf_range(-1.0, 1.0) - low) * (0.05 + 0.12 * exp(-t * 3.0))
		sound[i] = low * minf(t / 0.08, 1.0) * exp(-maxf(t - 0.35, 0.0) * 4.0) * (1.0 + 0.3 * sin(TAU * 23.0 * t))
	return _soft_end(sound)


func _explosion() -> PackedFloat32Array:
	var sound := _silence(1.4)
	var phase := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		phase += TAU * (30.0 + 80.0 * exp(-t * 12.0)) / RATE
		sound[i] = tanh(3.0 * sin(phase)) * exp(-t * 4.0)
	_mix(sound, _noise(1.3, 0.05, 0.35), 0.0, 1.8)
	_mix(sound, _noise(0.12, 0.7, 0.03), 0.0, 0.8)
	return sound


func _fuse() -> PackedFloat32Array:
	var sound := _silence(0.8)
	for i in 26:
		_mix(sound, _noise(0.05, 0.9, 0.008), _random.randf_range(0.0, 0.7), _random.randf_range(0.3, 0.9))
	_mix(sound, _noise(0.8, 0.8, 1.2), 0.0, 0.25)
	return sound


## Boards and iron falling apart.
func _cart_break() -> PackedFloat32Array:
	var sound := _silence(1.1)
	_mix(sound, _noise(0.6, 0.12, 0.12), 0.0, 1.6)
	for i in 9:
		var time := 0.02 + 0.07 * i + _random.randf_range(0.0, 0.03)
		_mix(sound, _strike(_random.randf_range(160.0, 420.0), WOOD, 0.2), time, 1.0 - 0.08 * i)
	_mix(sound, _strike(392.0, IRON, 0.8), 0.05, 0.35)
	_mix(sound, _strike(587.0, IRON, 0.6), 0.32, 0.2)
	return sound


## Three hammer strokes, each one higher.
func _cart_back() -> PackedFloat32Array:
	var sound := _silence(0.8)
	for i in 3:
		_mix(sound, _strike(440.0 * pow(1.26, i), IRON, 0.4), 0.13 * i, 0.6)
		_mix(sound, _strike(260.0, WOOD, 0.1), 0.13 * i, 0.5)
	return sound


func _obstacle_land() -> PackedFloat32Array:
	var sound := _silence(0.22)
	_mix(sound, _strike(130.0, WOOD, 0.22), 0.0, 1.0)
	_mix(sound, _noise(0.12, 0.15, 0.03), 0.0, 0.6)
	return sound


func _obstacle_hit() -> PackedFloat32Array:
	var sound := _silence(0.2)
	_mix(sound, _strike(280.0, WOOD, 0.2), 0.0, 1.0)
	_mix(sound, _noise(0.1, 0.5, 0.02), 0.0, 0.9)
	return sound


func _obstacle_break() -> PackedFloat32Array:
	var sound := _silence(0.5)
	_mix(sound, _noise(0.35, 0.25, 0.07), 0.0, 1.3)
	for i in 5:
		_mix(sound, _strike(_random.randf_range(220.0, 520.0), WOOD, 0.14), 0.045 * i, 0.9 - 0.12 * i)
	return sound


func _crystal() -> PackedFloat32Array:
	var sound := _silence(0.9)
	_mix(sound, _strike(1318.0, IRON, 0.9), 0.0, 0.7)
	_mix(sound, _strike(1976.0, IRON, 0.7), 0.03, 0.4)
	return sound


func _pickup() -> PackedFloat32Array:
	var sound := _silence(0.7)
	var notes: Array[int] = [74, 78, 81, 86]
	for i in notes.size():
		_mix(sound, _pluck(notes[i], 0.4), 0.055 * i, 0.8)
	return sound


func _power_end() -> PackedFloat32Array:
	var sound := _silence(0.45)
	_mix(sound, _pluck(69, 0.25), 0.0, 0.7)
	_mix(sound, _pluck(64, 0.35), 0.08, 0.7)
	return sound


func _shield() -> PackedFloat32Array:
	var sound := _silence(0.9)
	_mix(sound, _strike(262.0, IRON, 0.9), 0.0, 1.0)
	_mix(sound, _strike(524.0, IRON, 0.6), 0.0, 0.5)
	_mix(sound, _noise(0.08, 0.5, 0.02), 0.0, 0.5)
	return sound


## A chain running through a ring, link by link and faster while the sign falls.
func _sign_drop() -> PackedFloat32Array:
	var sound := _silence(0.5)
	var time := 0.0
	while time < 0.38:
		_mix(sound, _strike(_random.randf_range(1500.0, 2300.0), IRON, 0.07), time, 0.25 + time)
		time += lerpf(0.05, 0.018, time / 0.38)
	return sound


## The chain pulls tight and the wood answers.
func _sign_land() -> PackedFloat32Array:
	var sound := _silence(0.6)
	_mix(sound, _strike(120.0, WOOD, 0.3), 0.0, 1.0)
	_mix(sound, _strike(310.0, WOOD, 0.15), 0.0, 0.5)
	_mix(sound, _strike(980.0, IRON, 0.4), 0.0, 0.22)
	_mix(sound, _strike(1310.0, IRON, 0.3), 0.07, 0.12)
	_mix(sound, _noise(0.1, 0.2, 0.02), 0.0, 0.5)
	return sound


## The ratchet of a winch.
func _sign_hoist() -> PackedFloat32Array:
	var sound := _silence(0.5)
	for i in 9:
		_mix(sound, _strike(700.0 + 45.0 * i, WOOD, 0.05), 0.045 * i, 0.8)
		_mix(sound, _strike(1700.0 + 60.0 * i, IRON, 0.05), 0.045 * i, 0.3)
	return sound


## Two heavy leaves meet: a deep hit, the wood and the iron that keeps ringing.
func _gate_slam() -> PackedFloat32Array:
	var sound := _silence(1.0)
	var phase := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		phase += TAU * (45.0 + 70.0 * exp(-t * 18.0)) / RATE
		sound[i] = tanh(2.0 * sin(phase)) * exp(-t * 9.0)
	_mix(sound, _strike(95.0, WOOD, 0.4), 0.0, 1.0)
	_mix(sound, _strike(330.0, IRON, 0.9), 0.0, 0.3)
	_mix(sound, _strike(110.0, WOOD, 0.3), 0.09, 0.5)
	_mix(sound, _noise(0.25, 0.12, 0.05), 0.0, 1.2)
	return sound


## The lock jumps and the hinges run.
func _gate_open() -> PackedFloat32Array:
	var sound := _silence(0.7)
	_mix(sound, _strike(620.0, IRON, 0.4), 0.0, 0.5)
	_mix(sound, _strike(210.0, WOOD, 0.2), 0.02, 0.8)
	_mix(sound, _noise(0.6, 0.06, 0.2), 0.03, 1.4)
	for i in 6:
		_mix(sound, _strike(240.0 - 14.0 * i, WOOD, 0.06), 0.08 + 0.07 * i, 0.4)
	return sound


## Lute, bass and frame drum. Notes near the end ring into the start, so the loop has no gap.
func _menu_theme() -> PackedFloat32Array:
	var bars := THEME_A + THEME_A + THEME_B + THEME_B
	var chords := CHORDS_A + CHORDS_A + CHORDS_B + CHORDS_B
	var music := _silence(bars.size() * 6 * EIGHTH)
	for bar in bars.size():
		var start := bar * 6 * EIGHTH
		for step in 6:
			var time := start + step * EIGHTH
			if bars[bar][step] != 0:
				_mix(music, _pluck(bars[bar][step], 0.9), time, 0.85)
			var root := chords[bar].x
			if step % 3 == 0:
				_mix(music, _pluck(root - 12 if step == 0 else root - 5, 0.8), time, 0.9)
				_mix(music, _strike(82.0 if step == 0 else 120.0, WOOD, 0.2), time, 0.9 if step == 0 else 0.5)
			else:
				_mix(music, _pluck(root + (12 if step % 3 == 1 else 7), 0.35), time, 0.28)
				_mix(music, _pluck(root + (4 if chords[bar].y else 3), 0.35), time, 0.24)
				# The drum rolls only in the second time of each half.
				if (bar / 8) % 2 == 1:
					_mix(music, _noise(0.05, 0.6, 0.012), time, 0.22)
	return music


## A body that rings with the partials of its material.
func _strike(frequency: float, material: Array[Vector3], seconds: float) -> PackedFloat32Array:
	var sound := _silence(seconds)
	for partial in material:
		var step := TAU * frequency * partial.x / RATE
		var decay := exp(-1.0 / (partial.z * RATE))
		var level := partial.y
		for i in sound.size():
			sound[i] += sin(step * i) * level
			level *= decay
	return _soft_end(sound)


## A plucked string (Karplus-Strong).
func _pluck(note: int, seconds: float) -> PackedFloat32Array:
	var period := RATE / (440.0 * pow(2.0, (note - 69) / 12.0)) - 0.5
	var length := int(period)
	# An all-pass filter adds the part of the period that is shorter than a sample.
	var fraction := period - length
	var tuning := (1.0 - fraction) / (1.0 + fraction)
	var string := PackedFloat32Array()
	string.resize(length)
	var last := 0.0
	var center := 0.0
	for i in length:
		last += (_random.randf_range(-1.0, 1.0) - last) * 0.45
		string[i] = last
		center += last / length
	for i in length:
		string[i] -= center
	var sound := _silence(seconds)
	var previous := 0.0
	var tuned_in := 0.0
	var tuned_out := 0.0
	for i in sound.size():
		var index := i % length
		var current := string[index]
		sound[i] = current
		var average := 0.4985 * (current + previous)
		previous = current
		tuned_out = tuning * (average - tuned_out) + tuned_in
		tuned_in = average
		string[index] = tuned_out
	return _soft_end(sound)


## Filtered noise that fades out. A brightness of 1 lets every frequency through.
func _noise(seconds: float, brightness: float, fade: float) -> PackedFloat32Array:
	var sound := _silence(seconds)
	var last := 0.0
	for i in sound.size():
		last += (_random.randf_range(-1.0, 1.0) - last) * brightness
		sound[i] = last * exp(-float(i) / (fade * RATE)) / sqrt(brightness)
	return _soft_end(sound)


func _silence(seconds: float) -> PackedFloat32Array:
	var sound := PackedFloat32Array()
	sound.resize(roundi(seconds * RATE))
	return sound


## The last 5 milliseconds go to zero, so no sound ends with a click.
func _soft_end(sound: PackedFloat32Array) -> PackedFloat32Array:
	var length := mini(sound.size(), RATE / 200)
	for i in length:
		sound[sound.size() - 1 - i] *= float(i) / length
	return sound


func _mix(target: PackedFloat32Array, sound: PackedFloat32Array, seconds: float, volume: float) -> void:
	var start := roundi(seconds * RATE)
	for i in sound.size():
		target[(start + i) % target.size()] += sound[i] * volume


func _save(sound: PackedFloat32Array, path: String, peak: float) -> bool:
	var highest := 0.0001
	for value in sound:
		highest = maxf(highest, absf(value))
	var data := PackedByteArray()
	data.resize(sound.size() * 2)
	for i in sound.size():
		data.encode_s16(i * 2, roundi(sound[i] / highest * peak * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := stream.save_to_wav(path)
	print("%s %.2f s: %s" % [path.get_file(), float(sound.size()) / RATE, error_string(error)])
	return error == OK

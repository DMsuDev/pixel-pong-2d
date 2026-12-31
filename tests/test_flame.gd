extends RefCounted
## The tail of the ball follows the path that the ball really took.

const STEP := 1.0 / 60.0

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	var flame := Flame.new()
	flame.material = ShaderMaterial.new()
	flame.rise = 0.0
	root.add_child(flame)
	flame.set_process(false)
	# Down to the right, and back up from a wall at y = 200.
	flame.position = Vector2(100, 100)
	flame.restart()
	for i in 10:
		_move(flame, Vector2(10, 10))
	for i in 3:
		_move(flame, Vector2(10, -10))
	var trail := flame.trail()
	_expect(trail[0] == flame.position, "the tail starts at the ball")
	var lowest := 0.0
	for point in trail:
		lowest = maxf(lowest, point.y)
	_expect(lowest > 195.0, "the tail bends at the wall, lowest %.1f" % lowest)
	_expect(trail[-1].y < lowest - 5.0, "the end of the tail is still before the bounce")
	var slow := _length_at(flame, 380.0)
	var fast := _length_at(flame, 800.0)
	_expect(fast > slow * 1.8, "the tail grows with the speed, %.1f and %.1f" % [slow, fast])
	_expect(fast < flame.reach, "the tail fits in its area")
	flame.position = Vector2(480, 290)
	flame.restart()
	_move(flame, Vector2.ZERO)
	_expect(flame.trail()[-1] == Vector2(480, 290), "a new serve leaves no tail across the screen")
	flame.lean = Vector2(130, 0)
	_expect(flame.trail()[-1].x > 480.0, "the fire of a waiting ball leans")
	flame.queue_free()
	var scene: PackedScene = load("res://scenes/ball/flame.tscn")
	var one: Flame = scene.instantiate()
	var other: Flame = scene.instantiate()
	root.add_child(one)
	root.add_child(other)
	_expect(one.material != other.material, "two balls do not share their tail")
	one.queue_free()
	other.queue_free()
	return _errors


func _length_at(flame: Flame, speed: float) -> float:
	flame.position = Vector2.ZERO
	flame.restart()
	for i in 30:
		_move(flame, Vector2(speed * STEP, 0))
	var trail := flame.trail()
	return trail[0].distance_to(trail[-1])


func _move(flame: Flame, motion: Vector2) -> void:
	flame.position += motion
	flame._process(STEP)


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_errors.append(what)

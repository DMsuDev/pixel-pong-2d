extends RefCounted
## The signs must always come to rest where the editor places them, whatever happens to them.

const STEP := 1.0 / 60.0
const PLACES: Array[Vector2] = [
	Vector2(480, 40), Vector2(480, 190), Vector2(480, 252), Vector2(480, 314), Vector2(480, 376)]

var _errors: Array[String] = []
var _rig: HangingRig


func run(root: Node) -> Array[String]:
	_rig = HangingRig.new()
	_rig.motion = HangingMotion.new()
	for i in PLACES.size():
		var hanging := HangingSign.new()
		hanging.size = Vector2(576, 116) if i == 0 else Vector2(280, 38)
		hanging.position = PLACES[i]
		_rig.add_child(hanging)
	root.add_child(_rig)
	_rig.set_process(false)
	_test_drop()
	_test_long_wait()
	_test_settle()
	_test_hoist()
	_test_cut()
	_rig.free()
	return _errors


func _test_drop() -> void:
	_expect(_rig.visible, false, "hidden before the first drop")
	for fold: bool in [true, false]:
		_rig.drop(fold)
		_expect(_rig.visible, true, "visible while it falls")
		_expect(_rig.signs[0].position.y < -_rig.signs[0].size.y, true, "starts above the screen")
		var longest := 0.0
		for i in 180:
			_rig.step(STEP)
			longest = maxf(longest, _longest_stretch())
		_expect(_rig.is_unfolded(), true, "unfolded after 3 seconds")
		_expect(longest <= _rig.motion.max_stretch + 1.0, true, "chain limit, got %.1f" % longest)
		_expect(_farthest() <= 8.0, true, "at rest after a drop, got %.1f" % _farthest())


func _test_long_wait() -> void:
	var farthest := 0.0
	var tilt := 0.0
	for i in 60 * 180:
		if i % 40 == 0:
			_rig.nudge(_rig.signs[1 + i / 40 % 4])
		_rig.step(STEP)
		farthest = maxf(farthest, _farthest())
		for hanging in _rig.signs:
			tilt = maxf(tilt, absf(hanging.tilt))
	_expect(farthest <= 16.0, true, "still in place after 3 minutes, got %.1f" % farthest)
	_expect(tilt <= _rig.motion.max_tilt, true, "tilt limit")


func _test_settle() -> void:
	_rig.drop(true)
	_rig.step(STEP)
	_expect(_rig.is_unfolded(), false, "folded while it falls")
	_rig.settle()
	_expect(_rig.is_unfolded(), true, "unfolded at once")
	_expect(_farthest(), 0.0, "in place at once")


func _test_hoist() -> void:
	var count := [0]
	_rig.hoisted.connect(func() -> void: count[0] += 1)
	_rig.hoist()
	_rig.hoist()
	for i in 60:
		_rig.step(STEP)
	_expect(count[0], 1, "hoisted once")
	_expect(_rig.visible, false, "hidden after going up")


func _test_cut() -> void:
	_rig.drop(false)
	_rig.settle()
	_rig.cut(4)
	for i in 60:
		_rig.step(STEP)
	_expect(_rig.signs[4].position.y > 540.0, true, "a cut sign falls off the screen")
	_expect(absf(_rig.signs[3].position.y - PLACES[3].y) <= 8.0, true, "the others stay")


func _longest_stretch() -> float:
	var longest := 0.0
	for i in _rig.signs.size():
		if _rig.signs[i].folded:
			continue
		var above := _rig.signs[i - 1].at.y - PLACES[i - 1].y if i else 0.0
		longest = maxf(longest, _rig.signs[i].at.y - PLACES[i].y - above)
	return longest


func _farthest() -> float:
	var farthest := 0.0
	for i in _rig.signs.size():
		farthest = maxf(farthest, _rig.signs[i].at.distance_to(PLACES[i]))
	return farthest


func _expect(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [label, expected, actual])

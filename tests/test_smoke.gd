extends RefCounted
## The smoke stays behind the train, grows and goes away.

const STEP := 1.0 / 60.0

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	var smoke: Smoke = load("res://scenes/train/smoke.tscn").instantiate()
	root.add_child(smoke)
	smoke.set_process(false)
	smoke.is_smoking = true
	for i in 60:
		smoke.position.y += 300.0 * STEP
		smoke.advance(STEP)
	var puffs := smoke.puffs()
	_expect(puffs.size() > 5, "it makes smoke, %d puffs" % puffs.size())
	_expect(puffs.size() <= Smoke.MOST, "no more puffs than the shader reads")
	_expect(puffs[0].y < smoke.position.y - 100.0, "the old smoke stays behind, at %.0f" % puffs[0].y)
	_expect(puffs[0].z > puffs[-1].z * 1.5, "the old smoke is wider")
	_expect(puffs[0].w < puffs[-1].w, "the old smoke is thinner")
	smoke.is_smoking = false
	for i in ceili(smoke.life / STEP) + 1:
		smoke.advance(STEP)
	_expect(smoke.puffs().is_empty(), "it goes away")
	smoke.queue_free()
	return _errors


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_errors.append(what)

## Runs the headless test suites.
## Usage: godot --headless --path . --script tests/run.gd -- <name>
## Names: tiles (terrains, liquid animation and painted cells), settings (saved values),
## input (actions and key changes), controls (device in use and gamepad buttons), audio (sounds and music),
## signs (hanging signs), menus (menu, settings and pause),
## mouse (areas that the mouse can press), match (ball, carts, parry and goals),
## ai (whole matches between two AIs), ai_maps (the same in the other maps), flame (tail of the ball),
## lights (no light burns the picture), smoke (of the train),
## train (warning, and the ball against it),
## cars (what each car does, obstacles and crystals), cannon (aim, shots, parry and broken carts),
## room (the test room for development),
## weapons (sorts of trains, mortar, ballista and dragon),
## power_ups (the seven of them), maps (every map and the choice in the menu),
## gate (every change of screen), hint (the controls before the first serve),
## effects (the layer of each flash, explosion and crater), rumble (what shakes the gamepads).
## No name runs them all.
extends SceneTree

const SUITES: Dictionary[String, String] = {
	"tiles": "res://tests/test_tiles.gd",
	"settings": "res://tests/test_settings.gd",
	"input": "res://tests/test_input.gd",
	"controls": "res://tests/test_controls.gd",
	"audio": "res://tests/test_audio.gd",
	"signs": "res://tests/test_signs.gd",
	"menus": "res://tests/test_menus.gd",
	"mouse": "res://tests/test_mouse.gd",
	"match": "res://tests/test_match.gd",
	"ai": "res://tests/test_ai.gd",
	"ai_maps": "res://tests/test_ai_maps.gd",
	"lights": "res://tests/test_lights.gd",
	"smoke": "res://tests/test_smoke.gd",
	"flame": "res://tests/test_flame.gd",
	"train": "res://tests/test_train.gd",
	"cars": "res://tests/test_cars.gd",
	"cannon": "res://tests/test_cannon.gd",
	"room": "res://tests/test_room.gd",
	"weapons": "res://tests/test_weapons.gd",
	"power_ups": "res://tests/test_power_ups.gd",
	"maps": "res://tests/test_maps.gd",
	"gate": "res://tests/test_gate.gd",
	"hint": "res://tests/test_hint.gd",
	"effects": "res://tests/test_effects.gd",
	"rumble": "res://tests/test_rumble.gd",
}


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	if names.is_empty():
		names = PackedStringArray(SUITES.keys())
	var logger := ScriptErrorLogger.new()
	OS.add_logger(logger)
	# Nodes only get _ready once the tree is running.
	await process_frame
	# They would hold the serve and write in the settings of the player.
	load("res://scripts/hint/controls_hints.gd").is_off = true
	var failures := 0
	for suite_name in names:
		if suite_name not in SUITES:
			printerr("unknown suite: ", suite_name)
			failures += 1
			continue
		var errors: Array[String] = []
		logger.errors.clear()
		var suite: GDScript = load(SUITES[suite_name])
		if suite != null and suite.can_instantiate():
			errors = await suite.new().run(root)
		else:
			errors.append("the suite does not compile")
		errors.append_array(logger.errors)
		for error in errors:
			printerr(suite_name, ": ", error)
		failures += errors.size()
		print(suite_name, ": ", "ok" if errors.is_empty() else "FAILED")
	quit(1 if failures else 0)


## A script error stops a test halfway without failing it, so each one counts as a failure.
class ScriptErrorLogger extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			errors.append("script error at %s:%d: %s" % [file, line, rationale if rationale else code])

## Runs the headless test suites.
## Usage: godot --headless --path . --script tests/run.gd -- <name>
## Names: tiles (terrains, liquid animation and painted cells), settings (saved values),
## input (actions and key changes).
## No name runs them all.
extends SceneTree

const SUITES: Dictionary[String, String] = {
	"tiles": "res://tests/test_tiles.gd",
	"settings": "res://tests/test_settings.gd",
	"input": "res://tests/test_input.gd",
}


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	if names.is_empty():
		names = PackedStringArray(SUITES.keys())
	# Nodes only get _ready once the tree is running.
	await process_frame
	var failures := 0
	for suite_name in names:
		if suite_name not in SUITES:
			printerr("unknown suite: ", suite_name)
			failures += 1
			continue
		var errors: Array[String] = await load(SUITES[suite_name]).new().run(root)
		for error in errors:
			printerr(suite_name, ": ", error)
		failures += errors.size()
		print(suite_name, ": ", "ok" if errors.is_empty() else "FAILED")
	quit(1 if failures else 0)

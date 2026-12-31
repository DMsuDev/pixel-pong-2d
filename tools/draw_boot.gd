## Takes the boot picture from the gate itself, so that the game opens without a jump. It needs a window.
## Run: godot --path . --resolution 960x540 --script tools/draw_boot.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gate: Node = root.get_node("Gate")
	gate.show_shut()
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	var failed := picture.get_size() != Vector2i(960, 540) or picture.save_png("res://assets/gate/boot.png") != OK
	quit(1 if failed else 0)

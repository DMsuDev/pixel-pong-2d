## Cuts the sprite sheets into SpriteFrames, one row for each animation.
## Overwrites changes made in the editor. Run: godot --headless --path . --script tools/build_sprite_frames.gd
extends SceneTree

const CART := {
	"idle": [260, 260], "parry": [50, 60, 90, 50, 50], "hit": [50, 60], "break": [60, 60, 70, 70, 80],
	"wreck": [500], "respawn": [80, 80, 80, 60, 60],
}
const RUN: Array[int] = [70, 70, 70, 70]
const PARRY: Array[int] = [45, 45, 45, 45, 45, 45]
const EXPLOSION: Array[int] = [50, 50, 50, 50, 50, 50, 50, 50, 50, 50]
const LOOPS: Array[String] = ["idle", "wreck", "run", "full", "empty", "lit", "burnt", "broken"]
const BALL_DIRECTIONS := 32

## Sheet, size of a frame and milliseconds of each frame.
var _sheets := {
	"carts/cart_red": [Vector2i(96, 84), CART],
	"carts/cart_blue": [Vector2i(96, 84), CART],
	"train/train_engine": [Vector2i(58, 128), {"run": RUN}],
	"train/train_prize": [Vector2i(56, 100), {"full": RUN, "empty": RUN}],
	"train/train_tnt": [Vector2i(56, 100), {"idle": RUN, "lit": RUN, "burnt": RUN}],
	"train/train_armor": [Vector2i(56, 100), {"idle": RUN, "broken": RUN}],
	"train/train_cargo": [Vector2i(56, 100), {"full": RUN, "broken": RUN}],
	"effects/fx_impact": [Vector2i(56, 56), {"play": [40, 40, 40, 40, 40, 40]}],
	"effects/fx_parry": [Vector2i(80, 80), {"play": PARRY}],
	"effects/fx_explosion": [Vector2i(80, 80), {"play": EXPLOSION}],
	"effects/fx_smoke": [Vector2i(32, 40), {"play": [90, 90, 90, 90, 90, 90, 90, 90]}],
}


func _initialize() -> void:
	var directions := {}
	for i in BALL_DIRECTIONS:
		directions["dir%02d" % i] = [60, 60, 60, 60]
	_sheets["ball/ball"] = [Vector2i(80, 80), directions]
	var failed := false
	for sheet: String in _sheets:
		failed = _build("res://assets/" + sheet, _sheets[sheet][0], _sheets[sheet][1]) != OK or failed
	quit(1 if failed else 0)


func _build(path: String, size: Vector2i, animations: Dictionary) -> Error:
	var texture: Texture2D = load(path + ".png")
	if ResourceLoader.exists(path + "_n.png"):
		var lit := CanvasTexture.new()
		lit.diffuse_texture = texture
		lit.normal_texture = load(path + "_n.png")
		texture = lit
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var row := 0
	for animation: String in animations:
		var times: Array = animations[animation]
		frames.add_animation(animation)
		frames.set_animation_speed(animation, 1000.0 / times[0])
		frames.set_animation_loop(animation, animation in LOOPS or animation.begins_with("dir"))
		for i in times.size():
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2i(Vector2i(i, row) * size, size)
			frames.add_frame(animation, frame, float(times[i]) / times[0])
		row += 1
	var error := ResourceSaver.save(frames, path + ".tres")
	print(path, ": ", error_string(error))
	return error

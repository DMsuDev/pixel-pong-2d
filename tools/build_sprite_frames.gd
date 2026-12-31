## Cuts the sprite sheets into SpriteFrames, one row for each animation.
## Overwrites changes made in the editor.
## Run: godot --headless --path . --script tools/build_sprite_frames.gd -- <sheet, as train/train_signal>
## No sheet builds them all.
extends SceneTree

const CART := {
	"idle": [260, 260], "parry": [50, 60, 90, 50, 50], "hit": [50, 60], "break": [60, 60, 70, 70, 80],
	"wreck": [500], "respawn": [80, 80, 80, 60, 60],
}
const RUN: Array[int] = [70, 70, 70, 70]
const PARRY: Array[int] = [45, 45, 45, 45, 45, 45]
const EXPLOSION: Array[int] = [50, 50, 50, 50, 50, 50, 50, 50, 50, 50]
const BURST: Array[int] = [50, 50, 50, 50, 50, 50]
const CHIPS: Array[int] = [55, 55, 55, 55, 55, 55]
const STILL: Array[int] = [500]
const SPIN: Array[int] = [100, 100, 100, 100, 100, 100, 100, 100]
const CRYSTAL := {"shine": [110, 110, 110, 110, 110, 110, 110, 110], "bounce": [50, 50, 50]}
const OBSTACLE := {"idle": STILL, "cracked": STILL}
const LOOPS: Array[String] = ["idle", "wreck", "run", "full", "empty", "lit", "burnt", "broken", "warning",
		"cracked", "left", "right", "fly", "shine", "glow", "boost", "magnet", "multiball", "grow", "shield", "freeze", "mirror"]

## Sheet, size of a frame and milliseconds of each frame.
var _sheets := {
	"carts/cart_red": [Vector2i(96, 84), CART],
	"carts/cart_blue": [Vector2i(96, 84), CART],
	"carts/cart_red_small": [Vector2i(80, 70), CART],
	"carts/cart_blue_small": [Vector2i(80, 70), CART],
	"carts/cart_red_big": [Vector2i(128, 112), CART],
	"carts/cart_blue_big": [Vector2i(128, 112), CART],
	"train/train_engine": [Vector2i(58, 128), {"run": RUN}],
	"train/train_prize": [Vector2i(56, 100), {"full": RUN, "empty": RUN}],
	"train/train_tnt": [Vector2i(56, 100), {"idle": RUN, "lit": RUN, "burnt": RUN}],
	"train/train_armor": [Vector2i(56, 100), {"idle": RUN, "broken": RUN}],
	"train/train_cargo": [Vector2i(56, 100), {"full": RUN, "broken": RUN}],
	"train/train_cannon": [Vector2i(56, 100), {"idle": RUN}],
	"train/train_signal": [Vector2i(16, 24), {"idle": [500], "warning": [160, 160]}],
	"effects/fx_impact": [Vector2i(56, 56), {"play": [40, 40, 40, 40, 40, 40]}],
	"effects/fx_parry": [Vector2i(80, 80), {"play": PARRY}],
	"effects/fx_explosion": [Vector2i(80, 80), {"play": EXPLOSION}],
	"effects/fx_pickup": [Vector2i(48, 48), {"play": BURST}],
	"effects/fx_muzzle": [Vector2i(48, 48), {"play": BURST}],
	"effects/fx_splinters": [Vector2i(56, 56), {"play": CHIPS}],
	"effects/fx_rubble": [Vector2i(56, 56), {"play": CHIPS}],
	"cannon/shot": [Vector2i(16, 16), {"fly": [90, 90]}],
	"cannon/target": [Vector2i(40, 36), {"left": [120, 120, 120, 120], "right": [120, 120, 120, 120]}],
	"obstacles/crate": [Vector2i(28, 30), OBSTACLE],
	"obstacles/rock": [Vector2i(29, 25), OBSTACLE],
	"obstacles/spikes": [Vector2i(40, 31), OBSTACLE],
	"power_ups/power_ups": [Vector2i(24, 28), {"boost": SPIN, "magnet": SPIN, "multiball": SPIN, "grow": SPIN,
		"shield": SPIN, "freeze": SPIN, "mirror": SPIN}],
	"power_ups/shield_wall": [Vector2i(16, 320), {"idle": [110, 110, 110, 110]}],
	"arena/props/crystal_ice": [Vector2i(50, 44), CRYSTAL],
	"arena/props/crystal_ice_b": [Vector2i(50, 44), CRYSTAL],
	"arena/props/crystal_violet": [Vector2i(50, 44), CRYSTAL],
	"arena/props/crystal_violet_b": [Vector2i(50, 44), CRYSTAL],
	"arena/props/shroom": [Vector2i(44, 36), {"glow": [220, 220, 220, 220]}],
}


func _initialize() -> void:
	var failed := false
	var wanted := OS.get_cmdline_user_args()
	for sheet: String in _sheets:
		if not wanted.is_empty() and sheet not in wanted:
			continue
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
		frames.set_animation_loop(animation, animation in LOOPS)
		for i in times.size():
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2i(Vector2i(i, row) * size, size)
			frames.add_frame(animation, frame, float(times[i]) / times[0])
		row += 1
	var error := ResourceSaver.save(frames, path + ".tres")
	print(path, ": ", error_string(error))
	return error

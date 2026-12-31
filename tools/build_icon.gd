## Packs the drawn sizes of the icon into icon.ico and makes icon.png. 256 px is the drawing of 128 px, twice as big.
## Run: godot --headless --path . --script tools/build_icon.gd
extends SceneTree

const FOLDER := "res://assets/icon/"
## Size in the file and drawing that it comes from.
const SIZES: Dictionary[int, int] = {16: 16, 24: 24, 32: 32, 48: 48, 64: 64, 128: 128, 256: 128}


func _initialize() -> void:
	var file := FileAccess.open(FOLDER + "icon.ico", FileAccess.WRITE)
	var pictures: Array[PackedByteArray] = []
	for size in SIZES:
		var image := Image.load_from_file(FOLDER + "icon_%d.png" % SIZES[size])
		image.resize(size, size, Image.INTERPOLATE_NEAREST)
		pictures.append(image.save_png_to_buffer())
		if size == 256:
			image.save_png(FOLDER + "icon.png")
	file.store_16(0)
	file.store_16(1)
	file.store_16(SIZES.size())
	var place := 6 + 16 * SIZES.size()
	for i in SIZES.size():
		var size: int = SIZES.keys()[i]
		# 0 means 256.
		file.store_8(size % 256)
		file.store_8(size % 256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(pictures[i].size())
		file.store_32(place)
		place += pictures[i].size()
	for picture in pictures:
		file.store_buffer(picture)
	quit()

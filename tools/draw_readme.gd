## Takes the banner and the pictures of the README from the game itself, into .github/media/. It needs a window.
## Run: godot --path . --resolution 960x540 --audio-driver Dummy --script tools/draw_readme.gd -- <folder>
## The frames of the moving clip go to that folder, to be joined into .github/media/war.gif.
extends SceneTree

const MEDIA := "res://.github/media/"
## Drawn pixels of the banner for each one of the art.
const ZOOM := 2
## Physics ticks between two frames of the clip.
const STEP := 5
## Space between the sign of the banner and each cart.
const CART_GAP := 20
const FRAMES := 36

var _room: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# A key or the mouse on the window would change the pictures.
	root.gui_disable_input = true
	seed(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MEDIA))
	_banner()
	_medals()
	_cards()
	await _menu()
	_room = (load("res://scenes/dev/test_room.tscn") as PackedScene).instantiate()
	root.add_child(_room)
	await _seconds(0.5)
	_room.show_panel(false)
	await _tavern()
	await _castle()
	await _dungeon()
	await _cavern()
	await _goal()
	await _war(OS.get_cmdline_user_args()[0])
	quit()


## The title of the menu, hung from its chains between the two carts, over nothing.
func _banner() -> void:
	var picture := Image.create_empty(840, 150, false, Image.FORMAT_RGBA8)
	var board := Vector2i(420, 86)
	var link := _image("res://assets/ui/chain_link.png")
	for side: int in [-180, 180]:
		for y in range(0, 40, link.get_height() - 3):
			_paste(picture, link, Vector2i(board.x + side, y))
	var sign := _image("res://assets/ui/title_board.png")
	_paste(picture, sign, board)
	_paste(picture, _image("res://assets/ui/title_ring.png"), board + Vector2i(103, -1))
	_paste(picture, _image("res://assets/ui/title_ball.png"), board + Vector2i(103, 4))
	for cart: Array in [["red", -1], ["blue", 1]]:
		var frames: SpriteFrames = load("res://assets/carts/cart_%s.tres" % cart[0])
		var image := _rgba(frames.get_frame_texture(&"idle", 0).get_image())
		image = image.get_region(image.get_used_rect())
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		# The same gap between each cart and the sign, whatever the width of the cart.
		var away: int = sign.get_width() / 2 + CART_GAP + image.get_width() / 2
		_paste(picture, image, board + Vector2i(cart[1] * away, 2))
	picture.resize(picture.get_width() * ZOOM, picture.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	picture.save_png(ProjectSettings.globalize_path(MEDIA + "banner.png"))


## The medal of each power-up, for its table.
func _medals() -> void:
	var frames: SpriteFrames = load("res://assets/power_ups/power_ups.tres")
	for id in frames.get_animation_names():
		var medal := _rgba(frames.get_frame_texture(id, 0).get_image())
		medal.resize(medal.get_width() * ZOOM, medal.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		medal.save_png(ProjectSettings.globalize_path(MEDIA + "power_%s.png" % id))


## The sprite that stands for each map and each train, cut to its drawing.
func _cards() -> void:
	var cards := {
		"map_dungeon": ["arena/props/cell", Rect2i()],
		"map_castle": ["cannon/gun", Rect2i(0, 0, 80, 80)],
		"map_cavern": ["arena/props/crystal_violet", Rect2i(0, 0, 50, 44)],
		"train_cargo": ["train/train_cargo", Rect2i(0, 0, 56, 100)],
		"train_prize": ["train/train_prize", Rect2i(0, 0, 56, 100)],
		"train_tnt": ["train/train_tnt", Rect2i(0, 0, 56, 100)],
		"train_random": ["train/train_engine", Rect2i(0, 0, 58, 128)],
	}
	for card: String in cards:
		var art := _image("res://assets/%s.png" % cards[card][0])
		var frame: Rect2i = cards[card][1]
		if frame.has_area():
			art = art.get_region(frame)
		art = art.get_region(art.get_used_rect())
		art.resize(art.get_width() * ZOOM, art.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		art.save_png(ProjectSettings.globalize_path(MEDIA + card + ".png"))
	_tavern_card()
	_war_card()


## A barrel alone is too small next to the other maps, so it stands by the keg, both on the floor.
func _tavern_card() -> void:
	var barrel := _image("res://assets/arena/props/barrel.png")
	var keg := _image("res://assets/arena/props/keg.png")
	var picture := Image.create_empty(barrel.get_width() + keg.get_width(), barrel.get_height(), false, Image.FORMAT_RGBA8)
	picture.blend_rect(barrel, Rect2i(Vector2i.ZERO, barrel.get_size()), Vector2i.ZERO)
	var floor_place := Vector2i(barrel.get_width(), barrel.get_height() - keg.get_height())
	picture.blend_rect(keg, Rect2i(Vector2i.ZERO, keg.get_size()), floor_place)
	picture.resize(picture.get_width() * 3, picture.get_height() * 3, Image.INTERPOLATE_NEAREST)
	picture.save_png(ProjectSettings.globalize_path(MEDIA + "map_tavern.png"))


## The platform car with the dragon on it.
func _war_card() -> void:
	var car := _image("res://assets/train/train_cannon.png").get_region(Rect2i(0, 0, 56, 100))
	var dragon := _image("res://assets/cannon/dragon.png").get_region(Rect2i(0, 0, 56, 44))
	_paste(car, dragon, car.get_size() / 2)
	car = car.get_region(car.get_used_rect())
	car.resize(car.get_width() * ZOOM, car.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	car.save_png(ProjectSettings.globalize_path(MEDIA + "train_war.png"))


func _image(path: String) -> Image:
	return _rgba((load(path) as Texture2D).get_image())


func _rgba(image: Image) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	return image


func _paste(on: Image, what: Image, middle: Vector2i) -> void:
	on.blend_rect(what, Rect2i(Vector2i.ZERO, what.get_size()), middle - what.get_size() / 2)


func _menu() -> void:
	var menu: Node = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _seconds(4.0)
	await _save("menu")
	menu.free()


func _tavern() -> void:
	await _match(0, 0.22)
	_give(-1, [&"shield", &"grow"])
	_give(1, [&"boost", &"magnet"])
	await _seconds(1.5)
	_give(-1, [&"multiball"])
	await _seconds(1.6)
	await _save("tavern")


func _castle() -> void:
	await _match(2, 0.47)
	_room.side = -1
	_room.attack(&"tower")
	await _seconds(1.0)
	_room.side = 1
	_room.attack(&"tower")
	await _seconds(0.9)
	await _save("castle")


func _dungeon() -> void:
	await _match(1, 0.75)
	_room.send_train(load("res://assets/train/kinds/prize.tres"))
	await _seconds(4.2)
	await _save("dungeon")


func _cavern() -> void:
	await _match(3, 0.75)
	for place: Vector2 in [Vector2(320, 200), Vector2(620, 380), Vector2(660, 190)]:
		_room.spot = place
		_room.drop_obstacle(int(place.x) % 3)
	await _seconds(1.6)
	_room.spot = Vector2(480, 300)
	_room.show_effect(&"explosion")
	await _seconds(0.15)
	await _save("cavern")


func _goal() -> void:
	await _match(0, 0.75)
	_room.spot = Vector2(90, 290)
	_room.show_effect(&"goal")
	await _seconds(0.35)
	await _save("goal")


## The war train, as a short clip.
func _war(folder: String) -> void:
	await _match(2, 0.75)
	_room.send_train(load("res://assets/train/kinds/war.tres"))
	await _seconds(3.5)
	DirAccess.make_dir_recursive_absolute(folder)
	for i in FRAMES:
		for tick in STEP:
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("%03d.png" % i))


## A new match of two AIs in that map, at that hour, with the ball already moving.
func _match(map: int, hour: float) -> void:
	_room.show_map(map)
	_room.set_ai(-1, true)
	_room.set_ai(1, true)
	_room.day_night().is_running = false
	_room.day_night().hour = hour
	await _seconds(2.5)


func _give(side: int, powers: Array) -> void:
	_room.side = side
	for power: StringName in powers:
		_room.give_power(power)


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _save(picture: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(MEDIA + picture + ".png"))

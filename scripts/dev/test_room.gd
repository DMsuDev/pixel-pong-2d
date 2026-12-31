class_name TestRoom
extends Node
## Runs the real match and makes anything happen in it on demand. Only for development: no menu leads here.

## Something could not be done, and why.
signal said(text: String)
## There is a new match, so whatever was read from the last one is old.
signal game_loaded

@export var match_scene: PackedScene
## Weapons of the train that can also come alone.
@export var weapon_cars: Dictionary[StringName, PackedScene] = {}
@export var blasts: Dictionary[StringName, PackedScene] = {}
## Goals to win, so many that a match never ends.
@export var goals := 99

@export_group("Weapons alone")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var car_from := -200.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var car_until := 760.0

@export_group("Without goals")
## The ball turns back here, before it touches a goal.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var left_edge := 82.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var right_edge := 878.0

@export_group("Window")
@export var game_size := Vector2i(960, 540)
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var panel_width := 520

var game: Match
## Player that gets the power-ups, the attacks and the breaks.
var side := -1
var has_goals := true
var is_unbreakable := false
## Where the effects and the obstacles appear. A click moves it.
var spot := Vector2(300, 290)

var _cars: Array[WeaponCar] = []
var _ai_sides: Dictionary[int, bool] = {-1: false, 1: false}
var _red_ai: AiController


func _ready() -> void:
	MatchSetup.goals = goals
	MatchSetup.versus_ai = false
	get_window().size_changed.connect(_fit)
	show_panel(true)
	load_game()


func _exit_tree() -> void:
	MatchSetup.goals = 7
	Engine.time_scale = 1.0
	get_tree().paused = false
	var window := get_window()
	window.size_changed.disconnect(_fit)
	window.content_scale_size = game_size
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER


func _physics_process(delta: float) -> void:
	var train := _train()
	if train.is_passing:
		# Only the train that was asked for.
		train.has_calls = false
	for car: WeaponCar in _cars.duplicate():
		car.position.y += train.speed * delta
		if car.position.y > car_until:
			_cars.erase(car)
			car.queue_free()
	if not has_goals:
		for ball in game.active_balls():
			var is_leaving := ball.position.x < left_edge if ball.velocity.x < 0.0 else ball.position.x > right_edge
			if is_leaving:
				ball.deflect(ball.velocity * Vector2(-1.0, 1.0))
	if is_unbreakable:
		for team: Team in [team_of(-1), team_of(1)]:
			for cart in team.working_carts():
				# Less than one blink, so it does not look like a cart that has just come back.
				cart._safe_left = cart.safe_blink * 0.9


## Starts the match again, in the same map.
func load_game() -> void:
	if game != null:
		game.free()
	_cars.clear()
	game = match_scene.instantiate()
	# Only when its button asks for them.
	game.get_node("%ControlsHints").show_mode = ControlsHints.ShowMode.NEVER
	%Screen.add_child(game)
	_train().has_calls = false
	for tower in _towers():
		tower.time_left = INF
	_red_ai = AiController.new()
	_red_ai.team = team_of(-1)
	_red_ai.shots = game.get_node("%Shots")
	_red_ai.level = game.get_node("%Ai").level
	game.add_child(_red_ai)
	for one: int in _ai_sides:
		set_ai(one, _ai_sides[one])
	game_loaded.emit()


func show_map(index: int) -> void:
	MatchSetup.map = index
	load_game()


func day_night() -> DayNight:
	return game.get_node("%Map").get_child(0).get_node("%DayNight")


func team_of(which: int) -> Team:
	return game.get_node("%RedTeam" if which < 0 else "%BlueTeam")


## Lets the game go on for one drawn frame.
func step() -> void:
	get_tree().paused = false
	await get_tree().physics_frame
	await get_tree().process_frame
	get_tree().paused = true


func set_ai(which: int, is_on: bool) -> void:
	_ai_sides[which] = is_on
	var ai: AiController = _red_ai if which < 0 else game.get_node("%Ai")
	ai.set_physics_process(is_on)
	game.get_node("%PlayerOne" if which < 0 else "%PlayerTwo").set_physics_process(not is_on)
	team_of(which).steering = 0.0


## The cart picks it up as in the match, with its effect and its sound.
func give_power(kind: StringName) -> void:
	var carts := team_of(side).working_carts()
	if carts.is_empty():
		said.emit("That cart is broken")
	elif kind == &"multiball" and game.state != Match.State.PLAYING:
		said.emit("Serve the ball first")
	else:
		game.get_node("%Items").add_power_up(kind, carts[0].global_position, side)


func send_train(kind: TrainKind) -> void:
	var train := _train()
	if train.is_passing or train.has_calls:
		train.left.emit()
		train._wait()
	var chosen := train.cars_of(kind)
	if chosen.size() < kind.cars.size():
		said.emit("The train does not have that many cars of one type")
	train.kind = kind
	train.load_cars(chosen)
	train.time_left = train.warning_time
	train.has_calls = true


## Only against the chosen player.
func attack(weapon: StringName) -> void:
	if team_of(side).working_carts().is_empty():
		said.emit("That cart is broken")
	elif weapon == &"tower":
		var towers := _towers().filter(func(tower: Tower) -> bool: return tower.target_side == side)
		if towers.is_empty():
			said.emit("Only the castle has towers")
		else:
			towers.pick_random().time_left = 0.0
			_quiet_towers()
	else:
		var car: WeaponCar = weapon_cars[weapon].instantiate()
		car.position = Vector2(_train().position.x, car_from)
		game.add_child(car)
		game.move_child(car, _train().get_index())
		car.refill()
		car._loaded.assign([side])
		_cars.append(car)


func serve() -> void:
	_new_point(game.serve_wait)


## The ball forms and stays in the middle, to look at it.
func show_birth() -> void:
	_new_point(INF)


func set_ball_speed(speed: float) -> void:
	for ball: Ball in get_tree().get_nodes_in_group(&"balls"):
		ball.speed = speed
		if ball.is_physics_processing():
			ball.velocity = ball.velocity.normalized() * speed


func break_cart() -> void:
	var cart := team_of(side).cart
	if cart.is_working():
		cart._break()


func repair_cart() -> void:
	team_of(side).cart._break_left = 0.0


func show_effect(effect: StringName) -> void:
	if effect == &"crater":
		game.get_node("%Shots")._add_crater(spot)
	elif blasts.has(effect):
		var blast: Blast = blasts[effect].instantiate()
		blast.position = spot.round()
		game.get_node("%Effects").add_child(blast)
		blast.start(Vector2(1.0 if spot.x < game_size.x / 2.0 else -1.0, 0.0))
	else:
		game.add_effect(effect, spot.round())


func break_shield() -> void:
	if not team_of(side).use_shield(spot.y):
		said.emit("Give it a shield first")


## The place in the list of the match: crate, rock and spikes.
func drop_obstacle(index: int) -> void:
	var items: Items = game.get_node("%Items")
	var obstacle: Obstacle = items.obstacle_scenes[index].instantiate()
	obstacle.position = spot.round()
	items.add_child(obstacle)


## The controls of the chosen player, as in its first match.
func show_controls() -> void:
	game.get_node("%ControlsHints").show_hint(game.get_node("%ControlsHints").get_child(0 if side < 0 else 1))


## Takes away everything that is not the court, the carts or the main ball.
func clear() -> void:
	for car in _cars:
		car.queue_free()
	_cars.clear()
	for layer: String in ["%Items", "%Shots", "%Balls", "%Effects"]:
		for one in game.get_node(layer).get_children():
			one.queue_free()


## With the panel the window grows, so nothing covers the court.
func show_panel(is_shown: bool) -> void:
	var window := get_window()
	var wanted := game_size + Vector2i(panel_width if is_shown else 0, 0)
	var zoom := maxi(window.size.y / game_size.y, 1)
	window.content_scale_size = wanted
	if window.mode == Window.MODE_WINDOWED and not window.is_embedded():
		window.size = wanted * zoom
	_fit()


## Whole pixels when they fit, and a smaller picture when the window is too small for them.
func _fit() -> void:
	var window := get_window()
	var fits := window.size.x >= window.content_scale_size.x and window.size.y >= window.content_scale_size.y
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if fits else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func _new_point(wait: float) -> void:
	for ball in game.get_node("%Balls").get_children():
		ball.queue_free()
	game._prepare_serve(side, wait)


## A tower that has just started must not start again later on its own.
func _quiet_towers() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for tower in _towers():
		tower.time_left = INF


func _train() -> Train:
	return game.get_node("%Train")


func _towers() -> Array[Node]:
	return game.get_node("%Map").find_children("*", "Tower", true, false)


func _on_screen_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		spot = event.position
		%Panel.repeat_effect()

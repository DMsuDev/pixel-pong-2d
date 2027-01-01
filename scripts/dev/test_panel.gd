class_name TestPanel
extends Control
## Buttons of the test room. The name of each button says what it does, so a new power-up only needs a new button.

@export var room: TestRoom
## The sorts of trains, in the order of their buttons.
@export var trains: Array[TrainKind] = []
## The shakes of the gamepad, in the order of their buttons.
@export var rumbles: Array[RumbleCue] = []
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var message_time := 2.5

var _last_effect := Callable()
var _message_left := 0.0


func _ready() -> void:
	room.said.connect(_say)
	room.game_loaded.connect(_read_game)
	_wire(%Speeds, func(button: Button) -> void: Engine.time_scale = button.text.trim_prefix("x").to_float())
	_wire(%Maps, func(button: Button) -> void: room.show_map(button.get_index()))
	_wire(%Sides, func(button: Button) -> void: room.side = -1 if button.get_index() == 0 else 1)
	_wire(%Powers, func(button: Button) -> void: room.give_power(_id(button)))
	_wire(%Trains, func(button: Button) -> void: room.send_train(trains[button.get_index()]))
	_wire(%Rumbles, func(button: Button) -> void: Rumble.preview(rumbles[button.get_index()]))
	_wire(%Attacks, func(button: Button) -> void: room.attack(_id(button)))
	_wire(%Effects, func(button: Button) -> void: _show(room.show_effect.bind(_id(button))))
	_wire(%Obstacles, func(button: Button) -> void: _show(room.drop_obstacle.bind(button.get_index())))
	%Hide.toggled.connect(func(is_hidden: bool) -> void: room.show_panel(not is_hidden))
	%Pause.toggled.connect(func(is_on: bool) -> void: get_tree().paused = is_on)
	%Step.pressed.connect(room.step)
	%Hour.value_changed.connect(func(hour: float) -> void: room.day_night().hour = hour)
	%Clock.toggled.connect(func(is_on: bool) -> void: room.day_night().is_running = is_on)
	%Send.pressed.connect(_send)
	%Serve.pressed.connect(room.serve)
	%Birth.pressed.connect(room.show_birth)
	%BallSpeed.value_changed.connect(room.set_ball_speed)
	%Goals.toggled.connect(func(is_on: bool) -> void: room.has_goals = is_on)
	%Break.pressed.connect(func() -> void: room.break_cart())
	%Repair.pressed.connect(func() -> void: room.repair_cart())
	%Unbreakable.toggled.connect(func(is_on: bool) -> void: room.is_unbreakable = is_on)
	%RedAi.toggled.connect(func(is_on: bool) -> void: room.set_ai(-1, is_on))
	%BlueAi.toggled.connect(func(is_on: bool) -> void: room.set_ai(1, is_on))
	%BreakShield.pressed.connect(room.break_shield)
	%Controls.pressed.connect(room.show_controls)
	%Clear.pressed.connect(room.clear)
	%Reset.pressed.connect(room.load_game)
	var i := 0
	for place: OptionButton in %Cars.get_children():
		for type: String in TrainCar.Type.keys():
			place.add_item(type.capitalize())
		place.select(i)
		i += 1
	for button in find_children("*", "BaseButton", true, false) + find_children("*", "Slider", true, false):
		# The keys are for the players.
		button.focus_mode = Control.FOCUS_NONE
	if room.game != null:
		_read_game()


func _process(delta: float) -> void:
	# The pause menu of the match can also stop the game or let it go on.
	%Pause.set_pressed_no_signal(get_tree().paused)
	%Hour.set_value_no_signal(room.day_night().hour)
	%HourText.text = "%02d:%02d" % [int(%Hour.value * 24.0) % 24, int(%Hour.value * 1440.0) % 60]
	var ball: Ball = room.game.get_node("%Ball")
	%BallSpeed.set_value_no_signal(ball.speed)
	%SpeedText.text = str(roundi(ball.speed))
	_message_left -= delta
	if _message_left <= 0.0:
		%Message.text = "Click the court to put the last effect there"


## A click on the court shows the last effect again, there.
func repeat_effect() -> void:
	if _last_effect.is_valid():
		_last_effect.call()


func _wire(row: Control, action: Callable) -> void:
	for button: Button in row.get_children():
		button.pressed.connect(action.bind(button))


func _id(button: Button) -> StringName:
	return StringName(String(button.name).to_snake_case())


func _show(effect: Callable) -> void:
	_last_effect = effect
	effect.call()


func _send() -> void:
	var kind := TrainKind.new()
	kind.is_shuffled = false
	# From the engine to the last car, as they come out.
	for place: OptionButton in %Cars.get_children():
		kind.cars.push_front(place.selected as TrainCar.Type)
	room.send_train(kind)


func _read_game() -> void:
	room.day_night().is_running = %Clock.button_pressed
	for button: Button in %Maps.get_children():
		button.text = room.game.maps.entries[button.get_index()].title
	%Maps.get_child(maxi(MatchSetup.map, 0)).button_pressed = true


func _say(text: String) -> void:
	%Message.text = text
	_message_left = message_time

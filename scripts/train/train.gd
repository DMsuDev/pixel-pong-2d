class_name Train
extends Node2D
## Crosses the court from top to bottom, again and again, and warns before each time.

signal warned
signal left

@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var min_wait := 12.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var max_wait := 20.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var warning_time := 2.0

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var speed := 300.0
## From the last car to the front of the engine.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var length := 532.0
## Where the court ends for the train, below the screen.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var way_out := 560.0

@export_group("Cars")
## Every car the train can carry. Each trip takes as many as there are places, in any order.
@export var cars: Array[TrainCar] = []
@export var places: Array[float] = [50.0, 151.0, 252.0, 353.0]

@export_group("Effects")
@export var effect_scene: PackedScene
## Leave it empty for a train that makes no sound.
@export var warning_cue: SoundCue
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var smoke_wait := 0.12

## Without calls, the train that is passing leaves and no other one comes.
var has_calls := true
var is_passing := false
## Time until the next train enters the screen.
var time_left := 0.0

var _has_warned := false
var _smoke_left := 0.0


func _ready() -> void:
	_wait()


func _physics_process(delta: float) -> void:
	if is_passing:
		_advance(delta)
	elif has_calls:
		time_left -= delta
		if not _has_warned and time_left <= warning_time:
			_has_warned = true
			warned.emit()
			if warning_cue != null:
				Audio.play(warning_cue)
		if time_left <= 0.0:
			is_passing = true
			show()


## Puts these cars behind the engine and leaves the others at home.
func load_cars(chosen: Array[TrainCar]) -> void:
	for car in cars:
		var place := chosen.find(car)
		car.visible = place >= 0
		car.process_mode = PROCESS_MODE_INHERIT if place >= 0 else PROCESS_MODE_DISABLED
		if place >= 0:
			car.position.y = places[place]
		car.refill()
		if car is CannonCar:
			car.drift = Vector2(0.0, speed)


func _advance(delta: float) -> void:
	position.y += speed * delta
	_smoke_left -= delta
	if _smoke_left <= 0.0:
		_smoke_left = smoke_wait
		var smoke: AnimatedSprite2D = effect_scene.instantiate()
		add_sibling(smoke)
		smoke.position = position + %Chimney.position
		smoke.start(&"smoke")
	if position.y > way_out:
		left.emit()
		_wait()


func _wait() -> void:
	is_passing = false
	_has_warned = false
	time_left = randf_range(min_wait, max_wait)
	position.y = -length
	var chosen := cars.duplicate()
	chosen.shuffle()
	load_cars(chosen.slice(0, places.size()))
	hide()

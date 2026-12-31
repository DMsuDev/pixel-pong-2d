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
## Sorts of trains and how often each one comes. In each draw, one with 2 has twice the chance of one with 1, and one with 0 has none.
## Two of the same never come one after the other, unless only one is on.
@export var kinds: Dictionary[TrainKind, float] = {}
## Every car that waits at home. A train can only carry as many of each type as there are here.
@export var cars: Array[TrainCar] = []
@export var places: Array[float] = [50.0, 151.0, 252.0, 353.0]

@export_group("Effects")
## Leave it empty for a train that makes no sound.
@export var warning_cue: SoundCue

## Without calls, the train that is passing leaves and no other one comes.
var has_calls := true
var is_passing := false
## Time until the next train enters the screen.
var time_left := 0.0

## The one that is coming or passing.
var kind: TrainKind

var _has_warned := false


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
	var armed := chosen.filter(func(car: TrainCar) -> bool: return car is WeaponCar)
	var side := 1 if randf() < 0.5 else -1
	for car: WeaponCar in armed:
		car.first_side = side if armed.size() > 1 else 0
		side = -side


## Takes from home the cars that a train needs.
func cars_of(wanted: TrainKind) -> Array[TrainCar]:
	var home := cars.duplicate()
	home.shuffle()
	var found: Dictionary[int, TrainCar] = {}
	# The exact types choose first, so a random car never takes one that another place needs.
	var turns := range(wanted.cars.size())
	turns.sort_custom(func(a: int, b: int) -> bool: return wanted.cars[a] < wanted.cars[b])
	for place: int in turns:
		var type := wanted.cars[place]
		if type == TrainCar.Type.ANY_CAR and not home.is_empty():
			# Every type has the same chance, even if there are more cars of one of them.
			var types: Dictionary[TrainCar.Type, bool] = {}
			for car in home:
				types[car.type] = true
			type = types.keys().pick_random()
		var index := home.find_custom(func(car: TrainCar) -> bool:
			return car is WeaponCar if type == TrainCar.Type.ANY_WEAPON else car.type == type)
		if index < 0:
			push_warning("The train has no car of type %s left" % TrainCar.Type.find_key(type))
			continue
		found[place] = home.pop_at(index)
	var chosen: Array[TrainCar] = []
	for place in wanted.cars.size():
		if found.has(place):
			chosen.append(found[place])
	if wanted.is_shuffled:
		chosen.shuffle()
	return chosen


func _choose_kind() -> TrainKind:
	var is_first := kind == null
	var possible := kinds.keys().filter(func(one: TrainKind) -> bool: return kinds[one] > 0.0)
	var options := possible.filter(func(one: TrainKind) -> bool: return one != kind and not (is_first and one.has_weapons))
	if options.is_empty():
		# Only one sort is on, so it repeats.
		options = kinds.keys() if possible.is_empty() else possible
	var luck: float = randf() * options.reduce(func(sum: float, one: TrainKind) -> float: return sum + kinds[one], 0.0)
	for one: TrainKind in options:
		luck -= kinds[one]
		if luck <= 0.0:
			return one
	return options[-1]


func _advance(delta: float) -> void:
	position.y += speed * delta
	%Smoke.is_smoking = true
	if position.y > way_out:
		left.emit()
		_wait()


func _wait() -> void:
	is_passing = false
	%Smoke.is_smoking = false
	_has_warned = false
	time_left = randf_range(min_wait, max_wait)
	position.y = -length
	kind = _choose_kind()
	load_cars(cars_of(kind).slice(0, places.size()))
	hide()

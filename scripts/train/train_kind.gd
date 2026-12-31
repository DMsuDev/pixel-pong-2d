class_name TrainKind
extends Resource
## One sort of train: what it carries. The train itself says how often each one comes.

## Four cars, from the last one to the engine.
@export var cars: Array[TrainCar.Type] = []
## The cars change places in each trip.
@export var is_shuffled := true
## It carries weapons, or it could. The first train of a match is never one of these.
@export var has_weapons := false

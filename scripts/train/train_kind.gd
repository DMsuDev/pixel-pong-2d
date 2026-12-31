class_name TrainKind
extends Resource
## One sort of train: what it carries, and how often it comes.

## Four cars, from the last one to the engine.
@export var cars: Array[TrainCar.Type] = []
## The cars change places in each trip.
@export var is_shuffled := true
## A train with 2 comes twice as often as one with 1.
@export_range(0.0, 5.0, 0.1) var weight := 1.0
## The first train of a match never carries weapons.
@export var is_war := false

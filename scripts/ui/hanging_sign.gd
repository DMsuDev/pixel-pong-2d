@tool
class_name HangingSign
extends Node2D
## A sign on two chains. Its place in the editor is where it comes to rest. The origin is the middle of its top edge.

@export var size := Vector2(280, 38)
## Distance from the middle to each chain. 0 leaves the sign without chains.
@export var chain_spread := 100.0

var rest := Vector2.ZERO
## Exact place in the simulation. The node itself only stops on whole pixels.
var at := Vector2.ZERO
var velocity := Vector2.ZERO
var tilt := 0.0
var tilt_velocity := 0.0
## Hidden behind the sign above, waiting for its turn to fall.
var folded := false
var is_cut := false
var is_taut := false


func reset(place: Vector2) -> void:
	at = place
	velocity = Vector2.ZERO
	tilt = 0.0
	tilt_velocity = 0.0
	folded = false
	is_cut = false
	is_taut = false
	show_motion()


## Tilts by moving columns up and down, so that the pixels stay on the grid.
func show_motion() -> void:
	transform = Transform2D(Vector2(1.0, tilt), Vector2.DOWN, at.round())

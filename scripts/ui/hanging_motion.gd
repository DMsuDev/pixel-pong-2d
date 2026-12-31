class_name HangingMotion
extends Resource
## How the hanging signs move. Every menu shares the same file.

@export_group("Chains")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s²") var gravity := 2600.0
@export var stiffness := 2500.0
@export var damping := 34.0
## Longest that a chain gets when a sign pulls it.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var max_stretch := 7.0
## Fastest that a sign bounces up.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var max_rebound := 220.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var hoist_speed := 1500.0

@export_group("Sway")
@export var sway_speed := 3.7
@export var sway_damping := 2.4
@export var wind := 22.0

@export_group("Tilt")
@export var tilt_speed := 13.0
@export var tilt_damping := 2.6
## Pixels that a sign goes down for each pixel of width.
@export_range(0.0, 0.2, 0.005) var max_tilt := 0.06

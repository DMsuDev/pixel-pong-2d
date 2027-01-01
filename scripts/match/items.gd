class_name Items
extends Node2D
## Everything the train leaves in the court: obstacles, power-ups and explosions.

signal balls_wanted

@export var train: Train
@export var left_team: Team
@export var right_team: Team
@export var camera: ShakeCamera
@export var effects: Effects

@export_group("Obstacles")
@export var obstacle_scenes: Array[PackedScene] = []
@export var most_obstacles := 6
## Distance from the track. This strip is free of rails, mirror rails included.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var nearest := 70.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var farthest := 160.0
## Free space that a new obstacle needs around it.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var clearance := 52.0

@export_group("Power-ups")
@export var power_up_scene: PackedScene
@export var power_ups_per_prize := 2
@export var kinds: Array[PowerKind] = []
@export var pickup_cue: SoundCue

@export_group("Explosion")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var blast_reach := 170.0
@export_range(0.0, 1.0, 0.05) var blast_gain := 0.15
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var blast_shake := 7.0
@export var blast_cue: SoundCue
@export var blast_rumble: RumbleCue

const TRIES := 12


func _ready() -> void:
	for car in train.cars:
		if car is PrizeCar:
			car.opened.connect(scatter)
		elif car is TntCar:
			car.exploded.connect(explode)
		elif car is CargoCar:
			car.dropped.connect(drop)


func scatter(at: Vector2, side: int) -> void:
	var bag := kinds.duplicate()
	# It would do nothing where the second cart is always there.
	if (left_team if side < 0 else right_team).always_mirror:
		bag.erase(kind_of(&"mirror"))
	bag.shuffle()
	for kind: PowerKind in bag.slice(0, power_ups_per_prize):
		add_power_up(kind.id, at, side)


## Null for a name that is not in the list.
func kind_of(id: StringName) -> PowerKind:
	for kind in kinds:
		if kind.id == id:
			return kind
	return null


func add_power_up(id: StringName, at: Vector2, side: int) -> PowerUp:
	var power_up: PowerUp = power_up_scene.instantiate()
	power_up.kind = kind_of(id)
	power_up.position = at
	power_up.throw(side)
	power_up.taken.connect(_on_taken)
	# The ball hits the train inside the physics step.
	add_child.call_deferred(power_up)
	return power_up


func drop(at: Vector2) -> void:
	if get_tree().get_node_count_in_group(&"obstacles") >= most_obstacles:
		return
	for i in TRIES:
		var side := 1.0 if randf() < 0.5 else -1.0
		var place := Vector2(at.x + side * randf_range(nearest, farthest), at.y).round()
		if _is_free(place):
			var obstacle: Obstacle = obstacle_scenes.pick_random().instantiate()
			obstacle.position = place
			add_child(obstacle)
			return


func explode(at: Vector2) -> void:
	effects.play(&"explosion", at)
	camera.shake(blast_shake)
	Audio.play(blast_cue)
	Rumble.play(blast_rumble, 0)
	for ball: Ball in get_tree().get_nodes_in_group(&"balls"):
		if ball.is_physics_processing() and ball.global_position.distance_to(at) < blast_reach:
			ball.deflect(ball.global_position - at)
			ball.gain(blast_gain)
	for obstacle: Obstacle in get_tree().get_nodes_in_group(&"obstacles"):
		if obstacle.global_position.distance_to(at) < blast_reach:
			obstacle.break_apart()


func _is_free(place: Vector2) -> bool:
	for solid: Node2D in get_tree().get_nodes_in_group(&"obstacles") + get_tree().get_nodes_in_group(&"crystals"):
		if solid.global_position.distance_to(place) < clearance:
			return false
	return true


func _on_taken(power_up: PowerUp, cart: Cart) -> void:
	effects.play(&"pickup", power_up.position)
	Audio.play(pickup_cue)
	var team := left_team if cart.side < 0 else right_team
	var rival := right_team if cart.side < 0 else left_team
	match power_up.kind.target:
		PowerKind.Target.BALLS:
			balls_wanted.emit()
		PowerKind.Target.RIVAL:
			rival.start_power(power_up.kind)
		_:
			team.start_power(power_up.kind)

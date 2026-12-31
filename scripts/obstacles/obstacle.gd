class_name Obstacle
extends StaticBody2D
## Something that the train leaves in the court. It falls, gets in the way and breaks.

@export var hits := 2
## A cannon ball this close to the middle hits it.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var shot_reach := 18.0

@export_group("Fall")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var fall_height := 60.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fall_time := 0.35

@export_group("Effects")
@export var effect_scene: PackedScene
@export var break_effect := &"splinters"
@export var land_effect := &"dust"
## Distance from the center to the floor, where the dust comes out.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var foot := 12.0
@export var land_cue: SoundCue
@export var hit_cue: SoundCue
@export var break_cue: SoundCue

const BALLS := 1 << 4

var _is_on_the_floor := false


func _ready() -> void:
	%Shape.disabled = true
	%Sprite.position.y = -fall_height
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(%Sprite, "position:y", 0.0, fall_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# The shadow grows with the fall, so the place is known before the hit.
	tween.parallel().tween_property(%Shadow, "frame", %Shadow.hframes - 1, fall_time)
	tween.tween_callback(_land)


func _physics_process(_delta: float) -> void:
	# It lets a ball that is under it leave before it blocks the way.
	if _is_on_the_floor and not _is_over_ball():
		%Shape.disabled = false
		set_physics_process(false)


func take_ball(_ball: Ball) -> void:
	hits -= 1
	if hits <= 0:
		break_apart()
		return
	%Sprite.play(&"cracked")
	%Glint.play(&"cracked")
	Audio.play(hit_cue)


## Whether a cannon ball hits it here. One that is still falling does not count.
func stops(at: Vector2, radius: float) -> bool:
	return _is_on_the_floor and not is_queued_for_deletion() and global_position.distance_to(at) < shot_reach + radius


func break_apart() -> void:
	_add_effect(break_effect, global_position)
	Audio.play(break_cue)
	queue_free()


func _land() -> void:
	_is_on_the_floor = true
	_add_effect(land_effect, global_position + Vector2(0.0, foot))
	Audio.play(land_cue)


func _add_effect(effect_name: StringName, at: Vector2) -> void:
	var effect: AnimatedSprite2D = effect_scene.instantiate()
	add_sibling(effect)
	effect.global_position = at
	effect.start(effect_name)


func _is_over_ball() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = %Shape.shape
	query.transform = %Shape.global_transform
	query.collision_mask = BALLS
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

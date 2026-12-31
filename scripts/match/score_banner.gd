class_name ScoreBanner
extends Node2D
## Banner of one player. It drops and springs back with each goal.

@export_custom(PROPERTY_HINT_NONE, "suffix:px") var drop := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var spring_time := 0.5


func show_score(score: int) -> void:
	%Number.text = str(score)


func celebrate() -> void:
	%Cloth.position.y = drop
	create_tween().tween_property(%Cloth, "position:y", 0.0, spring_time) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

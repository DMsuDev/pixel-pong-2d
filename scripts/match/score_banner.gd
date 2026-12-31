class_name ScoreBanner
extends Node2D
## Banner of one player. It drops and springs back with each goal.

@export_custom(PROPERTY_HINT_NONE, "suffix:px") var drop := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var spring_time := 0.5

@export_group("Number")
## Multiples of 8, the size of the font, so that its pixels stay whole.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var one_digit_size := 40
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var two_digit_size := 32


func show_score(score: int) -> void:
	%Number.text = str(score)
	%Number.add_theme_font_size_override(&"font_size", one_digit_size if score < 10 else two_digit_size)


func celebrate() -> void:
	%Cloth.position.y = drop
	create_tween().tween_property(%Cloth, "position:y", 0.0, spring_time) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

extends CanvasLayer
## Says who won and offers another match.

signal rematch

@export_file("*.tscn") var menu_scene: String
## Time to enjoy the last goal before the sign falls.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait := 0.9
@export var winner_texts: Array[String] = ["Red wins", "Blue wins"]
@export var winner_colors: Array[Color] = [Color("e8664c"), Color("58a8d8")]


func _ready() -> void:
	%Shade.hide()
	%Rematch.pressed.connect(_leave.bind(rematch.emit))
	%MainMenu.pressed.connect(_leave.bind(func() -> void: get_tree().change_scene_to_file(menu_scene)))


func announce(winner: int, score: Array[int]) -> void:
	%Winner.text = winner_texts[winner]
	%Winner.add_theme_color_override("font_color", winner_colors[winner])
	%FinalScore.text = "%d - %d" % score
	await get_tree().create_timer(wait).timeout
	%Shade.show()
	%Menu.open(true)


func _leave(then: Callable) -> void:
	%Menu.close()
	await %Menu.hoisted
	then.call()

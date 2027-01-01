extends CanvasLayer
## Says who won and offers another match.

@export_file("*.tscn") var menu_scene: String
## Speed of the gate for another match and for the menu.
@export_range(0.5, 2.0, 0.05) var rematch_haste := 1.5
@export_range(0.5, 2.0, 0.05) var leave_haste := 0.8
## Time to enjoy the last goal before the sign falls.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait := 0.9
@export var winner_text := "%s wins"
## The left player and the right one, as in the score.
@export var players: Array[PlayerProfile] = []


func _ready() -> void:
	%Shade.hide()
	%Rematch.pressed.connect(_play_again)
	%MainMenu.pressed.connect(_leave)


func announce(winner: int, score: Array[int]) -> void:
	%Winner.text = winner_text % players[winner].title
	%Winner.add_theme_color_override("font_color", players[winner].color)
	%FinalScore.text = "%d - %d" % score
	await get_tree().create_timer(wait).timeout
	%Shade.show()
	%Menu.open(true)


## The scene that is open starts again, also when it is the test room.
func _play_again() -> void:
	%Menu.close()
	Gate.go_to(get_tree().current_scene.scene_file_path, "Rematch", "First to %d" % MatchSetup.goals, rematch_haste)


func _leave() -> void:
	%Menu.close()
	Gate.go_to(menu_scene, "", "", leave_haste)

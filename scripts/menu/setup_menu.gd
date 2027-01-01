class_name SetupMenu
extends HangingMenu
## Choices before a match. The difficulty sign is only in the scene against the AI.

signal started
signal cancelled
## The player looks at another map.
signal map_changed(map: int)

@export var versus_ai := false
## The maps that the sign offers, and after them a random one.
@export var maps: MapList
@export var random_title := "Random"


func _ready() -> void:
	super()
	_current = %Play
	%Map.options = maps.titles() + PackedStringArray([random_title])
	%Goals.index = maxi(%Goals.options.find(str(MatchSetup.goals)), 0)
	%Map.index = MatchSetup.map if MatchSetup.map != MatchSetup.RANDOM_MAP else %Map.options.size() - 1
	if versus_ai:
		%Difficulty.index = MatchSetup.difficulty
	%Map.changed.connect(func() -> void: map_changed.emit(chosen_map()))
	%Play.pressed.connect(_start)
	%Back.pressed.connect(_cancel)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.HANGING and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()


## Place in the list of maps of the match, or RANDOM_MAP, which is always the last sign.
func chosen_map() -> int:
	return %Map.index if %Map.index < %Map.options.size() - 1 else MatchSetup.RANDOM_MAP


func map_name() -> String:
	return %Map.value()


func _start() -> void:
	MatchSetup.versus_ai = versus_ai
	MatchSetup.goals = int(%Goals.value())
	MatchSetup.map = chosen_map()
	if versus_ai:
		MatchSetup.difficulty = %Difficulty.index
	await close_with_a_crash()
	started.emit()


func _cancel() -> void:
	_current = %Play
	close()
	await hoisted
	cancelled.emit()

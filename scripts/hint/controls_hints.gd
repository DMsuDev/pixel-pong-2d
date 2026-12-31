class_name ControlsHints
extends Node2D
## Shows the players their controls before the first serve, and remembers who has already seen them.

enum ShowMode { NEVER, FIRST_TIME, ALWAYS }

## First time also follows the choice of the player in the settings. Never wins over everything, for recordings.
@export var show_mode := ShowMode.FIRST_TIME
## The first ball waits until the controls are gone.
@export var holds_serve := true
## Cart of each hint, in the order of the children.
@export var carts: Array[Cart] = []
@export_group("Times")
## They leave after this time, even if the player has not tried them all.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var time_limit := 6.0
## Time to see the last key light up.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var learned_time := 0.4

## No hints in the whole game: for the tests, and for recordings with -- --no-hints.
static var is_off := "--no-hints" in OS.get_cmdline_user_args()

## Time left of each hint that is on the screen.
var _left: Dictionary[PlayerHint, float] = {}


func _ready() -> void:
	for hint: PlayerHint in get_children():
		hint.cart = carts[hint.get_index()]
		hint.learned.connect(func() -> void: _left[hint] = minf(_left[hint], learned_time))


func _physics_process(delta: float) -> void:
	# Nobody can read them behind the gate.
	if Gate.is_busy:
		return
	for hint: PlayerHint in _left.keys():
		_left[hint] -= delta
		if _left[hint] <= 0.0:
			_left.erase(hint)
			hint.close()
			_remember(hint)


## For the match: only the people who play and need them.
func open(versus_ai: bool) -> void:
	for hint: PlayerHint in get_children():
		if not (versus_ai and hint == %BlueHint) and _is_wanted(hint):
			show_hint(hint)


func show_hint(hint: PlayerHint) -> void:
	_left[hint] = time_limit
	hint.open()


func is_holding() -> bool:
	return holds_serve and not _left.is_empty()


func _is_wanted(hint: PlayerHint) -> bool:
	if is_off or show_mode == ShowMode.NEVER:
		return false
	return (show_mode == ShowMode.ALWAYS or Settings.current.always_show_controls
			or not Settings.current.get("%s_knows_controls" % hint.player))


func _remember(hint: PlayerHint) -> void:
	var known := "%s_knows_controls" % hint.player
	if not is_off and not Settings.current.get(known):
		Settings.current.set(known, true)
		Settings.save()

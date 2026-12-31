class_name HangingMenu
extends HangingRig
## A rig with signs to choose from. It answers at once, also while the signs still fall.

@export var move_cue: SoundCue
@export var confirm_cue: SoundCue

@export_group("Crash")
@export var crash_cue: SoundCue
## Push that the ball gives to the chosen sign.
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var hit_push := 90.0
## Time between one falling sign and the next.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var cut_time := 0.05
## Time to see the signs fall before the rest goes up.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fall_time := 0.18

var buttons: Array[HangingButton] = []

var _current: HangingButton


func _ready() -> void:
	super()
	buttons.assign(signs.filter(func(hanging: HangingSign) -> bool: return hanging is HangingButton))
	for button in buttons:
		button.get_node("%Button").focus_entered.connect(_on_focused.bind(button))
		button.pressed.connect(_on_pressed.bind(button))
		button.set_active(false)
	_link_buttons()
	_current = buttons[0]


func _input(event: InputEvent) -> void:
	if state != State.HANGING or is_unfolded() or not event.is_pressed():
		return
	if event is InputEventMouseButton:
		# The player clicked on what was there before, not on the sign that settles under the mouse.
		settle()
		get_viewport().set_input_as_handled()
	elif event.is_action_type():
		settle()


func open(fold: bool) -> void:
	drop(fold)
	for button in buttons:
		button.set_active(true)
	%Ember.place_at(_current)
	_current.get_node("%Button").grab_focus()


func close() -> void:
	_deactivate()
	hoist()


## The ball hits the chosen sign, the ones below come loose and then the rest goes up.
## Returns when it starts to go up, so that the next signs can already fall.
func close_with_a_crash() -> void:
	_deactivate()
	await %Ember.strike()
	_play(crash_cue)
	nudge(_current, 2.0)
	_current.velocity.x += hit_push
	var chosen := signs.find(_current)
	for i in range(signs.size() - 1, chosen, -1):
		cut(i)
		await get_tree().create_timer(cut_time).timeout
	await get_tree().create_timer(fall_time).timeout
	hoist()


## Godot only looks for neighbors among controls of the same parent, and each sign is a Node2D.
func _link_buttons() -> void:
	for i in buttons.size():
		var button: Button = buttons[i].get_node("%Button")
		var next: Button = buttons[(i + 1) % buttons.size()].get_node("%Button")
		button.focus_neighbor_bottom = button.get_path_to(next)
		button.focus_next = button.focus_neighbor_bottom
		next.focus_neighbor_top = next.get_path_to(button)
		next.focus_previous = next.focus_neighbor_top


func _deactivate() -> void:
	for button in buttons:
		button.set_active(false)


func _on_focused(button: HangingButton) -> void:
	if button == _current:
		return
	_current = button
	%Ember.jump_to(button)
	nudge(button)
	_play(move_cue, 1.0 + buttons.find(button) * 0.05)


func _on_pressed(button: HangingButton) -> void:
	_current = button
	nudge(button, 2.0)
	_play(confirm_cue)

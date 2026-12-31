class_name PlayerHint
extends Node2D
## The controls of one player around its cart, each one on the side where it acts.

## Every control has been tried.
signal learned

## Start of the names of the actions: p1 or p2.
@export var player := "p1"
## Number of the gamepad of this player in the Input Map.
@export var gamepad := 0
@export_group("Place")
## From the cart to the key of the parry, toward the court.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var front_distance := 56.0
@export_group("Times")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fade_time := 0.3

var is_open := false
## Cart that it goes with.
var cart: Cart:
	set(value):
		cart = value
		%Spark.position.x = absf(%Spark.position.x) * -cart.side

var _on_gamepad := false
var _keys: Array[ControlKey] = []


func _ready() -> void:
	hide()
	_keys.assign(find_children("*", "ControlKey", true, false))
	for key in _keys:
		key.action = StringName("%s_%s" % [player, key.control])


func _process(_delta: float) -> void:
	position = cart.position.round()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	for key in _keys:
		if event.is_action_pressed(key.action):
			_use_gamepad(event is InputEventJoypadButton or event is InputEventJoypadMotion)
			key.is_tried = true
	if _keys.all(func(key: ControlKey) -> bool: return key.is_tried):
		learned.emit()


func _notification(what: int) -> void:
	# The pause menu leads to the settings, where the keys can change.
	if what == NOTIFICATION_UNPAUSED and is_open:
		_use_gamepad(_on_gamepad)


func open() -> void:
	for key in _keys:
		key.is_tried = false
	_use_gamepad(gamepad in Input.get_connected_joypads())
	modulate.a = 1.0
	is_open = true
	show()


func close() -> void:
	is_open = false
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(func() -> void: visible = is_open)


func _use_gamepad(is_used: bool) -> void:
	_on_gamepad = is_used
	for key in _keys:
		key.refresh(is_used)
	%Front.position.x = -cart.side * (front_distance + %Parry.extra_width())
	# A wide key takes its place, and the mirror cart may be next to it.
	%Spark.visible = %Parry.extra_width() == 0.0

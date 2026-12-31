@tool
class_name Arena
extends Node2D
## Shared root of every map. The tiles are painted in the scene, never from code.

enum Rails { ONE, TWO }
## Moments when a match can start. The day cycle of the map says the hour of each one.
enum Start { DAWN, DAY, SUNSET, NIGHT }

## Rails of each player. The second one carries a cart that moves opposite to the first.
@export var rails := Rails.ONE:
	set(value):
		rails = value
		if is_node_ready():
			_update_rails()
## Moment of the day when a match starts here. The editor shows its light.
@export var starts_at := Start.SUNSET:
	set(value):
		starts_at = value
		if is_node_ready() and Engine.is_editor_hint():
			%DayNight.hour = first_hour()


@export_group("Second rail")
## Time that a rail needs to be laid or to fall apart.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var rail_time := 0.6
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var center := 480.0

## For each side: whether the rail is wanted, how much of it is there and what moves it.
var _is_laid: Dictionary[int, bool] = {-1: false, 1: false}
var _laid: Dictionary[int, float] = {-1: 0.0, 1: 0.0}
var _laying: Dictionary[int, Tween] = {}


func _ready() -> void:
	_update_rails()


## The time goes by from the moment that the map chooses.
func start_clock() -> void:
	%DayNight.hour = first_hour()
	%DayNight.is_running = true


func first_hour() -> float:
	return %DayNight.cycle.start_hours[starts_at]


## Moves the chains of the second rails. Each number is how far down that player has pulled.
func pull_chains(left: float, right: float) -> void:
	(%Chains.material as ShaderMaterial).set_shader_parameter(&"pulled", Vector2(left, right))


## Lays or takes away the second rail of a player, piece by piece from the height of its cart.
func show_rail(side: int, is_shown: bool, from: float) -> void:
	if _is_laid[side] == is_shown:
		return
	_is_laid[side] = is_shown
	if is_shown:
		_set_rail(&"torn", side, 0.0)
		_set_rail(&"middle", side, from)
	if _laying.has(side):
		_laying[side].kill()
	_laying[side] = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_laying[side].tween_method(_lay_rail.bind(side), _laid[side], 1.0 if is_shown else 0.0, rail_time)


## The next time that this rail goes away, it starts where the cannon ball hit.
func tear_rail(at: Vector2) -> void:
	var side := -1 if at.x < center else 1
	_set_rail(&"torn", side, 1.0)
	_set_rail(&"middle", side, at.y)


func has_rail(side: int) -> bool:
	return _is_laid[side]


func _update_rails() -> void:
	var is_shown := rails == Rails.TWO
	for side: int in [-1, 1]:
		_is_laid[side] = is_shown
		_set_rail(&"torn", side, 0.0)
		_lay_rail(1.0 if is_shown else 0.0, side)


func _lay_rail(share: float, side: int) -> void:
	_laid[side] = share
	_set_rail(&"laid", side, share)
	%MirrorRails.visible = _laid.values().any(func(part: float) -> bool: return part > 0.0)


## Both layers of the rail share the numbers of the player on each side.
func _set_rail(what: StringName, side: int, value: float) -> void:
	for layer: TileMapLayer in %MirrorRails.get_children():
		var laying := layer.material as ShaderMaterial
		var both: Vector2 = laying.get_shader_parameter(what) if laying.get_shader_parameter(what) != null else Vector2.ZERO
		both[0 if side < 0 else 1] = value
		laying.set_shader_parameter(what, both)

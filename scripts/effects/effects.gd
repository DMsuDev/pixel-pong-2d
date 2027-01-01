class_name Effects
extends Node2D
## Creates every flash, explosion and crater, each one in its layer. It goes before the balls in the tree.

## Plays the short animations.
@export var effect_scene: PackedScene
@export var crater_scene: PackedScene
@export var blasts: Dictionary[StringName, PackedScene] = {}
## Effects over the train and the carts that never hide the ball. The others go over everything.
@export var under_the_ball: Array[StringName] = [&"explosion", &"pickup", &"dust", &"splinters", &"rubble"]


func play(effect: StringName, at: Vector2) -> void:
	var sprite: AnimatedSprite2D = effect_scene.instantiate()
	if not sprite.effects.has(effect):
		push_error("Effects: there is no effect '%s'" % effect)
		sprite.free()
		return
	_put(sprite, %Middle if effect in under_the_ball else %Top, at)
	sprite.start(effect)


## The way is where it opens to, for an explosion against a wall.
func blast(kind: StringName, at: Vector2, way := Vector2.RIGHT) -> void:
	if not blasts.has(kind):
		push_error("Effects: there is no blast '%s'" % kind)
		return
	var explosion: Blast = blasts[kind].instantiate()
	_put(explosion, %Top, at)
	explosion.start(way)


func add_crater(at: Vector2) -> void:
	_put(crater_scene.instantiate(), %Floor, at)


func clear() -> void:
	for layer in get_children():
		for one in layer.get_children():
			one.queue_free()


func _put(one: Node2D, layer: Node2D, at: Vector2) -> void:
	one.position = at.round()
	layer.add_child(one)

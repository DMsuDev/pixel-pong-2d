class_name PowerUp
extends Area2D
## Slides to one side of the court. The first cart that touches it keeps it.

signal taken(power_up: PowerUp, cart: Cart)

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var speed := 120.0
@export_range(0.0, 80.0, 1.0, "radians_as_degrees") var widest_angle := deg_to_rad(40.0)

@export_group("Court")
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var top := 140.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var bottom := 440.0
## It is lost when it leaves this part of the screen.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var left := 50.0
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var right := 910.0

var kind: PowerKind
var velocity := Vector2.ZERO


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	%Sprite.play(kind.id)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	if (position.y < top and velocity.y < 0.0) or (position.y > bottom and velocity.y > 0.0):
		velocity.y *= -1.0
	if position.x < left or position.x > right:
		queue_free()


func throw(side: int) -> void:
	velocity = Vector2.from_angle(randf_range(-widest_angle, widest_angle)) * Vector2(side, 1.0) * speed


func _on_body_entered(body: Node2D) -> void:
	if body is Cart and not is_queued_for_deletion():
		taken.emit(self, body)
		queue_free()

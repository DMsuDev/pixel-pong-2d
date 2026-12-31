class_name DragonCar
extends WeaponCar
## Two dragon heads. Each one marks a stretch of rail and sets it on fire.

@export_group("Fire")
@export var fire_scene: PackedScene

@export_group("Sounds")
@export var aim_cue: SoundCue
@export var fire_cue: SoundCue


func refill() -> void:
	super()
	%LeftGun.play(&"idle")
	%RightGun.play(&"idle")


func _attack(side: int, _drift: Vector2) -> bool:
	var shots := _referee()
	if shots == null or not shots.claim(side):
		return false
	var gun: AnimatedSprite2D = %LeftGun if side < 0 else %RightGun
	var fire := shots.add_fire(fire_scene, shots.team_of(side).working_carts().pick_random())
	fire.source = gun.get_node("Mouth")
	fire.lit.connect(func() -> void:
		gun.play(&"fire")
		Audio.play(fire_cue))
	fire.spread_out.connect(gun.play.bind(&"idle"))
	gun.play(&"load")
	Audio.play(aim_cue)
	return true

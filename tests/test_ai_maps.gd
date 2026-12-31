extends "res://tests/test_ai.gd"
## Matches in the dungeon, the castle and the cavern also end, and no ball gets stuck.


func _play() -> void:
	games = [Vector3i(1, 1, 1), Vector3i(1, 1, 2), Vector3i(1, 1, 3)]
	await super()

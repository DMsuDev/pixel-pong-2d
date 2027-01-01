class_name MapList
extends Resource
## The maps of the game. The menu, the match and the test room share the same list.

## In the order of the menu.
@export var entries: Array[MapInfo] = []


func titles() -> PackedStringArray:
	var all := PackedStringArray()
	for entry in entries:
		all.append(entry.title)
	return all


## Null for the default gate, also with RANDOM_MAP.
func gate_of(map: int) -> PackedScene:
	return entries[map].gate if _has(map) else null


## Null for a map without music.
func music_of(map: int) -> AudioStream:
	return entries[map].music if _has(map) else null


func _has(map: int) -> bool:
	return map >= 0 and map < entries.size()

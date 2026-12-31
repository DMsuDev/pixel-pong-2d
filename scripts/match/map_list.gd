class_name MapList
extends Resource
## Maps of the game with the gate that leads to each one and its music. The menu and the match share the same list.

## In the same order as in the menu.
@export var scenes: Array[PackedScene] = []
## Gate of each map, in the same order. Empty for the default gate.
@export var gates: Array[PackedScene] = []
## Music of each map, in the same order. Empty for a match without music.
@export var music: Array[AudioStream] = []


## Null for the default gate, also with RANDOM_MAP.
func gate_of(map: int) -> PackedScene:
	return gates[map] if map >= 0 and map < gates.size() else null


## Null for a map without music.
func music_of(map: int) -> AudioStream:
	return music[map] if map >= 0 and map < music.size() else null

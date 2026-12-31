class_name MapList
extends Resource
## Maps of the game and the gate that leads to each one. The menu and the match share the same list.

## In the same order as in the menu.
@export var scenes: Array[PackedScene] = []
## Gate of each map, in the same order. Empty for the default gate.
@export var gates: Array[PackedScene] = []


## Null for the default gate, also with RANDOM_MAP.
func gate_of(map: int) -> PackedScene:
	return gates[map] if map >= 0 and map < gates.size() else null

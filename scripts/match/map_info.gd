class_name MapInfo
extends Resource
## One map of the game: its name, its scene, the gate that leads to it and its music.

@export var title := ""
@export var scene: PackedScene
## Empty for the default gate.
@export var gate: PackedScene
## Empty for a match without music.
@export var music: AudioStream

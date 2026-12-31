class_name SoundCue
extends Resource
## One sound of the game. Use an AudioStreamRandomizer as the stream for variants or random pitch.

@export var stream: AudioStream
@export_enum("SFX", "UI") var bus: String = "SFX"
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db := 0.0
## Copies that can play at once. One more restarts the oldest copy.
@export_range(1, 16) var max_instances: int = 4
## How much the music goes down while it starts, so a loud sound has room.
@export_range(0.0, 20.0, 0.5, "suffix:dB") var music_dip := 0.0

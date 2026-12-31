extends Node
## Autoload "Audio": plays sounds and music. Volumes belong to the buses, see Settings.

@export_group("Music dip")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var dip_attack := 0.04
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var dip_hold := 0.25
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var dip_release := 0.7

## Cue of each voice and the order in which the voices started.
var _cues: Dictionary[AudioStreamPlayer, SoundCue] = {}
var _starts: Dictionary[AudioStreamPlayer, int] = {}
var _start_count := 0

var _fades: Dictionary[AudioStreamPlayer, Tween] = {}
## Player of the current music, or null when it is stopped or stopping.
var _music: AudioStreamPlayer
var _dip: Tween
## First effect of the Music bus. The volume of the bus belongs to the player of the game.
@onready var _music_gain: AudioEffectAmplify = AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Music"), 0)


func play(cue: SoundCue, pitch: float = 1.0) -> void:
	if cue == null or cue.stream == null:
		return
	var voice := _pick_voice(cue)
	_start_count += 1
	_cues[voice] = cue
	_starts[voice] = _start_count
	voice.stream = cue.stream
	voice.bus = cue.bus
	voice.volume_db = cue.volume_db
	voice.pitch_scale = pitch
	voice.play()
	if cue.music_dip > 0.0:
		_dip_music(cue.music_dip)


func playing_count(cue: SoundCue) -> int:
	return _voices_of(cue).size()


func play_music(stream: AudioStream, fade: float = 1.0) -> void:
	if _music != null and _music.playing and _music.stream == stream:
		return
	var next: AudioStreamPlayer = %MusicA if _music != %MusicA else %MusicB
	stop_music(fade)
	_music = next
	next.stream = stream
	next.volume_linear = 0.0
	next.play()
	_fade_to(next, 1.0, fade)


func stop_music(fade: float = 1.0) -> void:
	if _music != null:
		_fade_to(_music, 0.0, fade)
		_music = null


func _dip_music(depth: float) -> void:
	if _dip != null:
		_dip.kill()
	_dip = create_tween().set_ignore_time_scale()
	_dip.tween_property(_music_gain, "volume_db", minf(-depth, _music_gain.volume_db), dip_attack)
	_dip.tween_interval(dip_hold)
	_dip.tween_property(_music_gain, "volume_db", 0.0, dip_release)


## The oldest copy when the cue is at its limit, else a free voice, else the oldest of all.
func _pick_voice(cue: SoundCue) -> AudioStreamPlayer:
	var same := _voices_of(cue)
	if same.size() >= cue.max_instances:
		return _oldest(same)
	var voices: Array[AudioStreamPlayer] = []
	voices.assign(%Voices.get_children())
	for voice in voices:
		if not voice.playing:
			return voice
	return _oldest(voices)


func _voices_of(cue: SoundCue) -> Array[AudioStreamPlayer]:
	return _cues.keys().filter(
		func(voice: AudioStreamPlayer) -> bool: return voice.playing and _cues[voice] == cue)


func _oldest(voices: Array[AudioStreamPlayer]) -> AudioStreamPlayer:
	var oldest := voices[0]
	for voice in voices:
		if _starts[voice] < _starts[oldest]:
			oldest = voice
	return oldest


func _fade_to(player: AudioStreamPlayer, volume: float, seconds: float) -> void:
	if _fades.has(player):
		_fades[player].kill()
	if seconds <= 0.0:
		player.volume_linear = volume
		if volume == 0.0:
			player.stop()
		return
	var tween := create_tween()
	_fades[player] = tween
	tween.tween_property(player, "volume_linear", volume, seconds)
	if volume == 0.0:
		tween.tween_callback(player.stop)

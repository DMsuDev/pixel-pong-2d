extends Node
## Autoload "Audio": plays sounds and music. Volumes belong to the buses, see Settings.

## Cue of each voice and the order in which the voices started.
var _cues: Dictionary[AudioStreamPlayer, SoundCue] = {}
var _starts: Dictionary[AudioStreamPlayer, int] = {}
var _start_count := 0

var _fades: Dictionary[AudioStreamPlayer, Tween] = {}
## Player of the current music, or null when it is stopped or stopping.
var _music: AudioStreamPlayer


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

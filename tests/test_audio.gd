extends RefCounted
## Many sounds at once must not cut each other, and music must never play twice.

const MANAGER := "res://scenes/audio/audio_manager.tscn"
const MIX_RATE := 22050
const CUES := "res://assets/audio/cues/"
const MUSIC := "res://assets/audio/music/"
const MAPS := "res://assets/match/maps.tres"

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	var audio: Node = (load(MANAGER) as PackedScene).instantiate()
	root.add_child(audio)
	_test_sounds(audio)
	_test_all_voices_busy(audio)
	_test_empty_cues(audio)
	await _test_music(audio, root.get_tree())
	await _test_dip(audio, root.get_tree())
	audio.free()
	_test_files()
	return _errors


func _test_sounds(audio: Node) -> void:
	var ball := _cue(4)
	var goal := _cue(4)
	goal.bus = &"UI"
	for i in 10:
		audio.play(ball)
	audio.play(goal, 1.5)
	_expect(audio.playing_count(ball), 4, "sound over its limit")
	_expect(audio.playing_count(goal), 1, "another sound still plays")
	var voice: AudioStreamPlayer = null
	for player: AudioStreamPlayer in audio.get_node("%Voices").get_children():
		if player.stream == goal.stream:
			voice = player
	_expect(voice.bus, &"UI", "sound bus")
	_expect(voice.pitch_scale, 1.5, "sound pitch")


func _test_all_voices_busy(audio: Node) -> void:
	var many := _cue(100)
	for i in 40:
		audio.play(many)
	var last := _cue(1)
	audio.play(last)
	_expect(audio.playing_count(last), 1, "a new sound plays when every voice is busy")


func _test_empty_cues(audio: Node) -> void:
	audio.play(null)
	audio.play(SoundCue.new())
	_expect(audio.playing_count(null), 0, "empty sound")


func _test_music(audio: Node, tree: SceneTree) -> void:
	var first := _stream()
	var second := _stream()
	audio.play_music(first, 0.0)
	audio.play_music(second, 0.0)
	_expect(_music(audio), [second], "only the last music plays")
	for player: AudioStreamPlayer in audio.get_node("%Music").get_children():
		_expect(player.bus, &"Music", "music bus")
	# Real time: one slow frame could end a timer before the sound moves on.
	OS.delay_msec(200)
	await tree.process_frame
	var before := _music_position(audio)
	audio.play_music(second, 0.0)
	_expect(before > 0.05, true, "music moves on")
	_expect(_music_position(audio) >= before, true, "the same music does not start again")
	audio.play_music(first, 0.1)
	await tree.create_timer(0.3).timeout
	_expect(_music(audio), [first], "music after a fade")
	audio.stop_music(0.1)
	audio.play_music(first, 0.1)
	await tree.create_timer(0.3).timeout
	_expect(_music(audio), [first], "music asked for again while it was stopping")
	audio.stop_music(0.0)
	_expect(_music(audio), [], "stopped music")


func _test_dip(audio: Node, tree: SceneTree) -> void:
	var bus := AudioServer.get_bus_index(&"Music")
	var gain: AudioEffectAmplify = AudioServer.get_bus_effect(bus, 0)
	var volume := AudioServer.get_bus_volume_db(bus)
	audio.play(_cue(4))
	await tree.create_timer(0.15).timeout
	_expect(gain.volume_db, 0.0, "a normal sound leaves the music alone")
	var loud := _cue(4)
	loud.music_dip = 6.0
	audio.play(loud)
	await tree.create_timer(0.15).timeout
	_expect(gain.volume_db < -5.0, true, "the music goes down under a loud sound")
	_expect(AudioServer.get_bus_volume_db(bus), volume, "the volume that the player chose stays")
	await tree.create_timer(1.3).timeout
	_expect(gain.volume_db, 0.0, "the music comes back")


func _music_position(audio: Node) -> float:
	var position := 0.0
	for player: AudioStreamPlayer in audio.get_node("%Music").get_children():
		position = maxf(position, player.get_playback_position())
	return position


func _music(audio: Node) -> Array:
	var streams := []
	for player: AudioStreamPlayer in audio.get_node("%Music").get_children():
		if player.playing:
			streams.append(player.stream)
	return streams


func _cue(max_instances: int) -> SoundCue:
	var cue := SoundCue.new()
	cue.stream = _stream()
	cue.max_instances = max_instances
	return cue


## One second of silence.
func _stream() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var data := PackedByteArray()
	data.resize(MIX_RATE * 2)
	stream.data = data
	return stream


func _expect(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_errors.append("%s: expected %s, got %s" % [label, expected, actual])


func _test_files() -> void:
	var names := ResourceLoader.list_directory(CUES)
	_expect(names.size() >= 10, true, "there are at least 10 cues")
	for file_name in names:
		var cue := load(CUES + file_name) as SoundCue
		_expect(cue != null and cue.stream != null, true, file_name + " has a sound")
		_expect(cue != null and AudioServer.get_bus_index(cue.bus) >= 0, true, file_name + " has a bus")
	for file_name: String in ["parry.tres", "explosion.tres"]:
		var takes := (load(CUES + file_name) as SoundCue).stream as AudioStreamRandomizer
		_expect(takes != null and takes.streams_count > 3, true, file_name + " has several takes")
		for i in takes.streams_count if takes != null else 0:
			_expect(takes.get_stream(i) != null, true, "%s has take %d" % [file_name, i + 1])
	for theme: String in ["menu", "tavern", "battle", "victory"]:
		var stream := load(MUSIC + theme + ".ogg") as AudioStreamOggVorbis
		_expect(stream != null and stream.loop, theme != "victory", theme + ": only the victory plays once")
	var maps: MapList = load(MAPS)
	for map in maps.entries.size():
		_expect(maps.music_of(map) != null, true, "map %d has music" % map)
	_expect(maps.music_of(MatchSetup.RANDOM_MAP), null, "no music before the map is chosen")

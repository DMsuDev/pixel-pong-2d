extends Node2D
## The title falls without its O, the red cart throws the ball and completes the name.

@export_file("*.tscn") var match_scene: String
## Leave it empty for a menu without music.
@export var music: AudioStream
@export var title_cue: SoundCue

@export_group("Intro")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait_before_fall := 0.35
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait_before_ball := 1.4
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var ball_flight := 0.42
## Shake of the screen when the title lands or the ball hits it.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var shake := 3.0


func _ready() -> void:
	if music != null:
		Audio.play_music(music)
	%Version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	%TitleBall.hide()
	%Menu.landed.connect(_on_landed)
	%TwoPlayers.pressed.connect(_open_setup.bind(%SetupTwoPlayers))
	%VsAi.pressed.connect(_open_setup.bind(%SetupVsAi))
	for setup: SetupMenu in [%SetupTwoPlayers, %SetupVsAi]:
		setup.started.connect(_play.bind(setup))
		setup.cancelled.connect(%Menu.open.bind(false))
		setup.cancelled.connect(%Backdrop.keep_map)
		setup.map_changed.connect(%Backdrop.show_map)
	%Settings.pressed.connect(_open_settings)
	%Quit.pressed.connect(_quit)
	if get_tree().current_scene == self:
		Gate.start_closed()
	await get_tree().create_timer(wait_before_fall).timeout
	%Menu.open(true)
	await get_tree().create_timer(wait_before_ball).timeout
	await %Backdrop.throw_ball(%TitleBall.global_position, ball_flight)
	%TitleBall.show()
	%TitleSparks.restart()
	%Menu.nudge(%Title, 3.0)
	%Backdrop.shake(shake)
	Audio.play(title_cue)


func _process(delta: float) -> void:
	if %Backdrop.is_train_passing:
		for menu: HangingRig in [%Menu, %SetupTwoPlayers, %SetupVsAi]:
			menu.tremble(delta)


func _on_landed(hanging: HangingSign, force: float) -> void:
	if hanging == %Title:
		%Backdrop.shake(shake * force)


func _open_setup(setup: SetupMenu) -> void:
	await %Menu.close_with_a_crash()
	%Backdrop.show_map(setup.chosen_map())
	setup.open(true)


func _open_settings() -> void:
	await %Menu.close_with_a_crash()
	%SettingsScreen.open()
	await %SettingsScreen.closed
	%Menu.open(false)


func _play(setup: SetupMenu) -> void:
	Gate.next_leaves = %Backdrop.maps.gate_of(MatchSetup.map)
	Gate.go_to(match_scene, setup.map_name(), "First to %d" % MatchSetup.goals)


func _quit() -> void:
	%Menu.close_with_a_crash()
	Audio.stop_music(0.6)
	await create_tween().tween_property(%Darkness, "color:a", 1.0, 0.7).finished
	get_tree().quit()

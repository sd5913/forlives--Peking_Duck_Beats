extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
var game
var cues: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = Game.instantiate()
	game.rhythm_cooking_enabled = false # Legacy free-preparation regression; rhythm has its own integration suite.
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	game.audio.cue_played.connect(func(cue: String): cues.append(cue))
	assert(game.audio.players.size() == 8, "seven team tracks plus the pitched-down bad-news cue")
	for player in game.audio.players.values():
		assert(player.stream.get_length() > 0.0, "all eight streams decode")
	# The expiry cue reuses the scoring sting, so it must be pitched and quieter.
	assert(game.audio.players.angry.pitch_scale < 1.0, "the bad-news cue is pitched down")
	assert(game.audio.players.angry.volume_db < game.audio.players.score.volume_db, "the bad-news cue is quieter than the score sting")
	var music: AudioStreamPlayer = game.audio.players.music
	assert(music.stream.loop and (not game.audio.playback_enabled or music.playing))
	check_paused("fire", true)
	game._order_view.buttons.accept.pressed.emit()
	game._refresh()
	assert("ui" in cues, "actual button connection produces click sound")
	assert(game.audio.players.music == music, "redraw does not recreate music player")
	game._navigate("roast")
	game.session.perform_action(1)
	check_paused("fire", false)
	game._pause()
	check_paused("music", true)
	check_paused("fire", true)
	game._pause()
	game.session.advance_time(12.0)
	game.session.perform_action(2)
	check_paused("fire", true)
	game.session.perform_action(3)
	game.session.advance_time(1.0)
	game._navigate("prepare")
	var before: int = cues.count("ingredient")
	game.session.perform_action(1)
	assert(cues.count("ingredient") == before + 1)
	game.session.perform_action(1)
	assert(cues.count("ingredient") == before + 1, "rejected duplicate does not sound")
	game.session.perform_action(3)
	game.session.perform_action(4)
	game.session.perform_action(5)
	assert(cues.count("sauce") == 1)
	game._refresh()
	game._refresh()
	assert(cues.count("sauce") == 1, "redraw does not replay ingredient sounds")
	game.session.perform_action(0)
	game.session.advance_time(1.0)
	game.session.serve_current()
	game.session.advance_time(2.9)
	assert(cues.count("score") == 0)
	game.session.advance_time(0.1)
	assert(cues.count("score") == 1)
	game.session.advance_time(1.0)
	assert(cues.count("score") == 1, "final result sounds once")
	# Arrival notification here is the opt-in timed mode, not a sequential intro.
	game.session.auto_arrivals = true
	game._return_to_work()
	var arrivals: int = cues.count("arrival")
	game.session.advance_time(20.0)
	assert(cues.count("arrival") == arrivals + 1)
	var mute := InputEventKey.new()
	mute.keycode = KEY_M
	mute.pressed = true
	game._input(mute)
	assert(game.audio.muted, "M controls audio in the shared host")
	mute.echo = true
	game._input(mute)
	assert(game.audio.muted, "held M does not repeatedly toggle")
	check_paused("music", true)
	for cue in game.audio.players:
		check_paused(cue, true)
	var count := cues.size()
	game.audio.play_cue("ui")
	assert(cues.size() == count)
	game.audio.toggle_mute()
	check_paused("music", false)
	assert(game.audio.players.music == music, "mute and navigation preserve music player")
	game.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("Shift audio: eight streams, button binding, valid actions, ambience, pause, reveal, arrivals, mute and persistence passed")
	quit()


func check_paused(cue: String, expected: bool) -> void:
	if game.audio.playback_enabled:
		assert(game.audio.players[cue].stream_paused == expected, "actual playback pause: " + cue)

extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Native rhythm audio check requires a graphical run")
		quit()
		return
	game = Game.instantiate()
	game.roast_rhythm_enabled = false # Isolate the cooking music clock.
	root.add_child(game)
	var session = game.session
	assert(session.accept_current())
	game._navigate("roast")
	assert(session.perform_action(1))
	session.advance_time(12)
	assert(session.perform_action(2) and session.perform_action(3))
	session.advance_time(1)
	game._navigate("prepare")
	game._refresh()
	assert(session.start_rhythm())
	var round = session.rhythm_round()
	var start := Time.get_ticks_msec()
	var paused_once := false
	var captured := false
	while not round.completed and Time.get_ticks_msec() - start < 22000:
		await process_frame
		if round.time > 2 and not paused_once:
			assert(game.audio.players.music.stream_paused, "ambience does not play over rhythm music")
			paused_once = true
			game._pause()
			await process_frame
			var before: float = round.time
			assert(game.rhythm_clock.player.stream_paused)
			await create_timer(0.4).timeout
			assert(round.time == before)
			game._pause()
			game._show_orders()
			await process_frame
			assert(game.rhythm_clock.player.stream_paused)
			await create_timer(0.2).timeout
			assert(round.time == before)
			game._close_popup()
			game._navigate("order")
			await process_frame
			assert(game.rhythm_clock.player.stream_paused)
			await create_timer(0.2).timeout
			assert(round.time == before)
			game._navigate("prepare")
		for note in round.notes:
			if not note.done and round.wanted(note) and round.time >= note.time and round.time < note.time + 0.1:
				if note.ingredient == 5:
					game.sauce_mouse_down()
				else:
					game._perform_action(note.ingredient)
		if round.time > 7.3 and not captured:
			captured = true
			var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
			if not folder.is_empty():
				await RenderingServer.frame_post_draw
				DirAccess.make_dir_recursive_absolute(folder)
				root.get_texture().get_image().save_png(folder.path_join("rhythm_live.png"))
	assert(round.completed and round.mistakes == 0 and round.score() == 100, "native music clock resumes without drift or missed notes")
	game.queue_free()
	await process_frame
	print("Native rhythm audio: playback clock, pause/resume, full chart with zero misses and 100 timing score passed; automated input, no camera hardware")
	quit()

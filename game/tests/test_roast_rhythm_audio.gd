extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit()
		return
	game = Game.instantiate()
	root.add_child(game)
	var session = game.session
	assert(session.accept_current())
	game._navigate("roast")
	game._refresh()
	game._roasting_view.worktop.start_button.pressed.emit()
	var roast = session.roast_round()
	var paused := false
	var captured := false
	set_meta("mk_guide_seen_roast", true)
	if game._guide_overlay != null:
		game._close_station_guide()
		assert(session.start_roast_rhythm())
	var start := Time.get_ticks_msec()
	while session.rating.is_empty() and Time.get_ticks_msec() - start < 90000:
		await process_frame
		if session.station == "roast":
			if roast.time > 2 and not paused:
				paused = true
				game._pause()
				await process_frame
				var before: float = roast.time
				await create_timer(.3).timeout
				assert(roast.time == before and game.rhythm_clock.player.stream_paused)
				game._pause()
				game._show_orders()
				await process_frame
				await create_timer(.2).timeout
				assert(roast.time == before)
				game._close_popup()
				game._navigate("order")
				await process_frame
				await create_timer(.2).timeout
				assert(roast.time == before)
				game._navigate("roast")
			if roast.time > 3 and not captured:
				captured = true
				await capture("roast_live")
			if roast.stage == "roast":
				for i in range(3):
					if roast.sides[i] < 2 and roast.time >= roast.targets[i] and roast.time < roast.targets[i] + .09:
						game._perform_action(i + 1)
			elif roast.stage == "slice" and not roast.sending:
				if roast.cuts < 3 and roast.time >= roast.next_cut and roast.time < roast.next_cut + .09:
					game._perform_action(1)
					await capture("slice_live_%d_%d" % [roast.served, roast.cuts])
				elif roast.cuts == 3 and roast.time - roast.last_cut > .6:
					game._perform_action(2)

		elif session.station == "prepare":
			var round = session.rhythm_round()
			if not round.started: assert(session.start_rhythm())
			for note in round.notes:
				if not note.done and round.wanted(note) and round.time >= note.time and round.time < note.time + .09:
					if note.ingredient == 5:
						game.sauce_mouse_down()
					else:
						game._perform_action(note.ingredient)
			if round.completed and session.current_food().get("stage") == "ready":
				assert(session.serve_current())
	assert(not session.rating.is_empty(), "native music run reaches real serving")
	assert(roast.mistakes == 0 and roast.score() == 100)
	assert(session.rating.roast_score == 100 and session.rating.prep_score == 100)
	game.queue_free()
	await process_frame
	print("Native roast-to-cooking audio: two music clocks, turn/remove, three cuts, pause/overlay/station resume and actual 100/100 roast/prep scores passed; automatic input, no live camera")
	quit()


func capture(name: String) -> void:
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if folder.is_empty(): return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

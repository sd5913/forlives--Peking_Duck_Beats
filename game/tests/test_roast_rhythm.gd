extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
const Roast = preload("res://scenes/rhythm/roast_round.gd")
var game
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	# This suite drives the two minigames, not the onboarding overlays: the
	# one-time station guides would otherwise intercept the cooking hand-off.
	set_meta("mk_guide_seen_prepare", true)
	set_meta("mk_guide_seen_roast", true)
	var burnt = Roast.new()
	burnt.started = true
	burnt.advance(12)
	assert(burnt.charred == [true, true, true] and burnt.score() == 0, "late retries do not reset the three original burn deadlines")
	game = Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	game.rhythm_clock.playback_enabled = false
	var session = game.session
	var batches := 0
	for index in range(5):
		var order: Dictionary = session.manager.get_order(session.manager.selected_order_id)
		if session.guest_intro_stage != "off":
			for delta in [2.0, 1.8, 1.0]: session.advance_intro(delta)
			while session.guest_intro_stage == "speaking": session.advance_guest_line()
			assert(session.confirm_guest_order())
			for delta in [2.0, .8, 1.0]: session.advance_intro(delta)
		else:
			assert(session.accept_current())
		game._navigate("roast")
		game._refresh()
		var available: int = session.roast_stock.size()
		assert(session.start_roast_rhythm())
		var round = session.roast_round()
		# The board only reads motion: a held finger count must be ignored outright,
		# not judged as a late or early strike.
		var judgment_before: String = round.judgment
		game._receive_gesture(1)
		assert(round.judgment == judgment_before, "the motion board ignores a held finger count instead of failing the cue")
		if available == 0:
			batches += 1
			game._refresh()
			assert(game._roasting_view.worktop.duck_nodes.size() == 3)
			await capture("three_ducks")
			var before: float = round.time
			game._pause()
			game.rhythm_clock.tick(5)
			assert(round.time == before)
			game._pause()
			game._show_orders()
			game.rhythm_clock.tick(5)
			assert(round.time == before)
			game._close_popup()
			game._navigate("order")
			game.rhythm_clock.tick(5)
			assert(round.time == before and not session.perform_action(1))
			game._navigate("roast")
			for turn in range(2):
				for duck in range(3):
					game._process(round.targets[duck] - round.time)
					assert(session.perform_action(duck + 1))
			assert(round.sides == [2, 2, 2])
			game._process(.71)
			assert(round.stage == "slice")
			assert(not session.perform_action(2), "an incomplete plate cannot leave")
			for plate in range(3):
				for cut in range(3):
					game._process(round.next_cut - round.time)
					assert(session.perform_action(1))
				assert(round.cuts == 3)
				await capture("plate_%d_full" % (plate + 1))
				assert(session.perform_action(2))
				assert(not session.perform_action(2), "sending cannot duplicate a plate")
				assert(session.station == "roast", "handoff waits for the completed send")
				game._process(1.11 if plate == 2 else .36)
				assert(round.served == plate + 1)
				if plate < 2:
					assert(not round.completed and session.station == "roast")
			assert(round.completed and round.points == 1500 and round.score() == 100)
			assert(session.roast_stock.size() == 2)
		else:
			assert(round.completed and round.from_stock and round.cuts == 3 and session.roast_stock.size() == available - 1, "later tickets reserve one existing plate, without creating fake orders")
		assert(session.station == "prepare" and session.current_food().stage == "preparing")
		# The hand-off starts the cooking round by itself; the sync is what consumes
		# that request once the cooking view exists.
		game._refresh()
		game.sync_auto_start()
		var prep = session.rhythm_round()
		assert(prep.started, "the roasting hand-off starts the cooking rhythm")
		assert(not session.start_rhythm(), "no second start after the automatic one")
		for note in prep.notes:
			game._process(maxf(0, note.time - prep.time))
			if prep.wanted(note):
				if note.ingredient == 5:
					game.sauce_mouse_down()
					for frame in range(12):
						game._process(.05)
					game.sauce_mouse_up()
				else:
					game._perform_action(note.ingredient)
		assert(prep.completed)
		session.advance_time(1)
		assert(session.serve_current() and not session.serve_current())
		assert(session.rating.order.guest_id == order.guest_id)
		assert(session.rating.roast_score == 100 and session.rating.prep_score == 100)
		session.advance_time(3)
		assert(session.return_to_work())
		game._refresh()
	assert(batches == 2 and session.results.size() == 5 and session.summary_visible)
	session.restart()
	assert(session.roast_stock.is_empty() and session.roast_rounds.is_empty())
	game.queue_free()
	await process_frame
	print("Three-duck rhythm: independent cues/burning, nine cuts, three sent plates, stock across five real guests, pause/navigation, cooking/scoring and restart passed")
	quit()
func capture(name: String) -> void:
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

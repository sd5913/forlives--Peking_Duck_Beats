extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
const Round = preload("res://scenes/rhythm/rhythm_round.gd")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Misses, wrong gestures and incomplete rolls recover without resetting penalties.
	var trial = Round.new()
	trial.configure([1, 2, 3, 4, 5])
	trial.started = true
	assert(not trial.strike(1))
	trial.advance(4.8)
	assert(not trial.strike(2))
	assert(trial.strike(1))
	assert(not trial.strike(1))
	trial.advance(Round.CYCLE_SECONDS + .1 - trial.time)
	assert(trial.cycle == 1 and not trial.completed and trial.mistakes > 0)
	var penalties: int = trial.mistakes
	for note in trial.notes.duplicate():
		if note.done or note.time < trial.time:
			continue
		trial.advance(note.time - trial.time)
		if trial.wanted(note):
			assert(trial.strike(note.ingredient))
			if note.ingredient == 5:
				for frame in range(12):
					trial.hold_sauce_input(true)
					trial.advance(.05)
	assert(trial.completed and trial.mistakes == penalties and trial.score() < 100, "a missed round can finish without erasing mistakes")
	game = Game.instantiate()
	game.roast_rhythm_enabled = false # Isolate cooking rules; full-chain suite covers both modes.
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	# Deterministic injected clock for rules; native playback is checked separately.
	game.rhythm_clock.playback_enabled = false
	var session = game.session
	assert(session.rhythm_enabled, "main game defaults to integrated rhythm cooking")
	for index in range(5):
		var order: Dictionary = session.manager.get_order(session.manager.selected_order_id)
		if session.guest_intro_stage != "off":
			for delta in [2.0, 1.8, 1.0]:
				session.advance_intro(delta)
			while session.guest_intro_stage == "speaking":
				session.advance_guest_line()
			assert(session.confirm_guest_order())
			for delta in [2.0, 0.8, 1.0]:
				session.advance_intro(delta)
		else:
			assert(session.accept_current())
		game._navigate("roast")
		assert(session.perform_action(1))
		session.advance_time(12)
		assert(session.perform_action(2) and session.perform_action(3))
		session.advance_time(1)
		game._navigate("prepare")
		game._refresh()
		assert(game._preparation_view.action_buttons.size() == 6)
		for item in [2, 3, 4]:
			assert(game._preparation_view._gesture_icon_for(item) == game._preparation_view.Piece.NUMBER_TEXTURES[item - 1], "side badges must show 1/2/3, including flying food")
		assert(game._preparation_view.plate.size == Vector2(290, 275), "native PNG size must never enlarge the plate beyond the worktop")
		assert(not session.perform_action(1), "cannot bypass start or timing by direct keyboard input")
		game._preparation_view.start_button.pressed.emit()
		if game._guide_overlay != null:
			game._close_station_guide()
		var round = session.rhythm_round()
		if round == null or not round.started:
			game.start_station_game("prepare", session.start_rhythm)
			round = session.rhythm_round()
		assert(round.started and not session.start_rhythm(), "no restart exploit")
		if index == 0:
			assert(not session.perform_action(1), "off-beat input is rejected and lowers timing score")
		for item in order.ingredients:
			var number: int = session.rules.ingredient_actions.find(item.id) + 1
			if number > 0:
				assert(number in round.required)
		var before: float = round.time
		game._pause()
		game.rhythm_clock.tick(3)
		assert(round.time == before and not session.perform_action(1))
		game._pause()
		game._show_orders()
		game.rhythm_clock.tick(3)
		assert(round.time == before)
		game._close_popup()
		game._navigate("roast")
		game.rhythm_clock.tick(3)
		assert(round.time == before)
		game._navigate("prepare")
		game._refresh()
		assert(session.rhythm_round() == round, "station navigation preserves each ticket's chart")
		for note in round.notes:
			var gap: float = note.time - round.time
			if gap > 0:
				game.rhythm_clock.tick(gap)
			if not round.wanted(note):
				continue
			if note.ingredient == 5:
				game._preparation_view.action_buttons[5].button_down.emit()
				for frame in range(12):
					game._process(.05)
				game._preparation_view.action_buttons[5].button_up.emit()
			else:
				game._preparation_view.action_buttons[note.ingredient].pressed.emit()
			assert(note.done)
			game._refresh()
			if note.ingredient > 0:
				assert(session.rules.ingredient_actions[note.ingredient - 1] in session.current_food().ingredients)
			if index == 0 and note.ingredient == 4:
				await capture("rhythm_cooking")
		assert(round.completed)
		assert(round.score() < 100 if index == 0 else round.score() == 100)
		assert(session.current_food().stage == "wrapping")
		session.advance_time(1)
		# Classic caps prep at the timing score, so this asserts the raw feed
		# between rhythm judgments and the ticket score. The relaxed balance is
		# covered by test_scoring_modes.gd.
		session.set_scoring_mode("classic")
		assert(session.serve_current() and not session.serve_current())
		assert(session.rating.order.guest_id == order.guest_id)
		assert(session.rating.prep_score == round.score(), "timing judgments feed the actual preparation score")
		game._refresh()
		game._pause()
		game.sync_pause_overlay()
		assert(is_instance_valid(game._pause_overlay))
		game._pause()
		session.advance_time(3)
		assert(session.return_to_work())
		game._refresh()
	assert(session.results.size() == 5 and session.summary_visible)
	session.restart()
	assert(session.rhythm_rounds.is_empty())
	game.queue_free()
	await process_frame
	print("Rhythm integration: five real guests, dynamic recipes, catch/skip/roll, scoring, pause, popup, navigation, recovery, duplicate guard and restart passed")
	quit()


func capture(name: String) -> void:
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	assert(root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK)

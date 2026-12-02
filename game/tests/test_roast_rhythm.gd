extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
const Roast = preload("res://scenes/rhythm/roast_round.gd")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var burnt = Roast.new()
	burnt.started = true
	burnt.advance(10)
	assert(burnt.burnt and burnt.scorch == 1 and burnt.score() == 0, "retrying cues cannot reset burning")
	var early = Roast.new()
	early.started = true
	assert(not early.strike(1))
	early.advance(4.8)
	assert(early.strike(1))
	early.advance(early.target - early.time)
	assert(early.strike(1) and early.stage == "slice")
	assert(not early.strike(2), "incomplete plate cannot leave")
	var missed: float = early.next_cut
	early.advance(missed - early.time + .3)
	assert(early.cuts == 0 and early.next_cut > missed)
	for i in range(3):
		early.advance(early.next_cut - early.time)
		assert(early.strike(1) and not early.strike(1), "one cut per cue; held/duplicate inputs cannot fill plate")
	assert(early.strike(2) and early.completed and early.score() < 100)
	game = Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	game.rhythm_clock.playback_enabled = false
	var session = game.session
	assert(session.roast_rhythm_enabled and session.rhythm_enabled)
	for index in range(5):
		var order: Dictionary = session.manager.get_order(session.manager.selected_order_id)
		if session.guest_intro_stage != "off":
			for delta in [2.0,1.8,1.0]: session.advance_intro(delta)
			while session.guest_intro_stage == "speaking": session.advance_guest_line()
			assert(session.confirm_guest_order())
			for delta in [2.0,.8,1.0]: session.advance_intro(delta)
		else:
			game._navigate("roast")
			assert(not session.start_roast_rhythm(), "must accept the real guest first")
			assert(session.accept_current())
		game._navigate("roast")
		game._refresh()
		var view = game._roasting_view.worktop
		assert(view.board_duck.size == Vector2(340,185) and view.plate_food.size == Vector2(340,260))
		view.start_button.pressed.emit()
		if game._guide_overlay != null:
			game._close_station_guide()
		var round = session.roast_round()
		if round == null or not round.started:
			game.start_station_game("roast", session.start_roast_rhythm)
			round = session.roast_round()
		assert(round.started and not session.start_roast_rhythm())
		if index == 0:
			assert(not session.perform_action(3), "old slice shortcut does not bypass the rhythm")
		# Keep clean scoring for all orders except the intentional first off-beat test.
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
		game._refresh()
		assert(session.roast_round() == round)
		for side in range(2):
			game._process(round.target - round.time)
			game._roasting_view.worktop.cards[0].pressed.emit()
		assert(round.stage == "slice" and session.current_food().stage == "slicing")
		if index > 0: assert(round.score() == 100)
		session.advance_time(2)
		assert(session.current_food().stage == "slicing", "old one-second slicing animation cannot unlock cooking")
		for cut in range(3):
			game._process(round.next_cut - round.time)
			game._roasting_view.worktop.cards[0].pressed.emit()
			assert(round.cuts == cut + 1)
			await capture("roast_slice_%d" % (cut + 1))
		game._roasting_view.worktop.cards[1].pressed.emit()
		assert(round.completed and session.station == "prepare")
		assert(session.current_food().stage == "preparing")
		game._refresh()
		assert(session.start_rhythm())
		var prep = session.rhythm_round()
		for note in prep.notes:
			game._process(maxf(0, note.time - prep.time))
			if prep.wanted(note): game._perform_action(note.ingredient)
		assert(prep.completed)
		session.advance_time(1)
		assert(session.serve_current() and not session.serve_current())
		assert(session.rating.order.guest_id == order.guest_id)
		assert(session.rating.roast_score == round.score() and session.rating.prep_score == 100)
		session.advance_time(3)
		assert(session.return_to_work())
		game._refresh()
	assert(session.results.size() == 5 and session.summary_visible)
	session.restart()
	# Timed/multi-ticket mode keeps each duck's cues and cuts independent.
	var first: String = session.manager.selected_order_id
	session.difficulty = 4
	assert(session.spawn_next_guest())
	var second: String = session.manager.get_visible_orders()[1].order_id
	assert(session.accept_current())
	session.navigate("roast")
	assert(session.start_roast_rhythm())
	var first_round = session.roast_round()
	first_round.advance(4.8)
	assert(session.perform_action(1))
	assert(session.select_order(second) and session.accept_current())
	assert(session.start_roast_rhythm())
	var second_round = session.roast_round()
	assert(second_round != first_round and second_round.side == 0 and second_round.time == 0)
	assert(session.oven_count() == 2)
	assert(session.select_order(first) and session.roast_round() == first_round and first_round.side == 1)
	session.advance_time(121)
	assert(not session.roast_rounds.has(first) and not session.roast_rounds.has(second), "expiry clears both independent rounds")
	session.restart()
	assert(session.roast_rounds.is_empty() and session.rhythm_rounds.is_empty())
	game.queue_free()
	await process_frame
	print("Roast rhythm: acceptance, turn/remove, burn/retry, three cuts, full plate handoff, five guests through cooking/scoring, pause/popup/navigation and restart passed")
	quit()


func capture(name: String) -> void:
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

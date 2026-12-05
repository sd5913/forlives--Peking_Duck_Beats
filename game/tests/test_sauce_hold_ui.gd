extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
var game
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	game = Game.instantiate()
	game.roast_rhythm_enabled = false
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	game.rhythm_clock.playback_enabled = false
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)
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
	for entry in [[4.8, 1], [6.0, 2], [7.2, 4], [8.4, 3]]:
		game._process(entry[0] - round.time)
		game._perform_action(entry[1])
	game._process(10.25 - round.time)
	await capture("sauce_hold_incoming")
	game._process(10.8 - round.time)
	game._preparation_view.action_buttons[5].button_down.emit()
	for i in range(5):
		game._process(.05)
	game._refresh()
	game._preparation_view._update()
	assert(not round.sauce_hold.is_empty() and "sweet_sauce" not in session.current_food().ingredients)
	var found := false
	for note in game._preparation_view.notes:
		if note.ingredient == 5 and note.hold_active:
			assert(note.visible and note.hold_length > 0 and note.hold_length < 156, "active long note is visible and shrinks toward the hit line")
			found = true
	assert(found)
	await capture("sauce_hold_active")
	for i in range(7):
		game._process(.05)
	game._preparation_view.action_buttons[5].button_up.emit()
	game._refresh()
	assert(round.sauce_hold.is_empty() and "sweet_sauce" in session.current_food().ingredients, "mouse HOLD adds actual sauce only after the tail")
	await capture("sauce_hold_complete")
	game.queue_free()
	await process_frame
	print("Sauce HOLD UI: original cards/ticket, incoming tail, live shrink, mouse sustain and actual ingredient at tail passed")
	quit()
func capture(name: String) -> void:
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

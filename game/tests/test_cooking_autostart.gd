extends SceneTree
## Arriving at the cooking station from the roasting board must start the rhythm
## round by itself. The very first hand-off still shows the one-time station guide
## — confirming it starts the round — and a manual visit keeps the click, flagged
## with the same animated dashed frame the workbench tabs use.

const GAME := preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	# The camera gate lives on the roasting start button; this suite is about the
	# cooking hand-off, so it borrows the same bypass the other UI suites use.
	game.require_camera_for_roast = false
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)

	var session = game.session
	assert(session.accept_current(), "ticket accepted")

	# --- first hand-off: guide first, then the round starts on its own -------
	_open_board(game)
	_hand_over_plate(session)
	assert(session.station == "prepare", "the finished duck moves the shift to cooking")
	assert(session.auto_start_requested, "the hand-off asks for an automatic start")

	game._process(0.016)
	assert(is_instance_valid(game._guide_overlay), "the first hand-off teaches the station")
	assert(not session.rhythm_round().started, "the round waits for the guide to close")
	assert(game._start_pulse == null, "no dashed Start Game frame while the guide is up")
	var got_it := _find_button(game._guide_overlay)
	assert(got_it != null and got_it.text == "Got it", "the guide has one confirm button")
	got_it.pressed.emit()
	assert(session.rhythm_round().started, "confirming the guide starts the round")
	assert(game._guide_overlay == null, "the guide closes itself")
	game._process(0.016)
	assert(game._start_pulse == null, "the player never sees a Start Game prompt")

	# --- second hand-off: straight in, no guide ----------------------------
	session.restart()
	assert(session.accept_current(), "second ticket accepted")
	_open_board(game)
	_hand_over_plate(session)
	game._process(0.016)
	assert(game._guide_overlay == null, "the guide is a one-time thing")
	assert(session.rhythm_round().started, "later hand-offs go straight into the round")

	# --- manual visit: keep the click, point at it ------------------------
	session.restart()
	assert(session.accept_current(), "third ticket accepted")
	_open_board(game)
	_hand_over_plate(session)
	# Walking away and back is exactly what a manual visit looks like.
	game._navigate("order")
	game._navigate("prepare")
	game._process(0.016)
	assert(session.station == "prepare", "manual visit lands on cooking")
	assert(not session.auto_start_requested, "a manual visit never auto-starts")
	assert(not session.rhythm_round().started, "the round waits for the player")
	assert(is_instance_valid(game._start_pulse), "the start button gets the dashed frame")
	assert(game._start_pulse.get_parent() == game._canvas, "frame lives on the canvas above the worktop")
	assert(game._start_pulse.mouse_filter == Control.MOUSE_FILTER_IGNORE, "frame never eats the click")
	var button: Button = game._preparation_view.start_button
	assert(button.visible and not button.disabled, "Start Game is the button being pointed at")
	assert(game._start_pulse.get_rect().encloses(Rect2(button.position, button.size)), "frame wraps the whole button")

	# Clicking it removes the prompt and starts the round.
	assert(session.start_rhythm(), "manual start accepted")
	game._process(0.016)
	assert(game._start_pulse == null, "the prompt disappears once the round runs")
	assert(session.rhythm_round().started, "the round is live")

	game.queue_free()
	await process_frame
	print("Cooking auto-start: first hand-off teaches then starts, later ones go straight in, manual visits keep the dashed Start Game prompt passed")
	quit()


func _open_board(game) -> void:
	game._navigate("roast")
	assert(game.session.start_roast_rhythm(), "roast batch opened")


## Emulates the board handing its first plate to the cooking station without
## playing the six slaps, so the suite stays a UI test.
func _hand_over_plate(session) -> void:
	session.roast_stock.append({"score": 90, "quality": "cooked"})
	session._use_roast_plate(session.manager.selected_order_id)


func _find_button(node: Node) -> Button:
	if node is Button:
		return node
	for child in node.get_children():
		var found := _find_button(child)
		if found != null:
			return found
	return null

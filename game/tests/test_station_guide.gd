extends SceneTree
## Checks the first-click station guide: show once, confirm starts, later clicks start directly.

const GAME := preload("res://scenes/shift/shift_game.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	# The camera gate lives in its own suite; here the guide is the subject, so the
	# roast station must not refuse to start for a missing feed.
	game.require_camera_for_roast = false

	var started: Array[String] = []
	var cb := func(): started.append("roast")

	# First Start click: guide appears, callback NOT run.
	game.start_station_game("roast", cb)
	assert(game._guide_overlay != null, "first start shows guide")
	assert(started.is_empty(), "first start does not begin the game yet")
	assert(game.get_tree().has_meta("mk_guide_seen_roast"), "seen flag recorded")
	await process_frame
	# Real camera status updates can request a view refresh during the guide.
	game.receiver._set_status("Automated status update while reading guide")
	game._process(.016)
	assert(is_instance_valid(game._guide_overlay), "status refresh must preserve the unconfirmed guide")
	assert(started.is_empty(), "refresh must not invoke the start callback")

	# Clock must be frozen while the guide is open.
	var before: float = game.session.manager.elapsed_seconds
	game._process(1.0)
	assert(is_equal_approx(game.session.manager.elapsed_seconds, before), "guide freezes the clock")

	# Confirm by pressing the Got it button.
	var ack := _find_button(game._guide_overlay, "Got it")
	assert(ack != null, "guide has a Got it button")
	ack.pressed.emit()
	assert(started == ["roast"], "confirm starts the mini-game")
	assert(game._guide_overlay == null, "guide closes on confirm")

	# Second Start click: starts immediately, no guide.
	game.start_station_game("roast", cb)
	assert(started == ["roast", "roast"], "later start runs immediately")
	assert(game._guide_overlay == null, "no guide on later start")

	# Each station has its own first-time guide.
	var prep_cb := func(): started.append("prepare")
	game.start_station_game("prepare", prep_cb)
	assert(game._guide_overlay != null, "other station still shows its first guide")
	assert(started.size() == 2, "other station guide blocks start")
	print("Station guide: first-click guide, frozen clock, confirm-to-start and per-station flag passed")
	quit()
	pass

func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null

extends SceneTree
## The dashed workbench hint: appears on the tab the ticket needs next, follows
## the ticket through the shift, and never blocks the tab's own click.

const GAME := preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	# The camera gate outranks the workbench hint on the roasting station and is
	# covered by test_camera_gate; this suite maps tickets to workbenches.
	game.require_camera_for_roast = false
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)

	# Before accepting there is nothing to switch to, so no frame is drawn.
	game._process(0.016)
	assert(game.station_hint_target() == "", "pending ticket draws no workbench hint")
	assert(game._station_pulse == null, "no frame before accepting")

	# Accepting the ticket points at the roasting tab.
	var id: String = game.session.manager.selected_order_id
	assert(game.session.accept_current(), "ticket accepted")
	game._process(0.016)
	assert(game.station_hint_target() == "roast", "accepted ticket points at the roasting station")
	assert(is_instance_valid(game._station_pulse), "dashed frame is created")
	var tab: Button = game._header_buttons.get("nav_roast")
	assert(tab != null, "roasting tab exists")
	assert(game._station_pulse.get_parent() == game._canvas, "frame lives on the canvas above the tabs")
	assert(game._station_pulse.position.x < tab.position.x and game._station_pulse.size.x > tab.size.x, "frame wraps the roasting tab")
	assert(game._station_pulse.mouse_filter == Control.MOUSE_FILTER_IGNORE, "frame never blocks the tab click")
	assert(game._station_pulse.position.x > game._header_buttons["nav_order"].position.x, "frame sits on the right tab only")

	# Standing on the recommended station clears the hint.
	game._navigate("roast")
	assert(game.session.station == "roast", "navigate to roasting")
	game._process(0.016)
	assert(game.station_hint_target() == "", "no hint while already on the station")
	assert(game._station_pulse == null, "frame is removed on arrival")

	# Once the duck is ready the ticket moves on to the cooking station.
	game.session.food[id]["stage"] = "preparing"
	game._process(0.016)
	assert(game.station_hint_target() == "prepare", "prepared duck points at the cooking station")
	assert(is_instance_valid(game._station_pulse), "frame returns for the next station")
	var cooking: Button = game._header_buttons.get("nav_prepare")
	assert(cooking != null and game._station_pulse.position.x > tab.position.x, "frame moved to the cooking tab")

	# Wandering back to the counter re-arms the hint.
	game._navigate("order")
	assert(game.session.station == "order", "navigate back to the counter")
	game._process(0.016)
	assert(game.station_hint_target() == "prepare", "returning to the counter keeps the cooking target")
	assert(is_instance_valid(game._station_pulse), "frame stays visible from another station")

	# Pausing / the result screen hide it.
	game.session.set_paused(true)
	game._process(0.016)
	assert(game.station_hint_target() == "" and game._station_pulse == null, "pause hides the hint")
	game.session.set_paused(false)
	game._process(0.016)
	assert(is_instance_valid(game._station_pulse), "hint returns after resuming")

	game.queue_free()
	await process_frame
	print("Station hint: target mapping, tab wrapping, arrival/pause clearing and click-through passed")
	quit()

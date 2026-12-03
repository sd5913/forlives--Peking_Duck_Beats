extends SceneTree
## Camera gate on the roasting station: the camera button gets the dashed frame,
## the rest of the screen dims, the mini-game refuses to start without a live
## feed, and the reminder explains why.

const GAME := preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)

	assert(game.session.accept_current(), "ticket accepted")
	game._navigate("roast")
	assert(game.session.station == "roast", "on the roasting station")
	game._process(0.016)
	assert(game.station_hint_target() == "camera", "camera outranks the station tabs on the roasting station")
	assert(is_instance_valid(game._station_pulse), "dashed frame is drawn")
	assert(is_instance_valid(game._camera_spotlight), "the rest of the screen is dimmed")
	var camera_button: Button = game._header_buttons.get("camera")
	assert(camera_button != null, "camera button exists on this station")
	assert(game._station_pulse.position.y < camera_button.position.y, "frame wraps the camera button")
	assert(game._camera_spotlight.hole.has_point(camera_button.get_rect().get_center()), "dim layer leaves the camera button clear")
	# The dim covers the whole canvas, so it must never swallow input.
	assert(game._camera_spotlight.mouse_filter == Control.MOUSE_FILTER_IGNORE, "dim layer never blocks clicks")

	# Starting without a feed is refused and explains why.
	var started: Array = []
	game.start_station_game("roast", func(): started.append(true))
	assert(started.is_empty(), "roast does not start without a camera")
	assert(not is_instance_valid(game._guide_overlay), "guide stays closed without a camera")
	assert(is_instance_valid(game._camera_prompt), "reminder is shown instead")
	assert(game._camera_prompt_until > Time.get_ticks_msec(), "reminder is temporary")

	# A live feed unlocks the station.
	game.receiver.camera_pid = OS.get_process_id()
	game.receiver._has_camera_sample = true
	game.receiver.age = 0.0
	assert(game.camera_ready(), "streaming frames count as ready")
	game._process(0.016)
	assert(game.station_hint_target() != "camera", "hint clears once the feed is live")
	assert(not is_instance_valid(game._camera_spotlight), "dim layer is removed")
	assert(not is_instance_valid(game._camera_prompt) or game._camera_prompt_until <= Time.get_ticks_msec(), "reminder clears with the feed")

	game.get_tree().set_meta("mk_guide_seen_roast", true)
	game.start_station_game("roast", func(): started.append(true))
	assert(started.size() == 1, "roast starts once the camera is live")

	# A booting worker is not a problem to nag about: the level must stay bright
	# while the worker imports MediaPipe, or the game looks frozen.
	game.receiver.camera_pid = 999999
	game.receiver._has_camera_sample = false
	game.receiver.age = 0.0
	game.receiver._startup_elapsed = 1.0
	assert(game.receiver.camera_starting(), "a live worker without frames is starting")
	game._process(0.016)
	assert(not game.camera_needs_attention(), "a booting camera is not pushed at the player")
	assert(not is_instance_valid(game._camera_spotlight), "the level is not dimmed while booting")
	assert(game.receiver.preview_status() == "Camera starting…", "status says it is booting")

	# Pressing the button again must not kill a boot that is nearly ready.
	game.receiver.restart_camera()
	assert(game.receiver.camera_pid == 999999, "an impatient second click is ignored while booting")

	# Asking to start during boot explains the wait instead of repeating itself.
	game.start_station_game("roast", func(): pass)
	assert(is_instance_valid(game._camera_prompt), "starting without a feed still explains why")
	assert(game._camera_prompt_reason == "starting", "the reminder says the camera is starting")

	# Once the boot deadline passes, silence is a real failure again.
	game.receiver._startup_elapsed = game.receiver.STARTUP_TIMEOUT + 0.5
	assert(not game.receiver.camera_starting(), "past the deadline the worker is no longer booting")
	game._process(0.016)
	assert(game.camera_needs_attention(), "a failed start is pushed at the player again")
	assert(is_instance_valid(game._camera_spotlight), "the dim returns when the feed never arrives")
	game.receiver.camera_pid = -1
	game.receiver._startup_elapsed = 0.0

	# The export flag is the escape hatch for a demo without a working camera.
	game.require_camera_for_roast = false
	game.receiver.camera_pid = -1
	game.receiver._has_camera_sample = false
	game._process(0.016)
	assert(game.station_hint_target() != "camera", "flag off keeps the keyboard fallback usable")

	game.receiver.camera_pid = -1
	game.queue_free()
	await process_frame
	print("Camera gate: spotlight, refusal prompt, live-feed unlock and bypass flag passed")
	quit()

extends SceneTree

class TestReceiver extends "res://scenes/shift/gesture_receiver.gd":
	func toggle_camera() -> void:
		_set_status("Camera disabled in automated header check")

const GAME := preload("res://scenes/shift/shift_game.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game := GAME.instantiate()
	game.receiver.set_script(TestReceiver)
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._order_view != null)
	assert(not game._order_view.buttons.has("language"))
	game._navigate("roast")
	game._refresh()
	assert(game.session.station == "roast")
	assert(not game._header_buttons.has("language"))
	var cam: Button = game._header_buttons["camera"]
	var tix: Button = game._header_buttons["tickets"]
	assert(cam.text == "Start Camera")
	assert(tix.text == "All Tickets")
	assert(cam.position.y == tix.position.y)
	assert(tix.position.x > cam.position.x)
	var cam_font: Font = cam.get_theme_font("font")
	assert(cam_font != null and cam_font.resource_path.ends_with("bree_serif_regular.ttf"))
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") != null)
	game._on_header_camera()
	game._refresh()
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") == null)
	game._navigate("prepare")
	game._refresh()
	assert(game._preparation_view != null)
	assert(game._preparation_view.view.camera_button.visible == false)
	assert(not game._header_buttons.has("language"))
	assert(game._header_buttons["tickets"].text == "All Tickets")
	# Pause now opens a shared window on roast / prepare (the order view has its own).
	game._pause()
	game._refresh()
	game.sync_pause_overlay()
	assert(is_instance_valid(game._pause_overlay))
	assert(game.session.paused)
	game._pause()
	game.sync_pause_overlay()
	assert(not is_instance_valid(game._pause_overlay))
	print("HEADER CONTROLS PASS")
	quit()

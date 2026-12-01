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
	# Keep automatic view refreshes out of the synthetic press/release pair.
	# This test refreshes explicitly after each navigation.
	game.set_process(false)
	await process_frame
	assert(game._order_view != null)
	assert(not game._order_view.buttons.has("language"))
	assert(not game._header_buttons.has("camera"), "ordering uses dialogue and clicks, not gestures")
	var ticket_rect: Rect2 = game._header_buttons["tickets"].get_rect()
	var pause_rect: Rect2 = game._pause_button.get_rect()
	var nav_rect: Rect2 = game._header_buttons["nav_roast"].get_rect()
	await click(game._header_buttons["tickets"])
	assert(game._order_view.overlay_open())
	await click(game._header_buttons["nav_roast"])
	assert(game.session.station == "order", "ticket overlay blocks navigation behind it")
	game._close_popup()
	await capture(game, "order")
	await click(game._header_buttons["nav_roast"])
	game._refresh()
	assert(game.session.station == "roast")
	assert(not game._header_buttons.has("language"))
	var cam: Button = game._header_buttons["camera"]
	var camera_rect: Rect2 = cam.get_rect()
	var tix: Button = game._header_buttons["tickets"]
	assert(cam.text == "Start Camera")
	assert(tix.text == "All Tickets")
	assert(cam.position.y == tix.position.y)
	assert(tix.position.x > cam.position.x)
	var cam_font: Font = cam.get_theme_font("font")
	assert(cam_font != null and cam_font.resource_path.ends_with("bree_serif_regular.ttf"))
	assert(tix.get_rect() == ticket_rect)
	assert(game._pause_button.get_rect() == pause_rect)
	assert(game._header_buttons["nav_roast"].get_rect() == nav_rect)
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") != null)
	game._on_header_camera()
	game._refresh()
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") == null)
	await capture(game, "roast")
	game._header_buttons["nav_prepare"].pressed.emit()
	game._refresh()
	assert(game._preparation_view != null)
	assert(game._preparation_view.view.camera_button.visible == false)
	assert(not game._header_buttons.has("language"))
	assert(game._header_buttons["tickets"].text == "All Tickets")
	assert(game._header_buttons["tickets"].get_rect() == ticket_rect)
	assert(game._header_buttons["camera"].get_rect() == camera_rect)
	assert(game._pause_button.get_rect() == pause_rect)
	assert(game._header_buttons["nav_roast"].get_rect() == nav_rect)
	game._header_buttons["tickets"].pressed.emit()
	assert(game._popup_open())
	game._close_popup()
	await capture(game, "prepare")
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


func capture(game: Control, station: String) -> void:
	await process_frame
	await process_frame
	var directory := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(directory)
	game.get_viewport().get_texture().get_image().save_png(directory.path_join("header_" + station + ".png"))


func click(button: Button) -> void:
	var position := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.global_position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame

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
	assert(game._order_view.buttons["language"].text == "")
	game._navigate("roast")
	game._refresh()
	assert(game.session.station == "roast")
	assert(game._header_buttons["language"].position == Vector2(1255, 12))
	assert(game._header_buttons["camera"].text == "Start Camera")
	assert(game._header_buttons["tickets"].text == "All Tickets")
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") != null)
	game._on_header_camera()
	game._refresh()
	assert(game._canvas.get_node_or_null("CameraFirstVisitHint") == null)
	game._navigate("prepare")
	game._refresh()
	assert(game._preparation_view != null)
	assert(game._preparation_view.view.camera_button.visible == false)
	assert(game._header_buttons["language"].position == Vector2(1255, 12))
	assert(game._header_buttons["tickets"].text == "All Tickets")
	print("HEADER CONTROLS PASS")
	quit()

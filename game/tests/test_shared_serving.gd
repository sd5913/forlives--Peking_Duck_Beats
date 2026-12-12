extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = Game.instantiate()
	game.rhythm_cooking_enabled = false # Legacy free-preparation regression; rhythm has its own integration suite.
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	game.session.accept_current()
	game._navigate("roast")
	game.session.perform_action(1)
	game.session.advance_time(12.0)
	game.session.perform_action(2)
	game.session.perform_action(3)
	game.session.advance_time(1.0)
	game._navigate("prepare")
	for number in [1, 3, 4, 5]:
		game.session.perform_action(number)
	game.session.perform_action(0)
	game.session.advance_time(1.0)
	assert(game.session.serve_current())
	game._refresh()
	assert(is_instance_valid(game._serving_view))
	assert(game._serving_view.size == Vector2(1440, 900) and game._serving_view.scale == Vector2.ONE, "keep the contributor's native serving canvas")
	var receipt: Control = game._serving_view.get_node("OrderTicket/LiveOrderReceipt")
	assert(receipt.get_parent().position.y + receipt.position.y + receipt.size.y < game._serving_view.get_node("ScoreBar").position.y, "receipt must not cover station scores")
	assert(not game.session.serve_current(), "no duplicate scoring")
	var result: Dictionary = game.session.rating.duplicate(true)
	var clock: float = game.session.manager.elapsed_seconds
	game._process(0.8)
	assert(game._serving_view.order_score.text == str(roundi(float(result.wait_score))))
	assert(not game._header_buttons.has("camera") and not game._header_buttons.has("tickets"), "results do not accept kitchen actions")
	game._pause_button.pressed.emit()
	game.sync_pause_overlay()
	assert(is_instance_valid(game._pause_overlay), "shared pause button opens a visible result pause window")
	game._process(5.0)
	assert(is_equal_approx(game.session.rating_elapsed, 0.8), "pause freezes shared reveal timer")
	assert(game._serving_view.go_back_button.disabled)
	game._pause()
	game._process(2.2)
	assert(game.session.manager.elapsed_seconds == clock, "rating freezes kitchen clocks")
	assert(game._serving_view.total_score_label.text == "%d / 100" % result.total)
	assert(game._serving_view.customer_comment.visible and game._serving_view.coins_reward.visible)
	assert(not game._serving_view.go_back_button.disabled)
	for score in [game._serving_view.order_score, game._serving_view.roasting_score, game._serving_view.cooking_score, game._serving_view.total_score_label]:
		assert(score.get_theme_font("font") == preload("res://assets/fonts/bree_serif_regular.ttf"), "scores use the ticket typeface")
		assert(score.get_line_count() == 1 and score.get_line_height() <= score.size.y, "score fits on one line")
	await capture("shared_serving_result")
	# Exercise all provided reaction assets without invoking demo scoring.
	for reaction in ["Happy", "Satisfied", "Unhappy"]:
		game.session.rating.reaction = reaction
		game._refresh()
		var expected: String = {"Happy": "customer_happy.png", "Satisfied": "customer_normal.png", "Unhappy": "customer_angry.png"}[reaction]
		assert(game._serving_view.customer.texture.resource_path.ends_with(expected))
		await capture("shared_serving_" + reaction.to_lower())
	game._serving_view.go_back_button.pressed.emit()
	game._refresh()
	assert(game.session.rating.is_empty() and game.session.station == "order")
	assert(game.session.results.size() == 1, "return preserves history, does not reload shift")
	assert(is_instance_valid(game._order_view))
	game.queue_free()
	await process_frame
	print("Shared serving: real scores, reveal, pause, kitchen freeze, reactions, return and duplicate guard passed")
	quit()


func capture(filename: String) -> void:
	await process_frame
	await process_frame
	var directory := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if directory.is_empty():
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(directory)
	assert(root.get_texture().get_image().save_png(directory.path_join(filename + ".png")) == OK)

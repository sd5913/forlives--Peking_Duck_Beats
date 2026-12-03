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
	var session = game.session
	for index in range(5):
		var order: Dictionary = session.manager.get_order(session.manager.selected_order_id)
		var profile: Dictionary = order.guest_profile
		var expected_id := "guest_%03d" % (index + 1 if index < 4 else 1)
		assert(order.guest_id == expected_id, "guest sequence is data-driven and never anonymous")
		assert(profile.id == order.customer_id)
		assert(profile.cutout == order.guest_cutout)
		for state in ["order", "observe", "happy", "normal", "angry"]:
			assert(ResourceLoader.exists(profile.expressions[state]), "each guest has mapped states")
		if session.guest_intro_stage != "off":
			for delta in [2.0, 1.8, 1.0]:
				session.advance_intro(delta)
			assert(session.guest_intro_stage == "speaking")
			game._refresh()
			assert(texture_path(game._order_view._guest_picture.texture) == profile.cutout)
			await capture("guest_%d_order" % (index + 1))
			while session.guest_intro_stage == "speaking":
				session.advance_guest_line()
			assert(session.confirm_guest_order())
			for delta in [2.0, 0.8, 1.0]:
				session.advance_intro(delta)
		else:
			game._refresh()
			assert(texture_path(game._order_view._guest_picture.texture) == profile.cutout)
			await capture("guest_%d_order" % (index + 1))
			assert(session.accept_current())
		game._navigate("roast")
		assert(session.perform_action(1))
		session.advance_time(12.0)
		assert(session.perform_action(2))
		assert(session.perform_action(3))
		session.advance_time(1.0)
		game._navigate("prepare")
		for item in order.ingredients:
			var action: int = session.rules.ingredient_actions.find(item.id) + 1
			if action > 0:
				assert(session.perform_action(action))
		assert(session.perform_action(0))
		session.advance_time(1.0)
		assert(session.serve_current())
		game._refresh()
		assert(texture_path(game._serving_view.customer.texture) == profile.expressions.observe)
		assert(session.rating.order.guest_profile == profile)
		session.advance_time(3.0)
		game._refresh()
		var state: String = {"Happy": "happy", "Satisfied": "normal", "Unhappy": "angry"}[session.rating.reaction]
		assert(texture_path(game._serving_view.customer.texture) == profile.expressions[state])
		await capture("guest_%d_result" % (index + 1))
		# All three reactions must select the same person's assets.
		var real_reaction: String = session.rating.reaction
		for reaction in ["Happy", "Satisfied", "Unhappy"]:
			session.rating.reaction = reaction
			game._refresh()
			state = {"Happy": "happy", "Satisfied": "normal", "Unhappy": "angry"}[reaction]
			assert(texture_path(game._serving_view.customer.texture) == profile.expressions[state])
		session.rating.reaction = real_reaction
		assert(session.return_to_work())
		game._refresh()
		assert(session.results.size() == index + 1)
	assert(session.summary_visible and session.results.size() == 5)
	# Expiring a guest must also allow the next guest to arrive.
	session.restart()
	session.advance_time(float(session.rules.patience_seconds) + 1.0)
	session.advance_time(0.1)
	assert(session.created_count == 2 and session.manager.get_visible_orders().size() == 1)
	game.queue_free()
	await process_frame
	print("Guest lifecycle: four profiles, five states, order-to-result identity, sequential arrival, expiry and five-order finish passed")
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


func texture_path(texture: Texture2D) -> String:
	return texture.atlas.resource_path if texture is AtlasTexture else texture.resource_path

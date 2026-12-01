extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Game.instantiate()
	game.rhythm_cooking_enabled = false # This suite validates the saved legacy source layouts.
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	assert(game.get_node_or_null("EditorLayout") == null, "no duplicate editor preview during play")
	for scene_path in ["res://scenes/shift/order_station.tscn", "res://scenes/roasting/roasting_station.tscn"]:
		var scene: Control = load(scene_path).instantiate()
		assert(scene.get_child_count() > 30, "real editable controls exist before initialization")
		var edited: Control
		for child in scene.get_children():
			if child is TextureRect and child.has_meta("layout_key"):
				edited = child
				break
		assert(edited != null and edited.owner == scene)
		var key: String = edited.get_meta("layout_key")
		var before: Vector2 = edited.position
		edited.position += Vector2(17, 9)
		var packed := PackedScene.new()
		assert(packed.pack(scene) == OK)
		scene.free()
		scene = packed.instantiate()
		root.add_child(scene)
		scene.initialize(game)
		var found := false
		for child in scene.get_children():
			if child.get_meta("layout_key", "") == key:
				assert(child.position.is_equal_approx(before + Vector2(17, 9)), "saved editor movement survives live session binding")
				found = true
		assert(found)
		await process_frame
		scene.queue_free()
		await process_frame
	game.session.accept_current()
	game._navigate("roast")
	game._refresh()
	assert(game._roasting_view.get_child_count() < 200, "static sample tickets are replaced rather than duplicated")
	game._roasting_view.buttons.action_1.pressed.emit()
	game._refresh()
	assert(game.session.current_food().stage == "roasting")
	game.session.advance_time(12.0)
	game._roasting_view.buttons.action_2.pressed.emit()
	game._refresh()
	assert(game.session.current_food().stage == "taken_out")
	game.queue_free()
	await process_frame
	print("Editable layouts: serialized controls, saved movement, live binding and mouse callbacks passed")
	quit()

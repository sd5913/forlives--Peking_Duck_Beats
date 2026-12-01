extends SceneTree

const TITLE_SCENE := preload("res://scenes/title/title_screen.tscn")

func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	var title := TITLE_SCENE.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	assert(title._cover_picture.texture.resource_path.ends_with("HeCover_clean.png"))
	assert(title._start_button.position == Vector2(200, 500))
	assert(title._guide == null)
	title._on_start()
	assert(title._guide != null)
	title._on_guide_ack()
	await process_frame
	await process_frame
	assert(current_scene != null)
	assert(current_scene.scene_file_path.ends_with("shift_game.tscn"))
	assert(current_scene.session.station == "order")
	print("TITLE FLOW PASS")
	quit()

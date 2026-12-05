extends SceneTree
const Title = preload("res://scenes/title/title_screen.tscn")
const Game = preload("res://scenes/shift/shift_game.tscn")
var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var title := Title.instantiate()
	root.add_child(title)
	await process_frame
	title._on_start()
	for dimensions in [Vector2i(1440, 900), Vector2i(960, 540), Vector2i(800, 900)]:
		root.size = dimensions
		for i in range(6):
			await process_frame
		title._layout_guide()
		await process_frame
		var rect: Rect2 = title._guide_panel.get_global_rect()
		var area: Vector2 = title.get_viewport_rect().size
		assert(rect.position.x >= -1 and rect.position.y >= -1 and rect.end.x <= area.x + 1 and rect.end.y <= area.y + 1, "guide stays within the actual window")
		assert(rect.get_center().distance_to(area * .5) < 2, "responsive guide remains centred")
		_validate(title._guide)
		await capture("guide_%dx%d" % [dimensions.x, dimensions.y])
	title.queue_free()
	await process_frame
	root.size = Vector2i(1440, 900)
	var game := Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	game._show_station_guide("prepare", func(): pass)
	await process_frame
	_validate(game._guide_overlay)
	await capture("cooking_guide")
	game._close_station_guide()
	game.queue_free()
	await process_frame
	print("Motion typography: centred guide at three aspect ratios, bundled serif font and readable cooking guide passed")
	quit()

func _validate(node: Node) -> void:
	if (node is Label or node is Button) and node.is_visible_in_tree() and not node.text.is_empty():
		var font: Font = node.get_theme_font("font")
		assert(font.resource_path.ends_with("bree_serif_regular.ttf"), "buttons and labels use bundled game font")
		if node is Button:
			return
		var label := node as Label
		assert(label.get_theme_font("font").resource_path.ends_with("bree_serif_regular.ttf"), "guide uses bundled game font, not computer-dependent fallback")
		assert(label.get_line_count() * label.get_line_height() <= label.size.y + 3, "guide text fits vertically: %s" % label.text)
	for child in node.get_children():
		_validate(child)

func capture(name: String) -> void:
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

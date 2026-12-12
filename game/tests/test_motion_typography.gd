extends SceneTree
const Title = preload("res://scenes/title/title_screen.tscn")
const Game = preload("res://scenes/shift/shift_game.tscn")
var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# Exercise the export-only font adapter as well as the native guide.
	root.add_child(preload("res://scenes/web_support/font_compat.gd").new())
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
	game.session.station = "prepare"
	game._refresh()
	await process_frame
	var cooking = game._preparation_view
	for i in range(1, 4):
		var card: Control = cooking.view.get_node("Gestures/Card%d" % i)
		assert(card is NinePatchRect, "retain original contributor card frames")
		assert(card.get_node("Title").visible, "original action titles remain visible")
	for button in cooking.action_buttons.values():
		assert(button.flat and button.text.is_empty(), "retain original invisible mouse hit targets; no added small buttons")
	assert(cooking.view.get_node("Gestures/Card1/Gesture1").texture.resource_path.ends_with("cooking_motion/place.png"))
	assert(cooking.view.get_node("Gestures/Card3/GestureFist").texture.resource_path.ends_with("cooking_motion/roll.png"))
	assert(cooking.view.get_node("Game/OrderTicket").position == Vector2(7, 1), "keep original ticket position, including existing shared hanger offset")
	assert(cooking.view.get_node("Game/OrderTicket/Sauce").text == "Sweet Bean\nSauce", "sauce label keeps clear of the original checkbox")
	for label_name in ["Duck", "Hawthorn", "Cucumber", "Scallion", "Sauce"]:
		var label: Label = cooking.view.get_node("Game/OrderTicket/" + label_name)
		assert(label.get_theme_font("font") == preload("res://assets/fonts/bree_serif_regular.ttf"), "web ticket uses bundled Latin glyphs instead of SystemFont substitution")
		assert(label.get_line_height() <= 27, "symbol fallback must not inflate ordinary ticket line height")
	for i in range(4):
		var icon: TextureRect = cooking.view.get_node("Gestures/Card2/Gesture%d" % (i + 2))
		var caption: Label = cooking.view.get_node("Gestures/Card2/SideLabel%d" % (i + 1))
		assert(icon.get_rect().end.y + 4 <= caption.position.y, "ingredient art clears its caption")
		assert(is_equal_approx(icon.get_rect().get_center().x, caption.get_rect().get_center().x), "icon centred over its caption")
	await capture("cooking_labels")
	game.queue_free()
	await process_frame
	print("Motion typography: centred guide at three aspect ratios, bundled serif font and readable cooking guide passed")
	quit()

func _validate(node: Node) -> void:
	if (node is Label or node is Button) and node.is_visible_in_tree() and not node.text.is_empty():
		var font: Font = node.get_theme_font("font")
		if font is FontVariation:
			font = font.base_font
		assert(font.resource_path.ends_with("bree_serif_regular.ttf"), "buttons and labels use bundled game font")
		if node is Button:
			return
		var label := node as Label
		assert(font.resource_path.ends_with("bree_serif_regular.ttf"), "guide uses bundled game font, not computer-dependent fallback")
		assert(label.get_line_count() * label.get_line_height() <= label.size.y + 3, "guide text fits vertically: %s" % label.text)
	for child in node.get_children():
		_validate(child)

func capture(name: String) -> void:
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

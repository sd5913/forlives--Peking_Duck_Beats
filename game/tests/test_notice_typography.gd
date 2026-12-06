extends SceneTree
const Game = preload("res://scenes/shift/shift_game.tscn")
const Body = preload("res://assets/fonts/bree_serif_regular.ttf")
var game
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1440, 900)
	game = Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)
	game.session.accept_current()
	game._navigate("roast")
	game._refresh()
	game.show_camera_prompt()
	var first_hint = game._canvas.get_node_or_null("CameraFirstVisitHint")
	if is_instance_valid(first_hint) and first_hint.visible:
		failures += 1
		printerr("FAIL: first-visit hint overlaps the camera reminder")
	await inspect(game._camera_prompt, "camera_reminder")
	game._clear_camera_prompt()
	game._show_station_guide("roast", func(): pass)
	await inspect(game._guide_overlay, "roast_guide")
	game._close_station_guide()
	game._show_station_guide("prepare", func(): pass)
	await inspect(game._guide_overlay, "cooking_guide")
	game._close_station_guide()
	game._show_orders()
	await inspect(game._popup, "all_tickets")
	game._close_popup()
	game._pause()
	game.sync_pause_overlay()
	await inspect(game._pause_overlay, "pause_notice")
	game._pause()
	var profile: Dictionary = game.session.manager.get_order(game.session.manager.selected_order_id).get("guest_profile", {})
	game._show_expired_notice({"profile": profile})
	await inspect(game._expired_notice, "expired_notice")
	game.queue_free()
	await process_frame
	print("Notice typography: six live reminders use the bundled serif; %d failures" % failures)
	quit(0 if failures == 0 else 1)

func inspect(node: Node, name: String) -> void:
	for i in range(3):
		await process_frame
	verify(node)
	var folder := OS.get_environment("MAGIC_KITCHEN_SCREENSHOT_DIR")
	if not folder.is_empty() and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(folder)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(name + ".png"))

func verify(node: Node) -> void:
	if not is_instance_valid(node):
		failures += 1
		printerr("FAIL: expected notice was not created")
		return
	if (node is Label or node is Button) and node.visible and not node.text.is_empty():
		var font: Font = node.get_theme_font("font")
		if font is FontVariation:
			font = font.base_font
		if font != Body:
			failures += 1
			printerr("FAIL: inconsistent notice font: ", node.text)
		if node is Label and node.get_line_count() * node.get_line_height() > node.size.y + 2:
			failures += 1
			printerr("FAIL: notice text exceeds height: ", node.text)
	for child in node.get_children():
		verify(child)

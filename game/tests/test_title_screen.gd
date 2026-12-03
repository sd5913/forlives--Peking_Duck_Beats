extends SceneTree
## Full opening flow: cover -> start -> guide -> order station -> guest walk-in -> dialogue -> acceptance.
const TitleScreen = preload("res://scenes/title/title_screen.tscn")
const GAME_SCENE := "res://scenes/shift/shift_game.tscn"
const TITLE_ENTRY := "res://scenes/title/title_screen.tscn"
var title
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func fail(message: String) -> void:
	failures += 1
	print("FAIL: " + message)


func _run() -> void:
	root.content_scale_size = Vector2i(1440, 900)
	root.size = Vector2i(1440, 900)
	title = TitleScreen.instantiate()
	root.add_child(title)
	await process_frame

	# The second supplied image is the cover; the first supplies the button art.
	var cover: Texture2D = title._resolve_cover()
	if cover == null or not cover.resource_path.ends_with("HeCover_clean.png"):
		fail("cover must use the supplied second image")
	if title.language != "en":
		fail("cover must default to English")
	if not is_instance_valid(title._start_button):
		fail("start button missing")
	else:
		if not _uses_plate(title._start_button):
			fail("start button must use the supplied plaque")
		if title._start_button.position != Vector2(200, 500):
			fail("start button must match the reference placement")
	if is_instance_valid(title._guide):
		fail("guide must be hidden before Start")

	# Start opens the guide. Got it, and only Got it, enters the order page.
	title._on_start()
	if not is_instance_valid(title._guide):
		fail("guide did not open on Start")
	if title._guide_lines()[0].find("guest") < 0:
		fail("guide should explain the guest interaction")
	title._on_guide_ack()
	if not self.has_meta("mk_guest_intro"):
		fail("guest intro flag missing")
	if self.has_meta("mk_language"):
		fail("English-only build must not hand any language meta to the game")
	await process_frame
	await process_frame

	var game := current_scene
	if game == null or not game.has_method("_refresh"):
		fail("start did not switch to the game scene")
		_finish()
		return
	game.set_process(false)
	game.receiver.set_process(false)
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)

	# Initial order page: intro engaged, guest hidden, left rail empty.
	if game.language != "en":
		fail("game did not inherit the cover language, got %s" % game.language)
	if game.session.station != "order":
		fail("game did not land on the order station")
	if game.session.guest_intro_stage != "waiting":
		fail("guest intro must start in waiting; stage=%s" % game.session.guest_intro_stage)
	if game.session.guest_alpha != 0.0:
		fail("guest must be invisible during the first 2 seconds")
	var order_id: String = game.session.manager.selected_order_id
	if order_id.is_empty():
		fail("first order must exist before the guest arrives")
	# The first order is the all-trimmings classic, matching the cooking station ticket.
	var first_order: Dictionary = game.session.manager.get_order(order_id)
	if first_order.recipe_id != "classic":
		fail("first order must be the all-ingredient classic, got %s" % first_order.recipe_id)
	var first_ids := []
	for item in first_order.ingredients:
		first_ids.append(item.id)
	for wanted in ["duck_meat", "cucumber", "scallion", "hawthorn", "sweet_sauce", "wrapper"]:
		if not first_ids.has(wanted):
			fail("first order is missing ingredient %s" % wanted)

	# Wait 2s, fade in 1.8s, gaze 1s -> speaking.
	for i in range(40):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "fading_in":
		fail("after 2s the guest should be fading in")
	for i in range(20):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "fading_in":
		fail("fade-in should be slower (still fading after 1s)")
	for i in range(16):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "gazing" or game.session.guest_alpha != 1.0:
		fail("guest should be fully visible while gazing")
	for i in range(20):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "speaking":
		fail("guest should start speaking after the 1s pause")
	game._refresh()
	if not game._order_view.buttons.has("guest_advance"):
		fail("dialogue click target missing")
	if game._order_view.buttons.has("accept"):
		fail("accept plaque must not appear before the last line")
	if not is_instance_valid(game._order_view._guest_picture):
		fail("guest portrait not drawn")
	else:
		var guest_tex: Texture2D = game._order_view._guest_picture.texture
		if guest_tex == null or not guest_tex.resource_path.ends_with("guest_girl.png"):
			fail("guest must use the extracted girl cut-out, got %s" % (guest_tex.resource_path if guest_tex != null else "null"))
		if not is_equal_approx(game._order_view._guest_picture.modulate.a, 1.0):
			fail("guest portrait should be fully opaque while speaking")
		if not is_equal_approx(game._order_view._guest_picture.position.x, 780.0):
			fail("guest portrait is off its fixed position")
	# Background plate must be the cleaned one; the baked-in pair is gone.
	var bg_found := false
	for node in game._order_view.get_children():
		if node is TextureRect and node.texture != null and node.texture.resource_path.ends_with("order_counter_background_clean.png"):
			if is_equal_approx(node.position.x, 0.0) and node.size.x >= 1536.0:
				bg_found = true
	if not bg_found:
		fail("order counter must use the cleaned background plate")
	# The editable layout scene must expose the four draggable anchors.
	if not is_instance_valid(game._order_view._layout):
		fail("editable layout scene was not loaded")
	else:
		for anchor in ["Background", "Brand", "Guest", "SpeechPanel"]:
			var node: Node = game._order_view._layout.get_node_or_null(NodePath(anchor))
			if not (node is Control):
				fail("layout anchor missing: " + anchor)

	# Click through every line: dialogue stops on the last one, order still pending.
	var total_lines: int = game.session.guest_intro_lines.size()
	if total_lines < 3:
		fail("guest dialogue is too short")
	for i in range(total_lines):
		if game.session.manager.get_order(order_id).status == "accepted":
			fail("order accepted before the Confirm Order button")
		game._advance_guest_line()
	if game.session.guest_intro_stage != "await_confirm":
		fail("dialogue should stop on the last line, stage=%s" % game.session.guest_intro_stage)
	if game.session.guest_intro_line != total_lines - 1:
		fail("dialogue did not stop on the final line")
	game._refresh()
	if not game._order_view.buttons.has("accept"):
		fail("accept plaque missing after the last line")
	var plaque_text := _button_caption(game._order_view.buttons.get("accept"))
	if plaque_text != "Confirm Order" and plaque_text != "确认接单":
		fail("plaque should read Confirm Order before clicking, got %s" % plaque_text)
	if game._order_view.buttons["accept"].disabled:
		fail("accept plaque should be clickable before confirming")
	# The large request panel must be gone for good.
	if labels_of(game._order_view).find("One duck wrap, please!") >= 0:
		fail("large request panel should not be drawn")
	if not is_instance_valid(game._order_view._guest_picture):
		fail("guest should remain visible while waiting for Confirm Order")

	# Confirm: plaque switches to "Order accepted", the guest's own ticket shows,
	# no other queued tickets appear, and the guest fades out 1.5s later.
	game._confirm_guest_order()
	if game.session.guest_intro_stage != "accepted_wait":
		fail("confirm should start the accepted wait")
	var bound: Dictionary = game.session.manager.get_order(order_id)
	if bound.status != "accepted":
		fail("Confirm Order did not bind the shared order")
	if bound.get("portrait", "") != game.session.guest_intro_order_id and bound.portrait.is_empty():
		fail("accepted order lost its customer")
	game._refresh()
	if not game._order_view.buttons.has("accept"):
		fail("accepted-state plaque missing after clicking Confirm Order")
	if not game._order_view.buttons["accept"].disabled:
		fail("accepted plaque should be disabled")
	var done_caption := _button_caption(game._order_view.buttons.get("accept"))
	if done_caption != "Order accepted" and done_caption != "已接单":
		fail("accepted plaque should read Order accepted, got %s" % done_caption)
	var ticket_found := false
	for node in game._order_view.get_children():
		if node is Label and node.text.find("Order 01") >= 0:
			ticket_found = true
	if not ticket_found:
		fail("guest-linked order ticket not visible on the rail")
	# Only the guest-linked order is on screen; other queue tickets stay hidden.
	for key in game._order_view.buttons.keys():
		if key.begins_with("ticket_"):
			fail("unexpected queued ticket %s during intro" % key)
	if not is_instance_valid(game._order_view._guest_picture):
		fail("guest should still be on screen during the 2s wait")
	if not game._order_view.time_labels.has("intro_strip"):
		fail("accepted-order reminder missing")
	# The reminder starts at the former speech bubble spot, upper-right of the guest.
	if not is_instance_valid(game._order_view._reminder):
		fail("reminder container missing")
	else:
		var speech_node: Control = game._order_view._layout.get_node("SpeechPanel") as Control
		if not is_equal_approx(game._order_view._reminder.position.x, speech_node.position.x):
			fail("reminder should start at the speech bubble spot")
		if game._order_view._reminder.size.y >= 200.0:
			fail("reminder should be shorter than the old bottom strip")

	for i in range(39):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "accepted_wait":
		fail("guest should not fade before 2s after the ticket appears")
	if not is_equal_approx(game.session.intro_reminder_progress, 0.0):
		fail("reminder should stay put during the 2s display")
	game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "fading_out":
		fail("guest should begin fading out 2s after the ticket appears")
	# Mid-retract: the reminder has moved toward the left ticket clock and dimmed.
	for i in range(8):
		game.session.advance_intro(0.05)
	game._order_view.sync_order_reminder()
	if game.session.intro_reminder_progress <= 0.0 or game.session.intro_reminder_progress >= 1.0:
		fail("reminder should be mid-retract")
	if not is_instance_valid(game._order_view._reminder) or game._order_view._reminder.modulate.a >= 1.0:
		fail("reminder should dim while retracting")
	for i in range(8):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "plaque_hide_wait" or game.session.guest_alpha != 0.0:
		fail("guest should be gone; the plaque-hold window starts when the fade ends")
	if not is_equal_approx(game.session.intro_reminder_progress, 1.0):
		fail("reminder should be fully retracted when the plaque hold starts")
	game._refresh()
	if is_instance_valid(game._order_view._guest_picture):
		fail("intro portrait layer should be removed after the guest leaves")
	if is_instance_valid(game._order_view._reminder):
		fail("reminder should disappear once fully retracted")
	# The right-side accept plaque lingers for 1s after the retract completes.
	if not game._order_view.buttons.has("accept"):
		fail("accept plaque should remain during the 1s post-retract hold")
	var hold_caption := _button_caption(game._order_view.buttons.get("accept"))
	if hold_caption != "Order accepted" and hold_caption != "已接单":
		fail("held plaque should still read Order accepted, got %s" % hold_caption)
	if labels_of(game._order_view).find("Order 01") < 0:
		fail("accepted ticket must stay on the rail during the plaque hold")
	for i in range(19):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "plaque_hide_wait":
		fail("accept plaque should still be holding just before the 1s elapses")
	game._refresh()
	if not game._order_view.buttons.has("accept"):
		fail("accept plaque must not hide before the 1s hold completes")
	for i in range(2):
		game.session.advance_intro(0.05)
	if game.session.guest_intro_stage != "done":
		fail("guest intro should settle into done after the 1s plaque hold")
	game._refresh()
	# Hold over: the plaque hides, but the accepted ticket stays on the rail.
	if game._order_view.buttons.has("accept"):
		fail("accept plaque should hide once the 1s hold completes")
	var rail_text := labels_of(game._order_view)
	if rail_text.find("Order 01") < 0:
		fail("accepted ticket must remain on the rail after the guest leaves")
	if not is_equal_approx(game.session.manager.get_order(order_id).remaining_seconds, float(game.session.rules.patience_seconds)):
		fail("patience clock must stay frozen through the intro")

	# Project entry still points at the title screen; no focus auto-pause.
	var setting: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if setting != TITLE_ENTRY:
		fail("project entry scene is not the cover")
	game._on_focus_lost()
	if game.session.paused:
		fail("focus loss must not pause the shift")
	_finish()


func labels_of(node: Node) -> String:
	var text: String = ""
	if node is Label:
		text += node.text + "\n"
	if node is Button and not node.text.is_empty():
		text += node.text + "\n"
	for child in node.get_children():
		text += labels_of(child)
	return text


func _find_text(node: Node, text: String) -> Label:
	if node is Label and node.text == text:
		return node
	for child in node.get_children():
		var found := _find_text(child, text)
		if found != null:
			return found
	return null


func _uses_plate(node: Node) -> bool:
	for child in node.get_children():
		if child is TextureRect and child.texture != null and child.texture.resource_path.ends_with("start_game_button.png"):
			return true
	return false


func _button_caption(node: Node) -> String:
	if node == null:
		return ""
	if node is Button and not node.text.is_empty():
		return node.text
	for child in node.get_children():
		if child is Label:
			return child.text
	return ""


func _has_chinese_label(node: Node) -> bool:
	if node is Label and node.text.contains("顾客"):
		return true
	for child in node.get_children():
		if _has_chinese_label(child):
			return true
	return false


func _finish() -> void:
	print("Opening flow: cover/guide/walk/dialogue/accept checks; %d failures" % failures)
	quit(0 if failures == 0 else 1)

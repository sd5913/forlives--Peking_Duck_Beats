extends SceneTree
## Expiry modal: an expired ticket raises the guest's angry face, plays the
## bad-news cue, freezes the shift while it is read, and returns to the counter.

const GAME := preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)

	var cues: Array = []
	game.audio.cue_played.connect(func(cue: String): cues.append(cue))

	assert(game.session.accept_current(), "ticket accepted")
	var id: String = game.session.manager.selected_order_id
	# What this ticket's guest should look like when the patience runs out.
	var ordered_angry: String = str(game.session.manager.get_order(id).get("guest_profile", {}).get("expressions", {}).get("angry", ""))
	game._navigate("roast")
	assert(game.session.station == "roast", "on the roasting station")

	var patience := float(game.session.rules.patience_seconds)
	game.session.advance_time(patience + 2.0)
	assert(game.session.manager.get_order(id).status == "expired", "ticket expired")
	assert(not game.expired_notice_open(), "the modal is raised by the frame loop, not the manager")

	game._process(0.016)
	assert(game.expired_notice_open(), "expiry opens a modal")
	assert("angry" in cues, "the bad-news cue plays")
	var notice: Control = game._expired_notice
	assert(notice.get_parent() == game, "the modal sits above the canvas, so a view refresh cannot drop it")
	var panel: Control = notice.get_node_or_null("ExpiredPanel")
	assert(panel != null, "the modal has a paper panel")
	var portrait: TextureRect = panel.get_node_or_null("AngryGuest")
	assert(portrait != null and portrait.texture != null, "the guest's angry face is shown")
	assert(_texture_path(portrait.texture).contains("angry"), "the portrait is the angry expression, not a neutral one")
	assert(_texture_path(portrait.texture) == ordered_angry, "the portrait belongs to the ticket that expired, not to another guest")
	var title: Label = panel.get_node_or_null("ExpiredTitle")
	assert(title != null and title.text == "Order Expired", "the heading states what happened")
	assert(title.clip_text == false, "the heading must not be clipped away")
	assert(title.get_theme_font_size("font_size") >= 40, "the heading is large")
	assert(title.get_theme_font("font") is FontVariation, "the heading is emboldened")
	# The face carries the guest; no name or ticket id repeats next to it.
	for node in panel.get_children():
		if node is Label and node != title:
			assert(not node.text.contains("·"), "no ticket id or guest name line under the heading")
			assert(not node.text.contains("Lin"), "no guest name in the modal")
	var back: Button = panel.get_node_or_null("ExpiredBackButton")
	assert(back != null, "the modal has a way back")
	assert(_is_dark(back.get_theme_color("font_color")), "the button caption is ink, not white")
	assert(_is_dark(back.get_theme_color("font_focus_color")), "a focused button keeps the ink caption")
	assert(back.get_theme_font("font") == game._serif_font, "the button uses the same serif as the heading")

	# Reading the modal must not cost the next ticket its patience.
	var before: float = game.session.manager.elapsed_seconds
	game._process(2.0)
	game._process(2.0)
	assert(is_equal_approx(game.session.manager.elapsed_seconds, before), "the shift clock is frozen while the modal is open")

	# A second expiry waits its turn instead of stacking another window.
	game.session.manager.order_expired.emit("Order 99")
	game._process(0.016)
	assert(is_instance_valid(game._expired_notice) and game._expired_notice == notice, "a second expiry does not stack a second modal")
	assert(game._expired_queue.size() == 1, "the second expiry is queued")

	# The button sends the player back to the counter.
	back.pressed.emit()
	assert(not game.expired_notice_open(), "the modal closes")
	assert(game.session.station == "order", "the player lands on the Order Station")

	# The queued expiry opens after the first one is acknowledged.
	game._process(0.016)
	assert(game.expired_notice_open(), "the queued expiry is shown next")
	game._dismiss_expired_notice()

	# A paused shift defers the modal until play resumes.
	game.session.set_paused(true)
	game.session.manager.order_expired.emit("Order 98")
	game._process(0.016)
	assert(not game.expired_notice_open(), "a paused shift does not open the modal")
	game.session.set_paused(false)
	game._process(0.016)
	assert(game.expired_notice_open(), "the modal opens once play resumes")

	# Restarting the shift drops anything still queued.
	game.session.manager.order_expired.emit("Order 97")
	game._restart()
	assert(not game.expired_notice_open() and game._expired_queue.is_empty(), "restart clears the modal and its queue")

	# Every guest in the library must raise their own angry face, not a shared one.
	for guest in game.session.guest_library.get("guests", []):
		if not bool(guest.get("enabled", true)):
			continue
		var expected: String = str(guest.get("expressions", {}).get("angry", ""))
		assert(not expected.is_empty(), "guest %s has an angry texture" % guest.id)
		game._show_expired_notice({"id": "MK-000", "profile": guest.duplicate(true)})
		var shown: TextureRect = game._expired_notice.get_node("ExpiredPanel").get_node_or_null("AngryGuest")
		assert(shown != null, "guest %s shows a portrait" % guest.id)
		assert(_texture_path(shown.texture) == expected, "guest %s portrait matches its own angry texture (%s vs %s)" % [guest.id, _texture_path(shown.texture), expected])
		game._dismiss_expired_notice()

	game.queue_free()
	await process_frame
	print("Expired order modal: heading, ink button, per-guest angry portrait, bad-news cue, frozen clock, queue and restart passed")
	quit()


## AtlasTexture (guest 2-4) keeps the file path on its atlas, not on itself.
func _texture_path(texture: Texture2D) -> String:
	if texture is AtlasTexture:
		return texture.atlas.resource_path
	return texture.resource_path if texture != null else ""


func _is_dark(color: Color) -> bool:
	return color.get_luminance() < 0.35

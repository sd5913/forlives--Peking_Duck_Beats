
extends "res://scenes/serve_station/serve_station.gd"

## Bind the contributor's serving artwork to the existing shift result and clock.

const Guest = preload("res://scenes/actors/guest_component.gd")

var host: Control
var session: Node
var pause_button: BaseButton


func _ready() -> void:
	# Disable standalone demo shortcuts during the actual shift.
	set_process_unhandled_key_input(false)

	base_customer_position = customer.position
	base_customer_size = customer.size

	go_back_button.pressed.connect(func(): host._return_to_work())

	# Support both Pause and Pause2, including TextureButton.
	pause_button = get_node_or_null("Pause") as BaseButton

	if pause_button == null:
		pause_button = get_node_or_null("Pause2") as BaseButton

	if pause_button != null:
		pause_button.pressed.connect(func(): host._pause())

	for node in find_children("*", "TextureRect", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func initialize(shared_host: Control) -> void:
	host = shared_host
	session = host.session
	for score in [order_score, roasting_score, cooking_score, total_score_label]:
		score.add_theme_font_override("font", host._serif_font)

	# Match the Serve Station's 1440 x 900 design resolution.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(1440, 900)

	$Background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	$Background.stretch_mode = TextureRect.STRETCH_SCALE

	# Preserve compatibility with both pause button names.
	if pause_button == null:
		pause_button = get_node_or_null("Pause") as BaseButton

	if pause_button == null:
		pause_button = get_node_or_null("Pause2") as BaseButton

	# Keep the position and size configured in the Godot scene.
	if pause_button != null:
		pause_button.tooltip_text = host._t(
			"Pause / resume (Esc)",
			"暂停／继续（Esc）"
		)

	go_back_button.tooltip_text = host._t(
		"Return to Order Station",
		"返回点单台"
	)

	var result: Dictionary = session.rating
	var ticket: Dictionary = result.order
	var profile: Dictionary = ticket.get("guest_profile", {})

	# Identify the actual guest associated with this order.
	# Only Guest 001 uses the special angry texture correction.
	current_guest_id = str(profile.get("id", ""))

	# Load the corresponding expressions for the current guest.
	var expressions: Dictionary = profile.get("expressions", {})

	for state in ["observe", "happy", "normal", "angry"]:
		var path: String = str(expressions.get(state, ""))

		if not path.is_empty() and ResourceLoader.exists(path):
			set(state + "_texture", Guest.texture_for(profile, state))

	# Keep the contributor's illustrated easel and paper, replacing only its sample content.
	var paper: TextureRect = $OrderTicket
	var fill := AtlasTexture.new()
	fill.atlas = paper.texture
	fill.region = Rect2(105, 252, 60, 8)
	host._picture(paper, fill, Rect2(54, 46, 151, 218), false)
	paper.get_child(paper.get_child_count() - 1).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var receipt := Control.new()
	receipt.name = "LiveOrderReceipt"
	receipt.position = Vector2(53, 46)
	receipt.size = Vector2(151, 218)
	paper.add_child(receipt)
	var title: Label = host._label(receipt, result.order_id, Rect2(0, 0, 151, 24), 15)
	title.add_theme_font_override("font", host._serif_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rows: Array = [{"id": "wrap", "text": "Peking Duck\nWrap × 1"}]
	for item in ticket.ingredients:
		if item.id == "wrapper":
			continue
		rows.append({"id": item.id, "text": "%s × %d" % [session.manager.catalog.ingredients[item.id][host.language], int(item.quantity)]})
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 26.0 if i == 0 else 64.0 + (i - 1) * 28.0
		if host._textures.has(row.id):
			host._picture(receipt, host._textures[row.id], Rect2(0, y, 33, 28))
		var label: Label = host._label(receipt, row.text, Rect2(38, y, 113, 38 if i == 0 else 28), 12)
		label.add_theme_font_override("font", host._serif_font)

	# Refresh the base customer layout after sizing the scene.
	base_customer_position = customer.position
	base_customer_size = customer.size

	refresh_result()


func refresh_result() -> void:
	var result: Dictionary = session.rating
	var stage: int = host._rating_stage()

	order_score.text = str(roundi(float(result.wait_score))) if stage >= 1 else "—"
	roasting_score.text = str(result.roast_score) if stage >= 2 else "—"
	cooking_score.text = str(result.prep_score) if stage >= 3 else "—"

	total_score_label.text = "%d / 100" % int(result.total)
	total_score_label.visible = stage == 4

	customer_comment.visible = stage == 4
	coins_reward.visible = stage == 4

	scoring_finished = stage == 4

	go_back_button.visible = scoring_finished
	go_back_button.disabled = not session.can_return()

	if stage < 4:
		show_customer("observe")

	elif result.reaction == "Happy":
		show_customer("happy")
		customer_comment.texture = high_comment_texture
		coins_reward.texture = coins_high_texture

	elif result.reaction == "Satisfied":
		show_customer("normal")
		customer_comment.texture = medium_comment_texture
		coins_reward.texture = coins_medium_texture

	else:
		show_customer("angry")
		customer_comment.texture = low_comment_texture
		coins_reward.texture = coins_low_texture

	if session.paused:
		host._label(
			self,
			host._t(
				"PAUSED · Esc to resume",
				"已暂停 · Esc 继续"
			),
			Rect2(524, 24, 640, 62),
			30,
			Color("fff1cb")
		)

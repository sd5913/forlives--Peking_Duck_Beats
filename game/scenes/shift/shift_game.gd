extends Control
## Shared station shell; original contributor scenes remain independently editable.
const Session = preload("res://scenes/shift/shift_session.gd")
const ApprovedOrderScene = preload("res://scenes/shift/order_station.tscn")
const ApprovedOrderView = preload("res://scenes/shift/approved_order_view.gd")
const PreparationScene = preload("res://scenes/preparation_handoff/preparation_station.tscn")
const RoastingScene = preload("res://scenes/roasting/roasting_station.tscn")
const ServeScene = preload("res://scenes/serve_station/serve_station.tscn")
const SharedServe = preload("res://scenes/serve_station/shared_serve.gd")
const ShiftAudio = preload("res://scenes/shift/shift_audio.gd")
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
const HandPreview = preload("res://scenes/shift/hand_preview.gd")
const SharedRhythm = preload("res://scenes/rhythm/shared_rhythm.gd")
const SharedRoastRhythm = preload("res://scenes/rhythm/shared_roast.gd")
const StationPulse = preload("res://scenes/shift/station_pulse.gd")
const CameraSpotlight = preload("res://scenes/shift/camera_spotlight.gd")
const GuestComponent = preload("res://scenes/actors/guest_component.gd")
@export var roast_rhythm_enabled := true
const RhythmClock = preload("res://scenes/rhythm/rhythm_clock.gd")
@export var rhythm_cooking_enabled := true
var rhythm_clock := RhythmClock.new()
const DESIGN_SIZE := Vector2(1440, 900)
## The roasting station's pause control is the shared reference: a transparent
## hit area placed over the wooden pause plaque baked into the common top bar.
## Every station reuses this one so the icon, size and position always match.
const PAUSE_SOURCE_RECT := Rect2(1465, 14, 64, 64)
const SOURCE_VIEW_SIZE := Vector2(1536, 1024)
@export_enum("order", "roast", "prepare") var preview_station := "order"
const INK := Color("542c14")
const PAPER := Color("ffedc0")
const GOLD := Color("df9b3e")
const FOOD_FILES := {"duck_meat": "sliced_duck", "hawthorn": "hawthorn_strips", "scallion": "scallions", "cucumber": "cucumber", "sweet_sauce": "sweet_bean_sauce"}
var session := Session.new()
var receiver := Receiver.new()
var audio := ShiftAudio.new()
var language := "en"
var _canvas: Control
var _body: Control
var _order_view: Control
var _preparation_view: Control
var _serving_view: Control
var _roasting_view: Control
var preparation_highlight := -1
var _font := SystemFont.new()
var _textures: Dictionary = {}
var _dirty := true
var _refresh_elapsed := 0.0
var _popup: PanelContainer
var _popup_scrim: ColorRect
var _popup_clocks: Dictionary = {}
var _key_holds: Dictionary = {}
var _sauce_mouse_held := false
var _camera_line: Label
var _last_signature := ""
var _roast_camera_hint_seen := false
var _roast_camera_hint_visible := false
var _header_buttons: Dictionary = {}
var _pause_overlay: Control
var _guide_overlay: Control
## Dashed frame over the tab the player should open next. Rebuilt only when the
## recommended station changes, so the pulse animation never restarts.
var _station_pulse: Control
var _station_hint_target := ""
## Dashed frame over the cooking station's Start Game button. Only a manual visit
## needs it; the roasting hand-off starts the round on its own.
var _start_pulse: Control
## Dim layer that spotlights the camera button, plus the reminder shown when the
## player tries to start the roasting game without a live feed.
var _camera_spotlight: Control
var _camera_prompt: Control
var _camera_prompt_until := 0
## Why the reminder is up: "open" (camera off) or "starting" (worker booting).
var _camera_prompt_reason := ""
## Modal shown when a ticket runs out of patience: the guest's angry face, the
## bad-news cue, and one button back to the counter. Queued so two expiries in the
## same frame do not stack windows.
var _expired_notice: Control
var _expired_queue: Array = []
## Shift the queued expiries belong to; a restart invalidates them.
var _expired_shift_id := -1
## The roasting mini-game is gesture-only, so it waits for a live camera feed.
## Turn this off to fall back to the action cards / keyboard during a demo.
@export var require_camera_for_roast := true
var _pause_button: Button
var _serif_font: Font
var _serif_bold: FontVariation
var _hand_preview: Control
var _camera_feedback: Label
## Plate behind the framing coaching line, plus the state it currently mirrors.
var _proximity_box: StyleBoxFlat
var _feedback_tone := ""
var _rail_clocks: Dictionary = {}
var _oven_clocks: Dictionary = {}
var _oven_bars: Dictionary = {}
var _ticket_clock: Label


func _ready() -> void:
	session.rhythm_enabled = rhythm_cooking_enabled
	session.roast_rhythm_enabled = rhythm_cooking_enabled and roast_rhythm_enabled
	# Static editor nodes are layout templates; live controls bind the shared session.
	var editor_layout := get_node_or_null("EditorLayout")
	if editor_layout != null:
		remove_child(editor_layout)
		editor_layout.free()
	_font.font_names = PackedStringArray(["Arial Unicode MS", "Noto Sans CJK SC", "Microsoft YaHei", "Arial"])
	_font.allow_system_fallback = OS.get_name() != "macOS"
	_load_art()
	session.name = "ShiftSession"
	add_child(session)
	if preview_station in ["roast", "prepare"]:
		session.station = preview_station
	receiver.name = "GestureReceiver"
	add_child(receiver)
	receiver.gate.stable_seconds = float(session.rules.gesture_stable_seconds)
	receiver.gate.release_seconds = float(session.rules.gesture_release_seconds)
	receiver.gesture_triggered.connect(_receive_gesture)
	receiver.stroke_triggered.connect(_receive_stroke)
	receiver.cooking_triggered.connect(_receive_cooking)
	receiver.sauce_hold_sample.connect(_receive_sauce_hold)
	receiver.status_changed.connect(func(_status): _dirty = true)
	receiver.hand_changed.connect(_on_hand_changed)
	receiver.hands_changed.connect(_on_hands_changed)
	session.changed.connect(func(): _dirty = true)
	# An expired ticket gets its own modal, so the guest's reaction is not buried
	# in the one-line notice strip.
	if not session.manager.order_expired.is_connected(_on_order_expired):
		session.manager.order_expired.connect(_on_order_expired)
	audio.name = "ShiftAudio"
	add_child(audio)
	audio.initialize(self)
	add_child(rhythm_clock)
	rhythm_clock.initialize(self)
	# English-only build; no language meta is read or applied.
	language = "en"
	receiver.set_language(language)
	session.set_language(language)
	# The title screen hands the chosen scoring profile over through scene meta.
	# Unknown or missing values keep whatever data/shift_rules.json defaults to.
	if get_tree().has_meta("mk_scoring_mode"):
		session.set_scoring_mode(str(get_tree().get_meta("mk_scoring_mode")))
		get_tree().remove_meta("mk_scoring_mode")
	# Only the title-screen entry starts the guest arrival performance.
	if get_tree().has_meta("mk_guest_intro"):
		get_tree().remove_meta("mk_guest_intro")
		session.begin_guest_intro(language)
	_canvas = Control.new()
	_canvas.size = DESIGN_SIZE
	add_child(_canvas)
	resized.connect(_fit)
	# Focus loss must not pause the shift; only the pause button / Esc toggles it.
	# Keep the connection solely to drop held input state when the window loses focus.
	get_window().focus_exited.connect(_on_focus_lost)
	_fit()
	_refresh()


func _on_hand_changed(points: Array) -> void:
	if is_instance_valid(_hand_preview):
		_hand_preview.set_gesture(receiver.latest_number, receiver.hand_side)
		_hand_preview.set_landmarks(points)


func _on_hands_changed(hands: Array) -> void:
	# Only the cooking station's two-hand fold needs a second skeleton; the
	# roasting board stays a single-hand preview.
	if not is_instance_valid(_hand_preview) or session.station != "prepare":
		return
	_hand_preview.set_second_hand(hands[1] if hands.size() > 1 else [])


func _add_hand_preview() -> void:
	_hand_preview = HandPreview.new()
	_hand_preview.name = "HandSkeletonPreview"
	# Grow the circle about its original center; the hand remains fixed in pixels.
	_hand_preview.position = Vector2(1082.25, 122.25)
	_hand_preview.size = Vector2(195.5, 195.5)
	# The roasting board has no finger map any more, so its circle mirrors the real
	# hand; the cooking station keeps the canned 1-5 poses that match its cards.
	_hand_preview.live = session.station in ["roast", "prepare"]
	_hand_preview.set_gesture(receiver.latest_number, receiver.hand_side)
	_hand_preview.set_landmarks(receiver.hand_landmarks)
	_canvas.add_child(_hand_preview)


func _add_shared_header_controls(with_station_actions: bool) -> void:
	# English-only build: no language switch in the shared header.
	# Result screens have no work actions. Ordering needs tickets, not a camera;
	# reserve the camera slot so the remaining controls never move between views.
	if not with_station_actions:
		return
	for entry in [["order", "Order Station", 362], ["roast", "Roasting Station", 634], ["prepare", "Cooking Station", 910]]:
		var destination: String = entry[0]
		var rect := _source_rect_to_canvas(Rect2(entry[2], 8, 248, 72))
		rect.position.x -= 10.0
		var tab := _button(_canvas, entry[1], rect, func(): _navigate(destination), not session.can_interact(), session.station == destination)
		tab.name = "HeaderNav" + destination.capitalize()
		tab.add_theme_font_override("font", _serif_font)
		_header_buttons["nav_" + destination] = tab
	var camera_label := _t("Restart Camera", "重启摄像头") if receiver.camera_pid > 0 else _t("Start Camera", "开启摄像头")
	# Two actions side by side, centred in the 88px header band. Camera gets the
	# wider slot: "Restart Camera" is the longest caption and must fit fully.
	# Nudged right so the pair clears the last nav tab (~1085 in canvas space).
	# Leave a gap before the shared pause button at the right edge.
	var action_y := 25.0
	if session.station in ["roast", "prepare"]:
		_header_buttons["camera"] = _button(_canvas, camera_label, Rect2(1080, action_y, 155, 38), _on_header_camera)
		_header_buttons["camera"].name = "HeaderStartCamera"
		_header_buttons["camera"].add_theme_font_override("font", _serif_font)
		_header_buttons["camera"].add_theme_font_size_override("font_size", 16)
		_header_buttons["camera"].size = Vector2(155, 38)
	_header_buttons["tickets"] = _button(_canvas, _t("All Tickets", "全部订单"), Rect2(1240, action_y, 120, 38), _show_orders, not session.can_interact())
	_header_buttons["tickets"].name = "HeaderAllTickets"
	_header_buttons["tickets"].add_theme_font_override("font", _serif_font)
	_header_buttons["tickets"].add_theme_font_size_override("font_size", 16)
	_header_buttons["tickets"].size = Vector2(120, 38)
	if session.station in ["roast", "prepare"]:
		_camera_feedback = _label(_canvas, "", Rect2(1080, 80, 340, 40), 17, PAPER)
		_camera_feedback.name = "LiveCameraStatus"
		_camera_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_camera_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_camera_feedback.add_theme_font_size_override("font_size", 15)
		_camera_feedback.add_theme_font_override("font", _serif_font)
		_camera_feedback.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.01))
		_camera_feedback.add_theme_constant_override("shadow_offset_x", 1)
		_camera_feedback.add_theme_constant_override("shadow_offset_y", 1)
		_camera_feedback.mouse_filter = Control.MOUSE_FILTER_PASS
		# Coaching lines carry real words, so they get a plate behind them: gold on
		# dark wood alone is too quiet to spot mid-round.
		_proximity_box = StyleBoxFlat.new()
		_proximity_box.bg_color = Color(0.18, 0.06, 0.02, 0.86)
		_proximity_box.border_color = Color(0.87, 0.61, 0.24, 0.75)
		_proximity_box.set_border_width_all(1)
		_proximity_box.set_corner_radius_all(7)
		_proximity_box.content_margin_left = 10
		_proximity_box.content_margin_right = 10
		_feedback_tone = ""
		_refresh_camera_feedback()
	if session.station == "roast" and _roast_camera_hint_visible and _camera_prompt_until <= Time.get_ticks_msec():
		_header_buttons["camera"].modulate = Color(1.20, 1.15, 0.72)
		var hint_panel := Panel.new()
		hint_panel.name = "CameraFirstVisitHint"
		hint_panel.position = Vector2(1080, 82)
		hint_panel.size = Vector2(350, 38)
		hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hint_bg := StyleBoxFlat.new()
		hint_bg.bg_color = Color(0.28, 0.11, 0.03, 0.91)
		hint_bg.border_color = Color("ffd06f")
		hint_bg.set_border_width_all(2)
		hint_bg.set_corner_radius_all(7)
		hint_panel.add_theme_stylebox_override("panel", hint_bg)
		_canvas.add_child(hint_panel)
		var hint := _label(hint_panel, _t("First visit: click Start Camera", "首次进入：点击开启摄像头"), Rect2(8, 4, 334, 30), 16, PAPER)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _on_header_camera() -> void:
	if _popup_open() or session.station not in ["roast", "prepare"]:
		return
	_roast_camera_hint_visible = false
	var hint := _canvas.get_node_or_null("CameraFirstVisitHint")
	if hint != null:
		_canvas.remove_child(hint)
		hint.queue_free()
	receiver.restart_camera()
	_dirty = true


func _refresh_camera_feedback() -> void:
	if is_instance_valid(_camera_feedback):
		var prompted: bool = _camera_prompt_until > Time.get_ticks_msec()
		# Framing coaching outranks the neutral status: if the hand is out of
		# frame or badly placed, that is the only thing worth saying.
		var proximity := receiver.proximity_status()
		_camera_feedback.visible = not (session.station == "roast" and _roast_camera_hint_visible) and not prompted
		_camera_feedback.text = receiver.preview_status() if proximity.is_empty() else proximity
		_camera_feedback.add_theme_color_override("font_color", PAPER if proximity.is_empty() else GOLD)
		if proximity != _feedback_tone:
			_feedback_tone = proximity
			if proximity.is_empty() or _proximity_box == null:
				_camera_feedback.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			else:
				_camera_feedback.add_theme_stylebox_override("normal", _proximity_box)
		_camera_feedback.tooltip_text = receiver.status
	if _header_buttons.has("camera"):
		var camera_button: Button = _header_buttons["camera"]
		var starting := receiver.camera_starting()
		# The click must visibly land: while the worker imports MediaPipe the only
		# honest label is "Starting…", otherwise the level looks frozen.
		camera_button.text = "Starting…" if starting else ("Restart Camera" if receiver.camera_pid > 0 else "Start Camera")
		camera_button.disabled = starting or not session.can_interact()
		camera_button.tooltip_text = receiver.status


func _load_art() -> void:
	_serif_font = load("res://assets/fonts/bree_serif_regular.ttf") as Font
	for key in ["kitchen_background", "navigation_paper_frame", "navigation_selected_frame", "parchment_panel", "order_main_frame", "order_mini_frame"]:
		_textures[key] = load("res://assets/ui/cooking_station/%s.png" % key)
	for key in FOOD_FILES:
		_textures[key] = load("res://assets/ui/food/%s.png" % FOOD_FILES[key])
	_textures["portraits"] = load("res://assets/ui/orders/customer_portraits.png")
	_textures["wrap"] = load("res://assets/ui/food/duck_wrap.png")
	for number in range(6):
		_textures["hand_%d" % number] = load("res://assets/ui/gestures/%s.png" % ("fist" if number == 0 else "number_%d" % number))


func _fit() -> void:
	if not is_instance_valid(_canvas):
		return
	var design_size := _canvas.size
	var factor := minf(size.x / design_size.x, size.y / design_size.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - design_size * factor) / 2.0
	if is_instance_valid(_popup):
		_popup.scale = Vector2.ONE * factor
		_popup.position = (size - _popup.size * factor) / 2.0
	if is_instance_valid(_expired_notice):
		_expired_notice.scale = Vector2.ONE * factor
		_expired_notice.position = (size - _expired_notice.size * factor) / 2.0


func _fit_source_view(view: Control, source_size: Vector2) -> void:
	view.pivot_offset = Vector2.ZERO
	view.scale = Vector2(DESIGN_SIZE.x / source_size.x, DESIGN_SIZE.y / source_size.y)


func _source_rect_to_canvas(rect: Rect2) -> Rect2:
	var sx := DESIGN_SIZE.x / SOURCE_VIEW_SIZE.x
	var sy := DESIGN_SIZE.y / SOURCE_VIEW_SIZE.y
	return Rect2(rect.position.x * sx, rect.position.y * sy, rect.size.x * sx, rect.size.y * sy)


## One pause control for all four stations. The roasting station's original
## button is a transparent hit area sitting on the wooden plaque baked into the
## shared top-bar artwork; every station now reuses exactly this component.
func _add_shared_pause_button() -> void:
	var rect := _source_rect_to_canvas(PAUSE_SOURCE_RECT)
	rect.position.x -= 10.0
	var node := Button.new()
	node.name = "SharedPauseButton"
	node.position = rect.position
	node.size = rect.size
	node.tooltip_text = _t("Pause / resume (Esc)", "暂停／继续（Esc）")
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 0.87, 0.5, 0.12) if state == "hover" else Color(0, 0, 0, 0)
		if state == "focus":
			style.set_border_width_all(2)
			style.border_color = Color("b77a31")
		node.add_theme_stylebox_override(state, style)
	node.pressed.connect(_pause)
	_canvas.add_child(node)
	# Draw the very same wooden plaque used by the roasting header so all four
	# stations show an identical, visible pause icon (not just a hit area).
	var plaque := TextureRect.new()
	plaque.name = "PausePlaque"
	plaque.texture = load("res://assets/ui/cooking_station/pause_plaque.png") as Texture2D
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	plaque.position = Vector2.ZERO
	plaque.size = rect.size
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(plaque)
	_pause_button = node


func _hide_own_pause(node) -> void:
	if node is Control:
		var control := node as Control
		control.visible = false
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	# A restart invalidates the modal: it explains a ticket that no longer exists
	# and would otherwise keep the fresh shift frozen.
	if _expired_shift_id >= 0 and _expired_shift_id != session.shift_id:
		_expired_shift_id = -1
		_expired_queue.clear()
		_clear_expired_notice()
	var guide_open: bool = is_instance_valid(_guide_overlay) and _guide_overlay.visible
	# The expiry modal freezes the shift: reading it must not cost the next ticket
	# its patience, and it must not eat rhythm beats either.
	var notice_open := expired_notice_open()
	if not guide_open and not notice_open:
		session.advance_time(delta)
		if session.station == "prepare" and session.rhythm_enabled:
			session.rhythm_round().hold_sauce_input(_key_holds.has(KEY_S) or _sauce_mouse_held)
		rhythm_clock.tick(delta)
	if session.advance_intro(delta):
		_dirty = true
	if is_instance_valid(_order_view):
		_order_view.sync_guest_alpha()
		_order_view.sync_order_reminder()
	receiver.enabled = session.can_interact() and session.station in ["roast", "prepare"] and not _popup_open() and not guide_open and not notice_open
	# Motion strokes only exist on the roasting board; either hand drives them.
	receiver.strokes_enabled = session.station == "roast"
	receiver.cooking_enabled = session.station == "prepare" and session.rhythm_enabled
	if receiver.cooking_enabled:
		receiver.cooking_kind = session.rhythm_round().expected_motion()
	var rhythm_input: bool = (session.rhythm_enabled and session.station == "prepare") or (session.roast_rhythm_enabled and session.station == "roast")
	receiver.gate.allow_changed_gesture = rhythm_input
	receiver.gate.stable_seconds = 0.12 if rhythm_input else float(session.rules.gesture_stable_seconds)
	receiver.gate.release_seconds = 0.12 if rhythm_input else float(session.rules.gesture_release_seconds)
	_refresh_timers()
	_refresh_camera_feedback()
	if is_instance_valid(_hand_preview):
		_hand_preview.set_proximity("" if receiver.proximity_status().is_empty() else receiver.hand_state)
	if _dirty and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if _view_signature() != _last_signature:
			_refresh()
		_dirty = false
	sync_pause_overlay()
	sync_station_hint()
	sync_auto_start()
	sync_start_prompt()
	sync_camera_prompt()
	sync_expired_notice()


## True once the camera worker is streaming frames, not merely spawned.
func camera_ready() -> bool:
	return receiver.camera_streaming()


## The camera slot is only pushed while an accepted ticket is waiting on the
## roasting station, so idling there with nothing to cook does not nag. A worker
## that is still booting is not nagged either: dimming the level while the
## player waits for the lens made the game look frozen.
func camera_needs_attention() -> bool:
	if not require_camera_for_roast or camera_ready() or receiver.camera_starting():
		return false
	var order: Dictionary = session.manager.get_order(session.manager.selected_order_id)
	return not order.is_empty() and str(order.get("status", "")) not in ["pending", "served", "expired"]


## Which workbench the selected ticket needs next, or "" when there is nothing
## to switch to. Raw stage mapping rather than order status keeps it correct
## while the player wanders between stations mid-ticket.
func station_hint_target() -> String:
	if session.paused or session.summary_visible or not session.rating.is_empty():
		return ""
	if is_instance_valid(_guide_overlay) and _guide_overlay.visible:
		return ""
	# Opening the camera comes before the roasting mini-game, so it outranks the
	# station tabs while the player is on that station.
	if session.station == "roast" and camera_needs_attention():
		return "camera"
	var id: String = session.manager.selected_order_id
	var order: Dictionary = session.manager.get_order(id)
	if order.is_empty() or str(order.get("status", "")) in ["pending", "served", "expired"]:
		return ""
	var stage: String = str(session.food.get(id, {}).get("stage", "waiting"))
	var target := "prepare" if stage in ["preparing", "wrapping", "ready"] else "roast"
	return "" if target == session.station else target


## Keeps the dashed frame on the right tab without rebuilding it every frame.
func sync_station_hint() -> void:
	var target := station_hint_target()
	if target == _station_hint_target and (target.is_empty() or is_instance_valid(_station_pulse)):
		return
	_station_hint_target = target
	if is_instance_valid(_station_pulse):
		if _station_pulse.get_parent() == _canvas:
			_canvas.remove_child(_station_pulse)
		_station_pulse.queue_free()
	_station_pulse = null
	if is_instance_valid(_camera_spotlight):
		if _camera_spotlight.get_parent() == _canvas:
			_canvas.remove_child(_camera_spotlight)
		_camera_spotlight.queue_free()
	_camera_spotlight = null
	if target.is_empty():
		return
	var tab: Button
	if target == "camera":
		tab = _header_buttons.get("camera") as Button
	else:
		tab = _header_buttons.get("nav_" + target) as Button
	if tab == null or not is_instance_valid(tab) or tab.get_parent() != _canvas:
		return
	# Dim everything else first, then draw the frame on top of the slot.
	if target == "camera":
		var spotlight := CameraSpotlight.new()
		spotlight.name = "CameraSpotlight"
		spotlight.size = DESIGN_SIZE
		spotlight.hole = tab.get_rect().grow(8.0)
		_canvas.add_child(spotlight)
		_camera_spotlight = spotlight
		# The coaching line next to the button explains the click, so it has to
		# stay above the dim instead of being swallowed by it.
		var visit_hint := _canvas.get_node_or_null("CameraFirstVisitHint")
		if visit_hint != null:
			_canvas.move_child(visit_hint, _canvas.get_child_count() - 1)
	var pulse := StationPulse.new()
	pulse.name = "StationSwitchHint"
	# 10px of padding on every side leaves room for the frame to breathe outward
	# without spilling onto the neighbouring tab.
	pulse.position = tab.position - Vector2(10, 10)
	pulse.size = tab.size + Vector2(20, 20)
	_canvas.add_child(pulse)
	_station_pulse = pulse


## Runs every frame rather than inside _refresh(): the cooking view can survive a
## refresh (the live-update path), and the hand-off must still start the round.
func sync_auto_start() -> void:
	if not session.auto_start_requested:
		return
	if session.station != "prepare" or not session.rating.is_empty() or session.summary_visible or session.paused:
		return
	if not is_instance_valid(_preparation_view):
		return
	session.auto_start_requested = false
	# The one-time station guide still runs on the first hand-off: confirming it
	# starts the round, so the player never touches Start Game. Every later
	# hand-off goes straight in.
	start_station_game("prepare", session.start_rhythm)


## Only a manual visit to the cooking station needs the click: arriving from the
## roasting station starts the round by itself (session.auto_start_requested), so
## the dashed frame would be pointing at a button nobody has to press.
func sync_start_prompt() -> void:
	var wanted := false
	if session.station == "prepare" and session.rating.is_empty() and not session.summary_visible and not session.paused and not _popup_open() and not is_instance_valid(_guide_overlay):
		if is_instance_valid(_preparation_view) and is_instance_valid(_preparation_view.start_button):
			var button: Button = _preparation_view.start_button
			var round = session.rhythm_round()
			wanted = round != null and not round.started and button.visible and not button.disabled
	if not wanted:
		if is_instance_valid(_start_pulse):
			if _start_pulse.get_parent() == _canvas:
				_canvas.remove_child(_start_pulse)
			_start_pulse.queue_free()
		_start_pulse = null
		return
	if is_instance_valid(_start_pulse):
		return
	var start_button: Button = _preparation_view.start_button
	var pulse := StationPulse.new()
	pulse.name = "StartGameHint"
	pulse.position = start_button.position - Vector2(10, 10)
	pulse.size = start_button.size + Vector2(20, 20)
	_canvas.add_child(pulse)
	_start_pulse = pulse


## Reminder shown when the roasting game is requested without a live feed.
func show_camera_prompt() -> void:
	_camera_prompt_until = Time.get_ticks_msec() + 4500
	_dirty = true
	sync_camera_prompt()


func sync_camera_prompt() -> void:
	# A live feed dismisses the reminder immediately; otherwise it fades on its
	# own so the nudge never turns into a permanent wall of text.
	var active := Time.get_ticks_msec() < _camera_prompt_until and not camera_ready()
	var first_visit_hint := _canvas.get_node_or_null("CameraFirstVisitHint")
	if is_instance_valid(first_visit_hint):
		first_visit_hint.visible = not active
	if not active:
		_clear_camera_prompt()
		return
	if not _header_buttons.has("camera"):
		return
	# Booting the camera is a different message from forgetting to open it, so a
	# stale panel is rebuilt rather than left saying the wrong thing.
	var reason := "starting" if receiver.camera_starting() else "open"
	if is_instance_valid(_camera_prompt) and reason == _camera_prompt_reason:
		return
	_clear_camera_prompt()
	_camera_prompt_reason = reason
	_camera_prompt = Control.new()
	_camera_prompt.name = "CameraRequiredPrompt"
	_camera_prompt.position = Vector2(992, 74)
	_camera_prompt.size = Vector2(438, 64)
	_camera_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_camera_prompt)
	var panel := Panel.new()
	panel.size = _camera_prompt.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.28, 0.11, 0.03, 0.94)
	style.border_color = Color("ffd06f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	_camera_prompt.add_child(panel)
	var message := _t("Camera is starting · top right\nGive it a second, then press Start roast.", "摄像头正在启动 · 右上角\n稍等一下再点 Start roast。") if reason == "starting" else _t("Open the camera first · top right\nThe roasting game needs a live camera feed.", "请先打开右上角摄像头\n烤鸭小游戏需要摄像头画面。")
	var label := _label(_camera_prompt, message, Rect2(10, 4, 418, 56), 16, PAPER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _clear_camera_prompt() -> void:
	if is_instance_valid(_camera_prompt):
		if _camera_prompt.get_parent() == _canvas:
			_canvas.remove_child(_camera_prompt)
		_camera_prompt.queue_free()
	_camera_prompt = null
	_camera_prompt_reason = ""


## Capture the guest now: an expired order may be dropped from the manager, and
## the modal needs the angry face after that.
func _on_order_expired(id: String) -> void:
	var order: Dictionary = session.manager.get_order(id)
	var profile: Dictionary = order.get("guest_profile", {})
	_expired_shift_id = session.shift_id
	_expired_queue.append({"id": id, "profile": profile.duplicate(true)})


func expired_notice_open() -> bool:
	return is_instance_valid(_expired_notice)


## Opens one queued expiry at a time, and never on top of the guide, the pause
## panel or the shift summary.
func sync_expired_notice() -> void:
	if _expired_queue.is_empty() or expired_notice_open():
		return
	if session.paused or session.summary_visible:
		return
	if is_instance_valid(_guide_overlay) and _guide_overlay.visible:
		return
	_show_expired_notice(_expired_queue.pop_front())


func _show_expired_notice(entry: Dictionary) -> void:
	var profile: Dictionary = entry.get("profile", {})
	var notice := Control.new()
	notice.name = "ExpiredOrderNotice"
	notice.size = DESIGN_SIZE
	# Blocks the station underneath: the guest has already left, so nothing there
	# is worth clicking until the player acknowledges it.
	notice.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(notice)
	_expired_notice = notice
	var scrim := ColorRect.new()
	scrim.color = Color(0.07, 0.03, 0.01, 0.78)
	scrim.size = DESIGN_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	notice.add_child(scrim)
	var panel := Panel.new()
	panel.name = "ExpiredPanel"
	panel.position = Vector2(300, 218)
	panel.size = Vector2(840, 464)
	panel.add_theme_stylebox_override("panel", _style("parchment_panel"))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	notice.add_child(panel)
	# Same angry texture the result screen uses for a bad plate.
	var angry: Texture2D = GuestComponent.texture_for(profile, "angry")
	if angry != null:
		_picture(panel, angry, Rect2(28, 44, 316, 360)).name = "AngryGuest"
	# One heading, no ticket id or guest name: the face already says who it is, and
	# the guest's name is on the ticket behind the modal.
	var title := _label(panel, _t("Order Expired", "订单超时"), Rect2(368, 84, 440, 64), 42, INK)
	title.name = "ExpiredTitle"
	title.clip_text = false
	title.add_theme_font_override("font", _bold_serif())
	_label(panel, _t("The guest waited too long and left.\nThe oven slot, duck and wrap were cleared.", "顾客等太久离开了。\n炉位、烤鸭和饼卷已清空。"), Rect2(368, 168, 440, 104), 21, INK)
	var back := _button(panel, _t("Back to Order Station", "返回点单台"), Rect2(368, 300, 330, 68), _dismiss_expired_notice)
	back.name = "ExpiredBackButton"
	# Paper button, so the caption must be ink and in the same serif as the
	# heading. The focus colour is set too: a focused Button falls back to the
	# theme's white, which is what made this caption unreadable.
	back.add_theme_font_override("font", _serif_font)
	back.add_theme_font_size_override("font_size", 24)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		back.add_theme_color_override(key, INK)
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	audio.play_cue("angry")
	_fit()
	back.grab_focus()


func _dismiss_expired_notice() -> void:
	_clear_expired_notice()
	# The counter is where the next guest shows up, so the modal always lands there.
	_navigate("order")


func _clear_expired_notice() -> void:
	if is_instance_valid(_expired_notice):
		remove_child(_expired_notice)
		_expired_notice.queue_free()
	_expired_notice = null
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false


func _popup_open() -> bool:
	return (is_instance_valid(_popup) and _popup.visible) or (is_instance_valid(_order_view) and _order_view.overlay_open())


func _advance_guest_line() -> void:
	if session.guest_intro_stage != "speaking" or _popup_open():
		return
	session.advance_guest_line()
	preparation_highlight = -1
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	_dirty = true


func _confirm_guest_order() -> void:
	if session.guest_intro_stage != "await_confirm" or _popup_open():
		return
	session.confirm_guest_order()
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	_dirty = true


func _receive_gesture(number: int) -> void:
	if _popup_open() or is_instance_valid(_guide_overlay) or expired_notice_open():
		return
	# The roasting board is a motion board. A finger count is a held, static pose,
	# so letting it strike would let a player park their hand and still turn ducks
	# without ever sweeping - which is the opposite of the gesture the board teaches.
	# Only the stroke channel drives this station; the number keys still work, so
	# keyboard play is untouched.
	if session.station == "roast" and session.roast_rhythm_enabled:
		return
	if session.station == "prepare" and session.rhythm_enabled:
		if number in [1, 2, 3] and session.rhythm_round().expected_motion() == "sides":
			_perform_action(session.rhythm_round().side_number(number))
		return
	_perform_action(number)


func _receive_cooking(kind: String) -> void:
	if _popup_open() or is_instance_valid(_guide_overlay) or expired_notice_open() or not session.can_interact() or session.station != "prepare":
		return
	if is_instance_valid(_hand_preview):
		_hand_preview.flash_stroke(kind)
	var round = session.rhythm_round()
	var number: int = round.motion_number(kind)
	_perform_action(number)


func _receive_sauce_hold(active: bool) -> void:
	if session.station == "prepare" and receiver.enabled and session.can_interact() and not _popup_open() and not is_instance_valid(_guide_overlay):
		session.rhythm_round().hold_sauce_input(active)

func sauce_mouse_down() -> void:
	_sauce_mouse_held = true
	_perform_action(5)

func sauce_mouse_up() -> void:
	_sauce_mouse_held = false


## Motion gestures only drive the roasting board: a right-to-left slap turns the
## duck whose aura is closing, a downward chop makes the next cut. Sending the
## plate stays automatic, so a slap during slicing does nothing.
func _receive_stroke(kind: String) -> void:
	if _popup_open() or session.station != "roast":
		return
	if is_instance_valid(_hand_preview):
		_hand_preview.flash_stroke(kind)
	var round = session.roast_round()
	if round == null or not round.started or round.completed:
		return
	if kind == "slap":
		_perform_action(8)
	elif kind == "chop" and round.stage == "slice":
		_perform_action(1)


func _perform_action(number: int) -> void:
	var before: String = session.station
	if not _popup_open() and session.perform_action(number):
		preparation_highlight = number if session.station == "prepare" else -1
		if session.station != before:
			receiver.invalidate()
			_key_holds.clear()
			_sauce_mouse_held = false


func _view_signature() -> String:
	var snapshot := {"station": session.station, "paused": session.paused, "summary": session.summary_visible, "rating": session.rating, "can_return": session.can_return(), "rating_stage": _rating_stage(), "message": session.message, "selected": session.manager.selected_order_id, "language": language, "camera": receiver.status, "intro": session.guest_intro_stage, "intro_line": session.guest_intro_line, "orders": [], "food": session.food.duplicate(true)}
	for order in session.manager.get_visible_orders():
		snapshot.orders.append([order.order_id, order.status])
	for entry in snapshot.food.values():
		entry.erase("roast_seconds")
		entry.erase("animation_seconds")
	return JSON.stringify(snapshot)


func _refresh_timers() -> void:
	if is_instance_valid(_roasting_view):
		_roasting_view.refresh_times()
	if is_instance_valid(_preparation_view):
		_preparation_view.refresh_times()
	if is_instance_valid(_order_view):
		_order_view.refresh_times()
	for id in _popup_clocks:
		var order := session.manager.get_order(id)
		if not order.is_empty():
			var button: Button = _popup_clocks[id]
			button.text = "%s · %s · %ds · %s" % [id, order.recipe_name[language], ceili(order.remaining_seconds), _status(order.status)]
			button.disabled = order.status in ["served", "expired"] or not session.can_interact()
	for id in _rail_clocks:
		var order := session.manager.get_order(id)
		if not order.is_empty() and is_instance_valid(_rail_clocks[id]):
			_rail_clocks[id].text = "%s · %ds" % [_status(order.status), ceili(order.remaining_seconds)]
	if is_instance_valid(_ticket_clock):
		var order := session.manager.get_order(session.manager.selected_order_id)
		if not order.is_empty():
			_ticket_clock.text = _t("Patience: %ds", "耐心剩余：%d 秒") % ceili(order.remaining_seconds)
	for id in _oven_clocks:
		if not session.food.has(id):
			continue
		var duck: Dictionary = session.food[id]
		_oven_clocks[id].text = "%s · %.1fs\n%s" % [id, float(duck.roast_seconds), session.roast_quality(duck.roast_seconds).to_upper()]
		var bar: ProgressBar = _oven_bars[id]
		bar.value = float(duck.roast_seconds)
		var fill: StyleBoxFlat = bar.get_theme_stylebox("fill")
		fill.bg_color = Color("538548") if bar.value >= 12 and bar.value < 18 else Color("e4a13e")
		if bar.value >= 18:
			fill.bg_color = Color("43271b")


func _on_focus_lost() -> void:
	# No session.set_paused(true): switching stations / windows keeps the shift running.
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false


func _navigate(destination: String) -> void:
	if _popup_open():
		return
	if session.navigate(destination):
		if destination == "roast" and not _roast_camera_hint_seen:
			_roast_camera_hint_seen = true
			_roast_camera_hint_visible = true
		else:
			_roast_camera_hint_visible = false
		preparation_highlight = -1
		receiver.invalidate()
		_key_holds.clear()
		_sauce_mouse_held = false


func _select(id: String) -> void:
	if session.select_order(id):
		preparation_highlight = -1
		receiver.invalidate()
		_key_holds.clear()
		_sauce_mouse_held = false


func _pause() -> void:
	# The expiry modal owns the screen; pausing underneath it would only confuse.
	if expired_notice_open():
		return
	preparation_highlight = -1
	session.set_paused(not session.paused)
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	sync_pause_overlay()


## Shared pause window for every station. The order view has its own overlay,
## so skip it there; roast / prepare / serve get this one on top of the canvas.
func sync_pause_overlay() -> void:
	var wanted: bool = session.paused and (session.station != "order" or not session.rating.is_empty()) and not session.summary_visible
	if not wanted:
		if is_instance_valid(_pause_overlay):
			if _pause_overlay.get_parent() == _canvas:
				_canvas.remove_child(_pause_overlay)
			_pause_overlay.queue_free()
			_pause_overlay = null
		return
	if is_instance_valid(_pause_overlay) and _pause_overlay.get_parent() == _canvas:
		return
	_pause_overlay = Control.new()
	_pause_overlay.name = "SharedPauseOverlay"
	_pause_overlay.size = DESIGN_SIZE
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_pause_overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.48)
	scrim.size = DESIGN_SIZE
	_pause_overlay.add_child(scrim)
	var panel := Control.new()
	panel.position = Vector2((DESIGN_SIZE.x - 660) / 2.0, (DESIGN_SIZE.y - 460) / 2.0)
	panel.size = Vector2(660, 460)
	_pause_overlay.add_child(panel)
	_panel(panel, Rect2(Vector2.ZERO, panel.size), "parchment_panel")
	var heading := _label(panel, _t("Kitchen paused", "小店已暂停"), Rect2(60, 52, 540, 64), 36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := _label(panel, _t("Orders and timers are paused.", "订单和计时均已暂停。"), Rect2(60, 132, 540, 40), 20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(panel, _t("Resume", "继续"), Rect2(206, 178, 248, 68), _pause)
	_button(panel, _t("Restart", "重新开始"), Rect2(206, 258, 248, 68), _restart_to_title)
	# Scoring profile switch. Relaxed is the shipping balance; Classic keeps the
	# original strict formula for players who want the harder numbers.
	_button(panel, "%s · %s" % [_t("Scoring", "评分"), session.scoring_mode_label()], Rect2(160, 338, 340, 54), _cycle_scoring_mode)
	var hint := _label(panel, session.scoring_mode_hint(), Rect2(50, 400, 560, 30), 13, Color("7a5a3c"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _cycle_scoring_mode() -> void:
	session.set_scoring_mode(session.next_scoring_mode())
	# Rebuild the paused panel so its caption and hint follow the new profile.
	if is_instance_valid(_pause_overlay):
		if _pause_overlay.get_parent() == _canvas:
			_canvas.remove_child(_pause_overlay)
		_pause_overlay.queue_free()
		_pause_overlay = null
	sync_pause_overlay()


## Station start buttons route through here. The first Start click of each
## station shows a short guide; confirming actually starts the mini-game. Later
## clicks start immediately. Seen flags live on the SceneTree so they persist
## across station switches and order cycles within one play session.
func start_station_game(station: String, start_callback: Callable) -> void:
	if _guide_overlay != null or _popup_open() or session.paused:
		return
	# The roasting station is gesture-only; a dead camera would leave the player
	# pressing keys at a mini-game that never acknowledges them.
	if station == "roast" and require_camera_for_roast and not camera_ready():
		show_camera_prompt()
		return
	var key := "mk_guide_seen_" + station
	var seen: bool = get_tree().has_meta(key) and bool(get_tree().get_meta(key))
	if seen:
		start_callback.call()
		return
	get_tree().set_meta(key, true)
	_show_station_guide(station, start_callback)


func _show_station_guide(station: String, start_callback: Callable) -> void:
	if is_instance_valid(_guide_overlay) and _guide_overlay.get_parent() == _canvas:
		_canvas.remove_child(_guide_overlay)
		_guide_overlay.queue_free()
	_guide_overlay = Control.new()
	_guide_overlay.name = "StationGuideOverlay"
	_guide_overlay.size = DESIGN_SIZE
	_guide_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_guide_overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(0.05, 0.02, 0.01, 0.62)
	scrim.size = DESIGN_SIZE
	_guide_overlay.add_child(scrim)
	var panel := Control.new()
	panel.position = Vector2((DESIGN_SIZE.x - 840) / 2.0, (DESIGN_SIZE.y - 470) / 2.0)
	panel.size = Vector2(840, 470)
	_guide_overlay.add_child(panel)
	_panel(panel, Rect2(Vector2.ZERO, panel.size), "parchment_panel")
	var lines: Array[String] = _station_guide_lines(station)
	var heading := _label(panel, lines[0], Rect2(60, 40, 720, 60), 34)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", _serif_font)
	var y := 112.0
	for text in lines.slice(1):
		var line := _label(panel, text, Rect2(70, y, 700, 62), 21)
		line.add_theme_font_override("font", _serif_font)
		y += 62.0
	var ack := _button(panel, "Got it", Rect2((840 - 260) / 2.0, 386, 260, 62), func():
		_close_station_guide()
		start_callback.call()
	)
	ack.add_theme_font_override("font", _serif_font)
	ack.add_theme_font_size_override("font_size", 24)


func _close_station_guide() -> void:
	if is_instance_valid(_guide_overlay):
		if _guide_overlay.get_parent() == _canvas:
			_canvas.remove_child(_guide_overlay)
		_guide_overlay.queue_free()
		_guide_overlay = null
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	_dirty = true


func _station_guide_lines(station: String) -> Array[String]:
	if station == "roast":
		return [
			"Roasting Station",
			"01  Either hand works — left or right, same moves.",
			"02  Slap right to left when an aura closes; that duck turns.",
			"03  Turn all three, then chop the board — palm down, three cuts.",
			"04  Plates leave by themselves. Never let a duck BURN.",
		]
	return [
		"Cooking Station",
		"01  Duck: pinch once at HIT TARGET. Sides: 1 Hawthorn, 2 Scallion, 3 Cucumber.",
		"02  Sauce is a HOLD note: start on the head, keep spreading to the tail.",
		"03  ROLL: show both hands; curl your fingers down on the beat.",
		"04  Keyboard: D duck; 1–3 sides; S sauce; Space roll. Click food also works.",
	]


func _input(event: InputEvent) -> void:
	if is_instance_valid(_guide_overlay) and _guide_overlay.visible:
		return
	if not event is InputEventKey:
		return
	var key := int(event.keycode)
	if not event.pressed:
		_key_holds.erase(key)
		return
	if key == KEY_M and not event.echo:
		audio.toggle_mute()
		get_viewport().set_input_as_handled()
		return
	if _popup_open():
		if key == KEY_ESCAPE:
			if session.paused:
				_pause()
			else:
				_close_popup()
			get_viewport().set_input_as_handled()
		return
	if event.echo or _key_holds.has(key):
		return
	_key_holds[key] = true
	if key == KEY_ESCAPE:
		if _popup_open():
			_close_popup()
		else:
			_pause()
	elif session.station == "prepare" and session.rhythm_enabled and key in [KEY_D, KEY_S, KEY_1, KEY_2, KEY_3]:
		_perform_action(1 if key == KEY_D else (5 if key == KEY_S else key - KEY_1 + 2))
	elif key >= KEY_1 and key <= KEY_5:
		_perform_action(key - KEY_1 + 1)
	elif key in [KEY_SPACE, KEY_0]:
		_perform_action(0)
	elif key in [KEY_ENTER, KEY_KP_ENTER] and session.station == "prepare":
		session.serve_current()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh() -> void:
	# Camera/status changes must not discard an unconfirmed station guide.
	if is_instance_valid(_guide_overlay) and _guide_overlay.visible:
		return
	if session.roast_rhythm_enabled and is_instance_valid(_roasting_view) and session.station == "roast" and session.rating.is_empty() and not session.summary_visible and _roasting_view.worktop.round == session.roast_round():
		_roasting_view.refresh_times()
		_header_buttons["camera"].text = "Restart Camera" if receiver.camera_pid > 0 else "Start Camera"
		for key in _header_buttons:
			_header_buttons[key].disabled = not session.can_interact()
		_last_signature = _view_signature()
		_dirty = false
		sync_pause_overlay()
		return
	# Keep animated rhythm components alive as live ingredients/status change.
	# Rebuild only when changing station or selecting another real ticket.
	if session.rhythm_enabled and is_instance_valid(_preparation_view) and session.station == "prepare" and session.rating.is_empty() and not session.summary_visible and _preparation_view.order_id == session.manager.selected_order_id:
		_preparation_view.read_session()
		_preparation_view.view.update_display()
		_preparation_view.refresh_times()
		_header_buttons["camera"].text = "Restart Camera" if receiver.camera_pid > 0 else "Start Camera"
		for key in _header_buttons:
			_header_buttons[key].disabled = not session.can_interact()
		_last_signature = _view_signature()
		_dirty = false
		sync_pause_overlay()
		return
	var overlay_mode: String = _order_view._overlay_mode if is_instance_valid(_order_view) else ""
	_order_view = null
	_preparation_view = null
	_roasting_view = null
	_serving_view = null
	_dirty = false
	_last_signature = _view_signature()
	_rail_clocks.clear()
	_oven_clocks.clear()
	_oven_bars.clear()
	_ticket_clock = null
	_header_buttons.clear()
	_hand_preview = null
	_camera_feedback = null
	_proximity_box = null
	_feedback_tone = ""
	_pause_button = null
	_guide_overlay = null
	_station_pulse = null
	_start_pulse = null
	_station_hint_target = ""
	_camera_spotlight = null
	_camera_prompt = null
	_camera_prompt_reason = ""
	for child in _canvas.get_children():
		_canvas.remove_child(child)
		child.queue_free()
	_canvas.size = DESIGN_SIZE
	if not session.rating.is_empty():
		_serving_view = ServeScene.instantiate()
		var source_properties: Dictionary = {}
		for key in ["observe_texture", "happy_texture", "normal_texture", "angry_texture", "high_comment_texture", "medium_comment_texture", "low_comment_texture", "coins_high_texture", "coins_medium_texture", "coins_low_texture", "angry_width_ratio", "angry_height_ratio", "angry_offset"]:
			source_properties[key] = _serving_view.get(key)
		_serving_view.set_script(SharedServe)
		for key in source_properties:
			_serving_view.set(key, source_properties[key])
		_canvas.add_child(_serving_view)
		_serving_view.initialize(self)
		_fit_source_view(_serving_view, DESIGN_SIZE)
		_hide_own_pause(_serving_view.get_node_or_null("Pause"))
		_hide_own_pause(_serving_view.get_node_or_null("Pause2"))
		_add_shared_header_controls(false)
		_add_shared_pause_button()
		_fit()
		return
	if session.station == "roast" and session.rating.is_empty() and not session.summary_visible:
		_roasting_view = RoastingScene.instantiate()
		if session.roast_rhythm_enabled:
			_roasting_view.set_script(SharedRoastRhythm)
		_canvas.add_child(_roasting_view)
		_roasting_view.initialize(self)
		_fit_source_view(_roasting_view, Vector2(1536, 1024))
		_hide_own_pause(_roasting_view.buttons.get("pause"))
		for destination in ["order", "roast", "prepare"]:
			_hide_own_pause(_roasting_view.buttons.get("nav_" + destination))
		_add_hand_preview()
		_add_shared_header_controls(true)
		_add_shared_pause_button()
		_fit()
		return
	if session.station == "order" and session.rating.is_empty() and not session.summary_visible:
		_order_view = ApprovedOrderScene.instantiate()
		_canvas.add_child(_order_view)
		_order_view.initialize(self)
		_fit_source_view(_order_view, ApprovedOrderView.CANVAS_SIZE)
		_hide_own_pause(_order_view.buttons.get("pause"))
		for destination in ["order", "roast", "prepare"]:
			_hide_own_pause(_order_view.buttons.get("nav_" + destination))
		if overlay_mode in ["all", "detail"] and not session.paused:
			_order_view.show_overlay(overlay_mode)
		_add_shared_header_controls(true)
		_add_shared_pause_button()
		_fit()
		return
	if session.station == "prepare" and session.rating.is_empty() and not session.summary_visible:
		_preparation_view = PreparationScene.instantiate()
		if session.rhythm_enabled:
			_preparation_view.set_script(SharedRhythm)
		_canvas.add_child(_preparation_view)
		_preparation_view.initialize(self)
		_preparation_view.view.camera_button.visible = false
		_hide_own_pause(_preparation_view.view.pause_button)
		for tab_name in ["Order", "Roasting", "Cooking"]:
			_hide_own_pause(_preparation_view.view.get_node("Top/" + tab_name))
		_add_hand_preview()
		_add_shared_header_controls(true)
		_add_shared_pause_button()
		_fit()
		return
	_picture(_canvas, _textures.kitchen_background, Rect2(0, 0, 1440, 900), false)
	var shade := ColorRect.new()
	shade.color = Color(0.12, 0.06, 0.02, 0.46)
	shade.size = DESIGN_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(shade)
	_panel(_canvas, Rect2(16, 12, 1408, 88), "navigation_selected_frame")
	_label(_canvas, _t("Peking Duck Beats", "Peking Duck Beats"), Rect2(36, 26, 245, 36), 29, PAPER)
	_label(_canvas, _t("PEKING DUCK ROLLS", "北京烤鸭卷"), Rect2(38, 64, 240, 22), 15, PAPER)
	var names := [["order", "Orders", "点单台"], ["roast", "Roast", "烤炉台"], ["prepare", "Prepare", "料理台"]]
	for i in range(names.size()):
		var entry: Array = names[i]
		_button(_canvas, _t(entry[1], entry[2]), Rect2(300 + i * 174, 27, 160, 54), func(): _navigate(entry[0]), not session.can_interact(), session.station == entry[0])
	_button(_canvas, _t("Resume", "继续") if session.paused else _t("Pause", "暂停"), Rect2(990, 27, 130, 54), _pause)
	_button(_canvas, _t("Restart", "重开"), Rect2(1132, 27, 130, 54), _confirm_restart)
	_label(_canvas, "%d / %d" % [session.results.size(), int(session.rules.shift_orders)], Rect2(1280, 30, 112, 48), 25, PAPER)
	_build_rail()
	if session.summary_visible:
		_build_summary()
	else:
		_build_ticket()
		_build_station()
		_build_actions()
	_panel(_canvas, Rect2(24, 836, 1392, 52), "navigation_selected_frame")
	_label(_canvas, _t("PAUSED · resume to continue", "已暂停 · 点击继续") if session.paused else session.message, Rect2(40, 842, 1358, 38), 18, PAPER)
	_fit()


func _build_rail() -> void:
	var orders := session.manager.get_visible_orders()
	for i in range(4):
		var rect := Rect2(24 + i * 280, 116, 266, 84)
		if i >= orders.size():
			_panel(_canvas, rect, "order_mini_frame")
			_label(_canvas, _t("Waiting for a guest", "等待顾客到店"), Rect2(rect.position + Vector2(16, 20), Vector2(235, 35)), 17)
			continue
		var order: Dictionary = orders[i]
		var button := _button(_canvas, "", rect, func(): _select(order.order_id), not session.can_interact(), order.order_id == session.manager.selected_order_id)
		_label(button, "%s · %s" % [order.order_id, order.customer_name[language]], Rect2(16, 8, 236, 30), 20, PAPER if session.can_interact() and order.order_id == session.manager.selected_order_id else INK)
		_rail_clocks[order.order_id] = _label(button, "%s · %ds" % [_status(order.status), ceili(order.remaining_seconds)], Rect2(16, 42, 236, 27), 16, PAPER if session.can_interact() and order.order_id == session.manager.selected_order_id else INK)
	_button(_canvas, _t("All tickets", "全部订单"), Rect2(1156, 116, 260, 38), _show_orders, not session.can_interact())
	_button(_canvas, _t("Camera", "摄像头"), Rect2(1156, 164, 260, 36), receiver.toggle_camera)


func _build_ticket() -> void:
	_panel(_canvas, Rect2(24, 218, 338, 438), "order_main_frame")
	var order := session.manager.get_order(session.manager.selected_order_id)
	if order.is_empty():
		_label(_canvas, _t("No active ticket", "暂无有效订单"), Rect2(52, 248, 280, 50), 25)
		return
	_label(_canvas, order.order_id + " · " + order.customer_name[language], Rect2(52, 242, 280, 40), 24)
	_label(_canvas, order.recipe_name[language], Rect2(52, 286, 280, 36), 21)
	var entry := session.current_food()
	for i in range(5):
		var ingredient: String = session.rules.ingredient_actions[i]
		var required := false
		for item in order.ingredients:
			if item.id == ingredient:
				required = true
		var added: bool = ingredient in entry.get("ingredients", [])
		var caption: String = ("[x] " if added else "[ ] ") + session.manager.catalog.ingredients[ingredient][language]
		var y := 335 + i * 43
		var row := _button(_canvas, caption, Rect2(48, y, 290, 38), func(): session.remove_ingredient(ingredient), not (session.can_interact() and session.station == "prepare" and entry.get("stage") == "preparing" and added and ingredient != "duck_meat"))
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = Color(0.9, 0.77, 0.53, 0.35) if required else Color(0, 0, 0, 0)
		row_style.set_corner_radius_all(5)
		for state in ["normal", "hover", "pressed", "disabled"]:
			row.add_theme_stylebox_override(state, row_style)
		row.add_theme_color_override("font_disabled_color", INK if required else Color("9b8063"))
		row.add_theme_font_size_override("font_size", 17)
		row.modulate = Color.WHITE if required else Color(0.75, 0.7, 0.62)
	_label(_canvas, _t("Needs: ", "要求：") + order.special_request[language], Rect2(50, 558, 288, 40), 15)
	_ticket_clock = _label(_canvas, _t("Patience: %ds", "耐心剩余：%d 秒") % ceili(order.remaining_seconds), Rect2(52, 600, 277, 30), 19)
	_button(_canvas, _t("Expand ticket", "展开小票"), Rect2(48, 668, 290, 44), _show_details, not session.can_interact())


func _build_station() -> void:
	_panel(_canvas, Rect2(384, 218, 1032, 438), "parchment_panel")
	var entry := session.current_food()
	match session.station:
		"order":
			var current_order := session.manager.get_order(session.manager.selected_order_id)
			if not current_order.is_empty():
				var portrait := AtlasTexture.new()
				portrait.atlas = _textures.portraits
				var portrait_index: int = {"customer_lin": 0, "customer_chen": 1, "customer_mei": 2}.get(current_order.portrait, 0)
				var tile := Vector2(portrait.atlas.get_width() / 3.0, portrait.atlas.get_height())
				portrait.region = Rect2(Vector2(portrait_index * tile.x, 0), tile)
				_picture(_canvas, portrait, Rect2(1052, 294, 280, 320))
			_label(_canvas, _t("At the counter", "点单柜台"), Rect2(424, 244, 550, 48), 33)
			var current := session.manager.get_order(session.manager.selected_order_id)
			var prompt: String = current.get("special_request", {"en": "The next guest is on the way.", "zh": "下一位顾客正在路上。"})[language]
			_label(_canvas, prompt, Rect2(424, 312, 580, 90), 27)
			_label(_canvas, _t("Read the ticket, accept it, then choose Roast.\nOther customers keep waiting while you cook.", "查看小票并接单，再前往烤炉台。\n制作时，其他顾客仍会继续等待。"), Rect2(424, 421, 580, 75), 22)
			_button(_canvas, _t("Accept order", "确认接单"), Rect2(424, 537, 420, 66), session.accept_current, not session.can_interact() or current.get("status") != "pending", true)
		"roast":
			_label(_canvas, _t("Two ovens · watch the heat", "双炉位 · 留意火候"), Rect2(424, 239, 920, 48), 30)
			var in_oven: Array = []
			for id in session.food:
				if session.food[id].stage == "roasting":
					in_oven.append(id)
			for i in range(2):
				var x := 424 + i * 462
				_panel(_canvas, Rect2(x, 306, 434, 148), "navigation_selected_frame")
				var oven_text := _t("Empty oven", "空炉位")
				if i < in_oven.size():
					var duck: Dictionary = session.food[in_oven[i]]
					oven_text = "%s · %.1fs\n%s" % [in_oven[i], float(duck.roast_seconds), _roast_quality(session.roast_quality(duck.roast_seconds))]
				var oven_clock := _label(_canvas, oven_text, Rect2(x + 26, 316, 385, 100), 27, PAPER)
				var heat := ProgressBar.new()
				heat.position = Vector2(x + 24, 426)
				heat.size = Vector2(386, 16)
				heat.max_value = float(session.rules.burnt_seconds)
				heat.show_percentage = false
				if i < in_oven.size():
					heat.value = float(session.food[in_oven[i]].roast_seconds)
				var heat_fill := StyleBoxFlat.new()
				heat_fill.bg_color = Color("538548") if heat.value >= 12 and heat.value < 18 else Color("e4a13e")
				if heat.value >= 18:
					heat_fill.bg_color = Color("43271b")
				heat.add_theme_stylebox_override("fill", heat_fill)
				_canvas.add_child(heat)
				if i < in_oven.size():
					_oven_clocks[in_oven[i]] = oven_clock
					_oven_bars[in_oven[i]] = heat
			_label(_canvas, _t("Raw <12s  |  Cooked 12–<18s  |  Burnt ≥18s", "未熟 <12 秒  |  适熟 12–<18 秒  |  烤焦 ≥18 秒"), Rect2(424, 478, 920, 40), 23)
			_label(_canvas, _t("Selected ticket: ", "当前订单：") + _stage(str(entry.get("stage", "waiting"))), Rect2(424, 538, 900, 40), 24)
			_button(_canvas, _t("Go to Prepare", "进入料理台"), Rect2(1004, 582, 355, 49), func(): _navigate("prepare"), not session.can_interact())
		"prepare":
			_label(_canvas, _t("Build this guest's wrap", "制作这位顾客的烤鸭卷"), Rect2(424, 237, 920, 48), 30)
			var added: Array = entry.get("ingredients", [])
			if entry.get("stage") in ["wrapping", "ready"]:
				_picture(_canvas, _textures.wrap, Rect2(698, 298, 380, 240))
			else:
				for i in range(5):
					var ingredient: String = session.rules.ingredient_actions[i]
					var card := _button(_canvas, "", Rect2(414 + i * 196, 310, 180, 180), func(): session.perform_action(i + 1), not session.action_available(i + 1), ingredient in added)
					_picture(card, _textures[ingredient], Rect2(22, 10, 136, 112))
					_label(card, "%d · %s" % [i + 1, session.manager.catalog.ingredients[ingredient][language]], Rect2(8, 120, 164, 54), 15)
			_label(_canvas, _recipe_progress_text(), Rect2(424, 510, 940, 35), 20)
			_label(_canvas, _t("Stage: ", "状态：") + _stage(str(entry.get("stage", "waiting"))), Rect2(424, 555, 500, 36), 22)
			_button(_canvas, _t("Complete order", "完成订单"), Rect2(1004, 578, 355, 54), session.serve_current, not session.can_interact() or entry.get("stage") != "ready", true)


func _build_actions() -> void:
	var numbers: Array = [1, 2, 3] if session.station == "roast" else ([1, 2, 3, 4, 5, 0] if session.station == "prepare" else [])
	if numbers.is_empty():
		_label(_canvas, _t("One order, one journey: accept → roast → slice → roll → serve", "同一张订单：接单 → 烤鸭 → 片鸭 → 卷制 → 交付"), Rect2(390, 700, 1014, 54), 25, PAPER)
		_label(_canvas, _t("Click tickets to switch. Pause stops all kitchen timers.", "点击小票切换订单。暂停会停止所有制作与等待计时。"), Rect2(390, 758, 1014, 42), 21, PAPER)
	else:
		var width := 1008.0 / numbers.size()
		for i in range(numbers.size()):
			var number: int = numbers[i]
			var caption := _t("Roll · Space", "握拳卷制 · 空格") if number == 0 else str(number)
			if session.station == "roast":
				caption += " · " + [_t("Put in", "放入"), _t("Take out", "取出"), _t("Slice", "片鸭")][number - 1]
			else:
				if number > 0:
					caption += " · " + session.manager.catalog.ingredients[session.rules.ingredient_actions[number - 1]][language]
			var card := _button(_canvas, "", Rect2(384 + i * width, 676, width - 12, 142), func(): session.perform_action(number), not session.action_available(number))
			_picture(card, _textures["hand_%d" % number], Rect2((width - 98) / 2.0, 8, 86, 88))
			_label(card, caption, Rect2(9, 96, width - 30, 42), 14)
	_camera_line = _label(_canvas, receiver.status, Rect2(28, 754, 325, 66), 15, PAPER)


func _rating_stage() -> int:
	if session.rating.is_empty():
		return 0
	return clampi(int(floor(session.rating_elapsed / float(session.rules.rating_seconds) * 4.0 + 0.00001)), 0, 4)


func _return_to_work() -> void:
	if session.return_to_work():
		receiver.invalidate()


func _build_summary() -> void:
	var result := session.summary()
	_panel(_canvas, Rect2(220, 234, 1000, 560), "parchment_panel")
	_label(_canvas, _t("Shift complete", "营业结束"), Rect2(280, 270, 880, 65), 40)
	_label(_canvas, _t("Goal reached!", "达成目标！") if result.success else _t("Try another shift", "再挑战一轮"), Rect2(280, 354, 880, 55), 30)
	_label(_canvas, _t("Served %d · Expired %d\nAverage %.1f · Total %d\nScoring: %s\nGoal: at least 3 served, average 70 or more", "交付 %d 单 · 过期 %d 单\n平均 %.1f 分 · 总分 %d\n评分模式：%s\n目标：至少交付 3 单，交付平均分不低于 70") % [int(result.served), int(result.expired), float(result.average), int(result.total), session.scoring_mode_label()], Rect2(280, 425, 880, 160), 26)
	_button(_canvas, _t("Start a new shift", "开始新一轮"), Rect2(500, 663, 440, 70), _restart, false, true)


func _restart() -> void:
	preparation_highlight = -1
	_expired_queue.clear()
	_clear_expired_notice()
	session.restart()
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false


func _restart_to_title() -> void:
	# A new game creates a fresh session after the cover and guide.
	var tree := get_tree()
	tree.paused = false
	if tree.has_meta("mk_guest_intro"):
		tree.remove_meta("mk_guest_intro")
	tree.change_scene_to_file("res://scenes/title/title_screen.tscn")


func _confirm_restart() -> void:
	var was_paused := session.paused
	session.set_paused(true)
	receiver.invalidate()
	var dialog := ConfirmationDialog.new()
	dialog.title = _t("Restart shift?", "重新营业？")
	dialog.dialog_text = _t("Clear all orders, food, ovens and scores?", "清空所有订单、食材、炉位和分数？")
	dialog.confirmed.connect(func(): _restart(); dialog.queue_free())
	dialog.canceled.connect(func(): session.set_paused(was_paused); dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered(Vector2i(460, 170))


func _show_orders() -> void:
	if _popup_open() or not session.can_interact():
		return
	if session.station == "order" and is_instance_valid(_order_view):
		_order_view.show_overlay("all")
	else:
		_show_popup(true)


func _show_details() -> void:
	if session.station == "order" and is_instance_valid(_order_view):
		_order_view.show_overlay("detail")
	else:
		_show_popup(false)


func _close_popup() -> void:
	if is_instance_valid(_order_view):
		_order_view.close_overlay()
	if is_instance_valid(_popup):
		_popup.hide()
	if is_instance_valid(_popup_scrim):
		_popup_scrim.hide()
	_popup_clocks.clear()
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false


func _show_popup(all_orders: bool) -> void:
	if not session.can_interact():
		return
	if is_instance_valid(_popup):
		_popup.queue_free()
	if is_instance_valid(_popup_scrim):
		_popup_scrim.queue_free()
	_popup_clocks.clear()
	# In-scene overlay: a native PopupPanel steals the window focus and pauses the shift.
	_popup_scrim = ColorRect.new()
	_popup_scrim.color = Color(0.08, 0.04, 0.02, 0.72)
	_popup_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_popup_scrim)
	_popup = PanelContainer.new()
	_popup.custom_minimum_size = Vector2(1000, 650 if all_orders else 340)
	_popup.size = _popup.custom_minimum_size
	_popup.add_theme_stylebox_override("panel", _style("parchment_panel"))
	add_child(_popup)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	_popup.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margin.add_child(layout)
	var title := Label.new()
	title.text = _t("All tickets", "全部订单") if all_orders else _t("Ticket details", "订单详情")
	title.add_theme_font_override("font", _serif_font)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", INK)
	layout.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(880, 360 if all_orders else 140)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var orders: Array = session.manager.get_visible_orders() if all_orders else [session.manager.get_order(session.manager.selected_order_id)]
	for order in orders:
		if order.is_empty():
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(880, 52)
		button.add_theme_font_override("font", _serif_font)
		button.add_theme_font_size_override("font_size", 21)
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, _style("navigation_paper_frame"))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", INK)
		button.add_theme_color_override("font_pressed_color", INK)
		button.pressed.connect(func(): _select(order.order_id); _close_popup())
		list.add_child(button)
		_popup_clocks[order.order_id] = button
		var text := Label.new()
		text.add_theme_font_override("font", _serif_font)
		text.add_theme_font_size_override("font_size", 20)
		text.add_theme_color_override("font_color", INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.text = order.special_request[language] + "\n"
		for item in order.ingredients:
			text.text += "%s ×%d   " % [session.manager.catalog.ingredients[item.id][language], int(item.quantity)]
		list.add_child(text)
	var close := Button.new()
	close.text = _t("Close · timers keep running", "关闭 · 计时仍在继续")
	close.custom_minimum_size.y = 52
	close.add_theme_font_override("font", _serif_font)
	close.add_theme_font_size_override("font_size", 21)
	close.add_theme_color_override("font_color", INK)
	close.add_theme_color_override("font_hover_color", INK)
	close.add_theme_color_override("font_pressed_color", INK)
	for state in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(state, _style("navigation_paper_frame"))
	close.pressed.connect(_close_popup)
	layout.add_child(close)
	receiver.invalidate()
	_key_holds.clear()
	_sauce_mouse_held = false
	_fit()
	_refresh_timers()
	close.grab_focus()
	# Containers settle their minimum sizes on the next frame; centre the final bounds.
	_fit.call_deferred()


func _recipe_progress_text() -> String:
	var order := session.manager.get_order(session.manager.selected_order_id)
	var added: Array = session.current_food().get("ingredients", [])
	var required: Array = []
	for item in order.get("ingredients", []):
		if item.id != "wrapper":
			required.append(item.id)
	var matched := 0
	var extra := 0
	for ingredient in added:
		if ingredient in required:
			matched += 1
		else:
			extra += 1
	return _t("Recipe: %d / %d · Extra: %d · click a checked side to remove it", "配方完成：%d / %d · 多加：%d · 点击已勾选配菜可移除") % [matched, required.size(), extra]


func _style(texture: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = _textures[texture]
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 18)
		style.set_content_margin(side, 8)
	return style


func _panel(parent: Control, rect: Rect2, texture: String) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(texture))
	parent.add_child(panel)
	return panel


func _button(parent: Control, text: String, rect: Rect2, callback: Callable, disabled: bool = false, selected: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.disabled = disabled
	button.add_theme_font_override("font", _serif_font)
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_color_override("font_color", PAPER if selected else INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", Color("8d7962"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _style("navigation_selected_frame" if selected and state != "disabled" else "navigation_paper_frame"))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	var brand := text == "Peking Duck Beats" or text == "神奇厨房"
	label.add_theme_font_override("font", ThemeDB.fallback_font if brand else _serif_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = not brand
	if brand:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _picture(parent: Control, texture: Texture2D, rect: Rect2, preserve: bool = true) -> TextureRect:
	var picture := TextureRect.new()
	picture.position = rect.position
	picture.size = rect.size
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if preserve else TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture


## Kept as a no-op so external callers stay valid; the build is English-only.
func _toggle_language() -> void:
	language = "en"
	receiver.set_language(language)
	session.set_language(language)
	_dirty = true


func _status(status: String) -> String:
	var names := {"pending": ["Awaiting acceptance", "待接单"], "accepted": ["Accepted", "已接单"], "roasting": ["Roasting / slicing", "烘烤与片鸭"], "preparing": ["Preparing", "料理中"], "ready_to_serve": ["Ready to serve", "待交付"]}
	return names.get(status, [status, status])[1 if language == "zh" else 0]


func _stage(stage: String) -> String:
	var names := {
		"waiting": ["waiting", "等待中"], "roasting": ["roasting", "烘烤中"],
		"slicing": ["slicing", "片鸭中"], "wrapping": ["wrapping", "卷制中"],
		"ready": ["ready", "可交付"],
	}
	return names.get(stage, [stage, stage])[1 if language == "zh" else 0]


func _roast_quality(quality: String) -> String:
	var names := {"raw": ["RAW", "未熟"], "cooked": ["COOKED", "适熟"], "burnt": ["BURNT", "烤焦"]}
	return names.get(quality, [quality, quality])[1 if language == "zh" else 0]


func _t(en: String, zh: String) -> String:
	return zh if language == "zh" else en


## Faux bold for headings: the project ships one weight of Bree Serif, so the
## only way to get a heavier line is to embolden the base font.
func _bold_serif() -> FontVariation:
	if _serif_bold == null:
		_serif_bold = FontVariation.new()
		_serif_bold.base_font = _serif_font
		_serif_bold.variation_embolden = 0.75
	return _serif_bold

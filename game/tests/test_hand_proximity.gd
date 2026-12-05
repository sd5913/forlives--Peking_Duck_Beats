extends SceneTree
## Hand framing feedback: palm span and frame edges classify the hand as too far
## or too close, the state is debounced so a dropped frame never flashes a hint,
## and the camera status slot plus the preview ring show the guidance.

const GAME := preload("res://scenes/shift/shift_game.tscn")
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")


## Builds 21 landmarks whose index-knuckle to pinky-knuckle span, measured the
## way the receiver measures it (x scaled by the frame aspect), equals `span`.
func _hand(span: float, center: Vector2 = Vector2(0.5, 0.5)) -> Array:
	var half := (span / Receiver.FRAME_ASPECT) * 0.5
	var points: Array = []
	for i in range(21):
		points.append(center)
	points[5] = Vector2(center.x - half, center.y)
	points[17] = Vector2(center.x + half, center.y)
	# Wrist-to-middle-knuckle stays short so the palm pair wins the comparison.
	points[0] = Vector2(center.x, center.y + 0.01)
	points[9] = Vector2(center.x, center.y)
	return points


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var receiver = Receiver.new()
	receiver.listening = false
	receiver.set_process(false)
	root.add_child(receiver)

	# Span is measured in frame-height units regardless of the 16:9 squeeze.
	receiver.hand_landmarks = _hand(0.16)
	assert(is_equal_approx(receiver.hand_span(), 0.16), "palm span is aspect-corrected, got %f" % receiver.hand_span())

	receiver.hand_landmarks = []
	assert(receiver.classify_hand() == "absent", "no landmarks read as absent")
	assert(is_equal_approx(receiver.hand_span(), 0.0), "empty hand has no span")

	receiver.hand_landmarks = _hand(0.04)
	assert(receiver.classify_hand() == "far", "a small hand reads as too far")

	receiver.hand_landmarks = _hand(0.16)
	assert(receiver.classify_hand() == "ok", "a well framed hand reads as ok")

	# Edge cropping counts as too close even at a comfortable size.
	receiver.hand_landmarks = _hand(0.16, Vector2(0.03, 0.5))
	assert(receiver.classify_hand() == "near", "a hand touching the frame border reads as too close")
	receiver.hand_landmarks = _hand(0.16, Vector2(0.5, 0.99))
	assert(receiver.classify_hand() == "near", "a hand below the frame border reads as too close")

	# Sitting close to a desk webcam is normal, so a large hand stays playable:
	# only a hand that swallows most of the frame counts as too close.
	receiver.hand_landmarks = _hand(0.42)
	assert(receiver.classify_hand() == "ok", "a desk-close hand is still playable")
	receiver.hand_landmarks = _hand(0.62)
	assert(receiver.classify_hand() == "near", "a hand swallowing the frame reads as too close")

	# Debounce: one frame of a new state must not reach the UI.
	receiver.hand_landmarks = _hand(0.16)
	assert(receiver.hand_state == "absent", "state starts empty before any tick")
	for i in range(4):
		receiver._update_hand_state(0.05)
	assert(receiver.hand_state == "ok", "steady good framing reported after the hold")
	receiver.hand_landmarks = _hand(0.04)
	receiver._update_hand_state(0.05)
	assert(receiver.hand_state == "ok", "a single dropped frame does not flash the hint")
	# One tick is spent registering the change, then the state must hold.
	for i in range(3):
		receiver._update_hand_state(0.05)
	assert(receiver.hand_state == "far", "sustained loss of framing is reported")
	receiver.hand_landmarks = _hand(0.16)
	for i in range(4):
		receiver._update_hand_state(0.05)
	assert(receiver.hand_state == "ok", "recovery is reported once it holds")

	# Guidance is only offered while the feed is live.
	assert(receiver.proximity_status() == "", "no guidance before the feed is live")
	receiver.camera_pid = OS.get_process_id()
	receiver._has_camera_sample = true
	receiver.age = 0.0
	receiver.hand_state = "ok"
	assert(receiver.proximity_status() == "", "well framed hand says nothing")
	receiver.hand_state = "far"
	assert(receiver.proximity_status() == "Too far · move closer to the camera", "far hand asks the player to come closer")
	receiver.hand_state = "near"
	receiver.hand_landmarks = _hand(0.62)
	assert(receiver.proximity_status() == "Too close · move back a little", "a hand filling the frame asks the player to back off")
	# A cropped hand is named by the border it runs into; that is the usual reason
	# half a gesture is missing, and "too close" would be the wrong advice.
	receiver.hand_landmarks = _hand(0.16, Vector2(0.5, 0.99))
	assert(receiver.hand_edge() == "bottom", "a hand below the frame reports the bottom edge")
	assert(receiver.proximity_status() == "Hand too low · raise it a little", "a low hand is told to come up")
	receiver.hand_landmarks = _hand(0.16, Vector2(0.5, 0.01))
	assert(receiver.proximity_status() == "Hand too high · lower it a little", "a high hand is told to come down")
	receiver.hand_landmarks = _hand(0.16, Vector2(0.03, 0.5))
	assert(receiver.hand_edge() == "side", "a hand past the side reports the side edge")
	assert(receiver.proximity_status() == "Hand off the edge · keep it in the middle", "a sideways hand is told to centre")
	receiver.hand_state = "absent"
	receiver.hand_landmarks = []
	assert(receiver.proximity_status() == "No hand seen · hold your right hand up in front of the lens", "missing hand asks the player to raise the right hand")

	# Venue calibration without a rebuild.
	assert(is_equal_approx(receiver._env_threshold("MAGIC_KITCHEN_HAND_TEST_UNSET", 0.085), 0.085), "missing env keeps the default")
	OS.set_environment("MAGIC_KITCHEN_HAND_TEST", "0.2")
	assert(is_equal_approx(receiver._env_threshold("MAGIC_KITCHEN_HAND_TEST", 0.085), 0.2), "env overrides the threshold")
	OS.set_environment("MAGIC_KITCHEN_HAND_TEST", "not a number")
	assert(is_equal_approx(receiver._env_threshold("MAGIC_KITCHEN_HAND_TEST", 0.085), 0.085), "junk env falls back")
	OS.set_environment("MAGIC_KITCHEN_HAND_TEST", "0")
	assert(is_equal_approx(receiver._env_threshold("MAGIC_KITCHEN_HAND_TEST", 0.085), 0.085), "zero env falls back")
	OS.set_environment("MAGIC_KITCHEN_HAND_TEST", "")

	# Never leave a fake pid behind: _exit_tree kills a running camera pid.
	receiver.camera_pid = -1
	receiver.queue_free()
	await process_frame

	# The live game reflects the state in both the status slot and the ring.
	var game := GAME.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.receiver.set_process(false)
	if root.focus_exited.is_connected(game._on_focus_lost):
		root.focus_exited.disconnect(game._on_focus_lost)
	assert(game.session.accept_current(), "ticket accepted")
	game._navigate("roast")
	assert(game.session.station == "roast", "on the roasting station")
	game._roast_camera_hint_visible = false
	game._camera_prompt_until = 0
	game.receiver.camera_pid = OS.get_process_id()
	game.receiver._has_camera_sample = true
	game.receiver.age = 0.0

	game.receiver.hand_landmarks = _hand(0.16)
	for i in range(4):
		game.receiver._update_hand_state(0.05)
	game._process(0.016)
	assert(game._camera_feedback != null, "camera status slot exists on this station")
	assert(game._camera_feedback.text != "Too far · move closer to the camera", "a good hand keeps the neutral status")
	assert(game._hand_preview.proximity == "", "ring stays neutral when framing is fine")

	game.receiver.hand_landmarks = _hand(0.04)
	for i in range(4):
		game.receiver._update_hand_state(0.05)
	game._process(0.016)
	assert(game._camera_feedback.text == "Too far · move closer to the camera", "status slot coaches the player, got %s" % game._camera_feedback.text)
	assert(game._hand_preview.proximity == "far", "ring switches to the warning state")

	game.receiver.hand_landmarks = _hand(0.16)
	for i in range(4):
		game.receiver._update_hand_state(0.05)
	game._process(0.016)
	assert(game._hand_preview.proximity == "", "ring returns to neutral on recovery")

	game.receiver.camera_pid = -1
	game.queue_free()
	await process_frame
	print("Hand proximity: span/edge classification, debounce, guidance text, ring state and env calibration passed")
	quit()

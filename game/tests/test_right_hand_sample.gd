extends SceneTree
## Either hand drives the roasting board.
##
## The board used to accept the right hand only, and MediaPipe flips its
## handedness label for a frame or two on every fast sweep - so that filter threw
## the hand away exactly when it moved fastest, which is what the player saw as
## "the right hand stops working the moment I move it". This suite pins the new
## contract: left and right are both recognised, the gesture is identical for
## both, and a flipping label can no longer break a stroke.
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
var receiver
var sender := PacketPeerUDP.new()
var strokes: Array = []
var hand_events: Array = []


func _initialize() -> void:
	_run.call_deferred()


## A plausible open hand: palm span ~0.26 in aspect-corrected units, which sits
## between the far (0.085) and near (0.52) limits, and stays clear of the frame
## edges, so classify_hand() reads "ok".
func hand(dx: float) -> Array:
	var base := [
		Vector2(0.500, 0.720),
		Vector2(0.455, 0.680), Vector2(0.425, 0.630), Vector2(0.405, 0.585), Vector2(0.390, 0.545),
		Vector2(0.440, 0.520), Vector2(0.437, 0.440), Vector2(0.435, 0.370), Vector2(0.433, 0.310),
		Vector2(0.500, 0.500), Vector2(0.500, 0.420), Vector2(0.500, 0.350), Vector2(0.500, 0.290),
		Vector2(0.545, 0.515), Vector2(0.552, 0.440), Vector2(0.556, 0.370), Vector2(0.559, 0.310),
		Vector2(0.585, 0.545), Vector2(0.596, 0.480), Vector2(0.603, 0.420), Vector2(0.610, 0.370),
	]
	var points: Array = []
	for item in base:
		points.append([item.x + dx, item.y])
	return points


## Same hand, scaled up so the palm fills more than half the frame - what sitting
## close to a desk webcam actually looks like.
func close_hand(dx: float) -> Array:
	var points: Array = []
	for item in hand(0.0):
		var offset: Vector2 = (Vector2(item[0], item[1]) - Vector2(0.5, 0.5)) * 2.2
		points.append([0.5 + offset.x + dx, 0.5 + offset.y])
	return points


func build(dx: float, close: bool) -> Array:
	return close_hand(dx) if close else hand(dx)


## The same hand pushed low in the frame: the palm mean lands past 0.70, the line
## where a vanished hand is reported as having dropped below the frame.
func _hand_low() -> Array:
	var points: Array = []
	for item in hand(0.0):
		points.append(Vector2(item[0], item[1] + 0.30))
	return points


func send(side: String, dx: float, close := false) -> void:
	sender.put_packet(JSON.stringify({
		"type": "sample",
		"number": 5,
		"hand": build(dx, close),
		"side": side,
	}).to_utf8_buffer())
	await create_timer(0.005).timeout
	receiver._process(0.1)


## The hand-state debounce needs three frames before it reports "ok", and the
## stroke window needs 0.1s of real time between its first and last sample.
func feed(side: String, dx: float, close := false) -> void:
	sender.put_packet(JSON.stringify({
		"type": "sample",
		"number": 5,
		"hand": build(dx, close),
		"side": side,
	}).to_utf8_buffer())
	await create_timer(0.03).timeout
	receiver._process(0.03)


func send_missing(step: float = 0.05) -> void:
	sender.put_packet(JSON.stringify({
		"type": "sample",
		"number": -1,
		"hand": [],
		"side": "",
	}).to_utf8_buffer())
	await create_timer(0.005).timeout
	receiver._process(step)


## A frame with 21 landmarks that are unusable - one coordinate far outside the
## plausible range. MediaPipe does produce these while a hand travels fast.
func send_corrupt(step: float = 0.05) -> void:
	var points := hand(0.0)
	points[8] = [5.0, 0.5]
	sender.put_packet(JSON.stringify({
		"type": "sample",
		"number": 5,
		"hand": points,
		"side": "Right",
	}).to_utf8_buffer())
	await create_timer(0.005).timeout
	receiver._process(step)


## Hold the hand still until the stroke recogniser has re-armed (rest 0.15s plus
## the 0.5s cooldown). The label alternates on purpose: a flipping label used to
## be the thing that killed a stroke, and it must no longer matter at all.
func settle(frames: int = 24, close := false) -> void:
	for i in range(frames):
		await feed("Left" if i % 2 == 0 else "Right", 0.0, close)


func _run() -> void:
	receiver = Receiver.new()
	root.add_child(receiver)
	receiver.set_process(false)
	assert(receiver.listening, "loopback receiver binds")
	receiver.stroke_triggered.connect(func(kind): strokes.append(kind))
	receiver.hand_changed.connect(func(points): hand_events.append(points.size()))
	sender.set_dest_address("127.0.0.1", 4243)

	# --- the right hand reaches the preview and can slap --------------------
	receiver.strokes_enabled = true
	for i in range(3):
		await send("Right", 0.0)
	assert(receiver.hand_side == "Right", "the right hand is recognised as the right hand")
	assert(receiver.hand_landmarks.size() == 21, "the right hand feeds the live skeleton")
	assert(receiver.hand_state == "ok", "a centred hand is framed properly")
	assert(hand_events.size() >= 1 and hand_events[-1] == 21, "the preview is told about the 21 points")
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Right", step)
	assert(strokes == ["slap"], "a right-to-left sweep with the right hand fires exactly one slap")

	# --- the left hand is now the same control ------------------------------
	await settle()
	assert(receiver.hand_landmarks.size() == 21, "the left hand feeds the live skeleton too")
	assert(receiver.hand_state == "ok", "the left hand is framed the same way")
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Left", step)
	assert(strokes.size() == 2 and strokes[-1] == "slap", "the same sweep with the left hand fires the same slap")

	# --- a label that flips mid-sweep no longer breaks the stroke ------------
	await settle()
	var before: int = strokes.size()
	for index in range(6):
		await feed("Left" if index % 2 == 0 else "Right", -0.07 * index)
	assert(strokes.size() == before + 1 and strokes[-1] == "slap", "a flipping handedness label does not break a slap")

	# --- a few lost frames mid-gesture are not "no hand" ---------------------
	# A fast chop drops out of MediaPipe for a handful of frames. Clearing on the
	# first missing sample made the skeleton vanish and the status read "No hand
	# seen" while the player was still moving their hand.
	for i in range(3):
		await send("Right", 0.0)
	await send_missing(0.05)
	assert(receiver.hand_landmarks.size() == 21, "a short hole keeps the skeleton on screen")
	assert(receiver.hand_state == "ok", "a short hole does not report the hand as missing")
	# A good frame followed by an unreadable one must not erase the pose either:
	# these arrive exactly while the hand is moving.
	await send_corrupt()
	assert(receiver.hand_landmarks.size() == 21, "an unreadable frame keeps the last good pose")
	for i in range(8):
		await send_missing(0.05)
	assert(receiver.hand_landmarks.is_empty(), "a hole longer than the grace still clears the hand")
	assert(hand_events[-1] == 0, "the preview is told to fall back to its placeholder")

	# --- and the reason is named when the hand left the bottom of the frame --
	receiver.hand_landmarks = _hand_low()
	receiver._clear_hand()
	assert(receiver._lost_edge == "bottom", "a hand that vanished low is remembered as low")

	receiver.camera_pid = OS.get_process_id()
	receiver.age = 0.0
	receiver._has_camera_sample = true
	receiver.hand_state = "absent"
	assert(receiver.proximity_status() == "Hand dropped below the frame · start the chop higher", "a chop that leaves the frame is named")
	receiver._lost_edge = ""
	receiver.hand_state = "absent"
	assert(receiver.proximity_status() == "No hand seen · hold a hand up in front of the lens", "a missing hand is asked for, without naming a side")
	receiver.camera_pid = -1

	# --- the cooking station still has no strokes ----------------------------
	receiver.strokes_enabled = false
	for i in range(3):
		await send("Left", 0.0)
	assert(receiver.hand_landmarks.size() == 21, "the cooking station keeps both hands available")
	var cooking_before: int = strokes.size()
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Left", step)
	assert(strokes.size() == cooking_before, "strokes stay off outside the roasting board")

	# --- an unlabelled hand keeps the skeleton live and can still slap -------
	receiver.strokes_enabled = true
	await settle()
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("", step)
	assert(strokes.size() == cooking_before + 1 and strokes[-1] == "slap", "a hand with no label still slaps")

	# --- a hand this close still slaps --------------------------------------
	# Sitting close to the lens used to disable strokes entirely, so a player at
	# a desk could wave all day and never turn a duck.
	for i in range(3):
		await send("Right", 0.0, true)
	assert(receiver.hand_state == "near", "a close hand reads as too close")
	await settle(24, true)
	var close_before: int = strokes.size()
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Right", step, true)
	assert(strokes.size() == close_before + 1 and strokes[-1] == "slap", "a close hand still fires one slap")

	receiver.queue_free()
	await process_frame
	print("Either hand: both sides reach the skeleton and the stroke recogniser, flipping labels are harmless, cooking station unaffected")
	quit()

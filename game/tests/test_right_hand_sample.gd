extends SceneTree
## Right-hand gate on the roasting board.
##
## The camera worker mirrors every frame before inference, which inverts
## MediaPipe's handedness label: on a mirrored frame a "Left" label is the
## player's RIGHT hand. When the worker forwarded that label unchanged, the
## game's right-hand-only filter threw every sample away - the skeleton froze on
## its placeholder pose and neither the slap nor the chop could ever fire. This
## suite pins the contract both ways: the player's right hand must reach the
## preview AND the stroke recogniser, the player's left hand must reach neither.
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
var receiver
var sender := PacketPeerUDP.new()
var strokes: Array = []
var hand_events: Array = []


func _initialize() -> void:
	_run.call_deferred()


## A plausible open hand: palm span ~0.26 in aspect-corrected units, which sits
## between the far (0.085) and near (0.34) limits, and stays clear of the frame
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


func _run() -> void:
	receiver = Receiver.new()
	root.add_child(receiver)
	receiver.set_process(false)
	assert(receiver.listening, "loopback receiver binds")
	receiver.stroke_triggered.connect(func(kind): strokes.append(kind))
	receiver.hand_changed.connect(func(points): hand_events.append(points.size()))
	sender.set_dest_address("127.0.0.1", 4243)

	# --- the player's right hand reaches the preview -------------------------
	receiver.right_hand_only = true
	for i in range(3):
		await send("Right", 0.0)
	assert(receiver.hand_side == "Right", "the player's right hand is recognised as the right hand")
	assert(receiver.hand_landmarks.size() == 21, "the right hand feeds the live skeleton")
	assert(receiver.hand_state == "ok", "a centred hand is framed properly")
	assert(hand_events.size() >= 1 and hand_events[-1] == 21, "the preview is told about the 21 points")

	# --- and it can slap -----------------------------------------------------
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Right", step)
	assert(strokes == ["slap"], "a right-to-left sweep with the right hand fires exactly one slap")

	# --- the player's left hand is not the player's hand ---------------------
	# A single flipped label is what a fast sweep looks like from MediaPipe's side,
	# so it must stop the strokes without blanking the skeleton. Only a label that
	# keeps saying "Left" throws the hand away.
	await send("Left", 0.0)
	assert(receiver.hand_side == "Left", "a left label stops the hand counting as the player's hand")
	assert(receiver.hand_landmarks.size() == 21, "one flipped frame does not blank the skeleton")
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Left", step)
	assert(strokes == ["slap"], "a left-hand sweep fires nothing")
	for i in range(6):
		await send("Left", 0.0)
	assert(receiver.hand_side != "Right", "a sustained left hand never counts as the player's hand")
	assert(receiver.hand_landmarks.is_empty(), "a sustained left hand clears the live skeleton")
	assert(hand_events[-1] == 0, "the preview is told to fall back to its placeholder")
	# Guidance needs a live feed to speak; borrow our own pid so nothing is spawned.
	receiver.camera_pid = OS.get_process_id()
	receiver.age = 0.0
	assert(receiver.proximity_status() == "That is your left hand · show the right one", "a left hand is named instead of reading as no hand")
	receiver.camera_pid = -1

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

	# --- and the reason is named when the hand left the bottom of the frame --
	receiver.hand_landmarks = _hand_low()
	receiver._clear_hand()
	assert(receiver._lost_edge == "bottom", "a hand that vanished low is remembered as low")

	receiver.camera_pid = OS.get_process_id()
	receiver.age = 0.0
	receiver._has_camera_sample = true
	receiver.hand_state = "absent"
	assert(receiver.proximity_status() == "Hand dropped below the frame · start the chop higher", "a chop that leaves the frame is named")
	receiver.camera_pid = -1
	receiver._lost_edge = ""

	# --- the cooking station still accepts either hand -----------------------
	receiver.right_hand_only = false
	await send("Left", 0.0)
	assert(receiver.hand_landmarks.size() == 21, "the cooking station keeps both hands available")

	# --- an unlabelled hand keeps the skeleton live --------------------------
	receiver.right_hand_only = true
	await send("", 0.0)
	assert(receiver.hand_landmarks.size() == 21, "a missing label still shows the hand")

	# --- a hand this close still slaps --------------------------------------
	# Sitting close to the lens used to disable strokes entirely, so a player at
	# a desk could wave all day and never turn a duck.
	for i in range(3):
		await send("Right", 0.0, true)
	assert(receiver.hand_state == "near", "a close hand reads as too close")
	var before: int = strokes.size()
	for step in [0.0, -0.07, -0.14, -0.21, -0.28, -0.35]:
		await feed("Right", step, true)
	assert(strokes.size() == before + 1 and strokes[-1] == "slap", "a close hand still fires one slap")

	receiver.queue_free()
	await process_frame
	print("Right hand: label inversion, live skeleton, slap from the right hand, left hand ignored, cooking station unaffected")
	quit()

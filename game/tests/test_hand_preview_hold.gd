extends SceneTree
## The camera circle must never invent a hand, never lose one to a single dropped
## frame, and never shear the skeleton against the rim.
const Preview = preload("res://scenes/shift/hand_preview.gd")
const POSE := [
	Vector2(0.51, 0.91), Vector2(0.38, 0.78), Vector2(0.27, 0.67), Vector2(0.18, 0.55), Vector2(0.12, 0.45),
	Vector2(0.40, 0.56), Vector2(0.37, 0.41), Vector2(0.35, 0.27), Vector2(0.34, 0.14),
	Vector2(0.50, 0.53), Vector2(0.50, 0.37), Vector2(0.50, 0.22), Vector2(0.50, 0.10),
	Vector2(0.60, 0.55), Vector2(0.63, 0.40), Vector2(0.65, 0.28), Vector2(0.66, 0.17),
	Vector2(0.68, 0.61), Vector2(0.74, 0.49), Vector2(0.78, 0.39), Vector2(0.80, 0.30),
]
var preview
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	preview = Preview.new()
	preview.size = Vector2(195.5, 195.5)
	preview.live = true
	root.add_child(preview)
	# Drive _process by hand so the hold window is measured, not timed by the wall clock.
	preview.set_process(false)

	check(preview._shown().size() == 0, "an idle circle draws no hand at all")

	preview.set_gesture(5, "Right")
	preview.set_landmarks(hand(0.5, 0.5))
	step()
	check(preview._shown().size() == 21, "a real sample is drawn")
	check(preview._display_points.size() == 21, "display points follow the sample")

	preview.set_landmarks([])
	step()
	check(preview._shown().size() == 21, "one dropped frame keeps the last pose on screen")
	check(preview._shown_alpha() < 1.0, "the held pose fades instead of freezing at full strength")
	check(preview._shown_alpha() > 0.0, "the held pose is still visible while it fades")

	var frames := 0
	while preview._shown().size() == 21 and frames < 400:
		step()
		frames += 1
	check(preview._shown().size() == 0, "the bridge expires instead of pinning a ghost hand forever")
	check(frames >= 10 and frames <= 40, "the bridge lasts about a third of a second (%d frames)" % frames)

	preview.set_landmarks(hand(0.5, 0.5))
	step()
	check(preview._shown().size() == 21, "a returning hand is drawn straight away")

	# Shape fidelity: the same hand near the centre and pushed into the corner has
	# to keep its internal proportions. Clamping each joint to the rim sheared it
	# and read as "the gesture never shows completely".
	var middle := target_for(hand(0.5, 0.5))
	var corner := target_for(hand(0.14, 0.16))
	check(middle.size() == 21 and corner.size() == 21, "both placements produce a skeleton")
	var middle_palm := (middle[5] - middle[17]).length()
	var corner_palm := (corner[5] - corner[17]).length()
	check(absf(middle_palm - corner_palm) < 0.6, "the palm keeps its width at the rim")
	var middle_finger := (middle[0] - middle[12]).length()
	var corner_finger := (corner[0] - corner[12]).length()
	check(absf(middle_finger - corner_finger) < 0.6, "the fingers keep their length at the rim")
	var reach: float = preview.size.x * 0.42 + 0.01
	for point in corner:
		if (point - preview.size * 0.5).length() > reach:
			failures += 1
			break

	preview.queue_free()
	await process_frame
	print("Hand preview: hold bridge and shape fidelity; %d failures" % failures)
	quit(0 if failures == 0 else 1)


func target_for(points: Array) -> Array[Vector2]:
	preview.set_landmarks(points)
	# Pin the drift anchor on the palm so the measurement is about shape, not easing.
	var palm := Vector2.ZERO
	for index in [0, 5, 9, 13, 17]:
		palm += points[index]
	palm /= 5.0
	preview._anchor = palm
	return preview._live_target(1.0 / 60.0)


func hand(cx: float, cy: float) -> Array:
	var points: Array = []
	for item in POSE:
		points.append(Vector2(cx + (item.x - 0.5) * 0.9, cy + (item.y - 0.5) * 0.9))
	return points


func step() -> void:
	preview._process(1.0 / 60.0)


func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: " + message)

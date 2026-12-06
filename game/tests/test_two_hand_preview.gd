extends SceneTree
## Two hands must keep their real left/right order and both fit in the circle.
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


func hand(cx: float, cy: float, side := "Right") -> Array:
	var points: Array = []
	for item in POSE:
		var direction := -1.0 if side == "Left" else 1.0
		points.append(Vector2(cx + (item.x - 0.5) * 0.9 * direction, cy + (item.y - 0.5) * 0.9))
	return points


func bounds_center(points: Array) -> Vector2:
	var minimum: Vector2 = points[0]
	var maximum: Vector2 = points[0]
	for p in points:
		minimum = minimum.min(p)
		maximum = maximum.max(p)
	return (minimum + maximum) * 0.5


func _run() -> void:
	preview = Preview.new()
	preview.size = Vector2(195.5, 195.5)
	preview.live = true
	root.add_child(preview)
	preview.set_process(false)

	# Left hand on the left, right hand on the right.
	preview.set_landmarks(hand(0.30, 0.5, "Left"))
	preview.set_second_hand(hand(0.70, 0.5, "Right"))
	var layout: Dictionary = preview._two_hand_layout()
	var h1: Vector2 = layout["h1"]
	var h2: Vector2 = layout["h2"]
	check(h1.x < h2.x, "left hand stays left of the right hand")
	check(layout["palm"] < preview.PALM_PIXELS, "both hands shrink while shown together")
	var t1: Array = preview._live_target_from(preview.landmarks, h1, layout["palm"])
	var t2: Array = preview._live_target_from(preview.second_landmarks, h2, layout["palm"])
	check(t1.size() == 21 and t2.size() == 21, "both hands produce a skeleton")
	check(t1[4].x > t1[0].x and t2[4].x < t2[0].x, "selfie-view palm-facing left and right hands have inward-facing thumbs")
	check((t1[5] - t1[0]).cross(t1[17] - t1[0]) * (t2[5] - t2[0]).cross(t2[17] - t2[0]) < 0, "left and right palm geometry has opposite chirality")
	check(bounds_center(t1).distance_to(bounds_center(t2)) > preview.PALM_PIXELS, "hands are separated, not overlapping")

	# A single hand stays centred and full size.
	preview.set_second_hand([])
	preview.set_landmarks(hand(0.5, 0.5))
	var single: Array = preview._live_target(1.0 / 60.0)
	check(single.size() == 21, "a single hand still draws")
	check(bounds_center(single).distance_to(preview.size * 0.5) < 1.0, "a single hand stays centred")

	preview.queue_free()
	await process_frame
	print("Two-hand preview: %d failures" % failures)
	quit(0 if failures == 0 else 1)


func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: " + message)

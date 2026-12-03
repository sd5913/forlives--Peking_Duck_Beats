extends Control
## Fixed-size hand skeleton. Landmark geometry is scaled from the palm, so
## moving a hand closer to the lens does not resize its preview.

const CONNECTIONS := [
	[0, 1], [1, 2], [2, 3], [3, 4],
	[0, 5], [5, 6], [6, 7], [7, 8],
	[5, 9], [9, 10], [10, 11], [11, 12],
	[9, 13], [13, 14], [14, 15], [15, 16],
	[13, 17], [17, 18], [18, 19], [19, 20],
	[0, 17],
]

const REST_POSE := [
	Vector2(0.51, 0.91), Vector2(0.38, 0.78), Vector2(0.27, 0.67), Vector2(0.18, 0.55), Vector2(0.12, 0.45),
	Vector2(0.40, 0.56), Vector2(0.37, 0.41), Vector2(0.35, 0.27), Vector2(0.34, 0.14),
	Vector2(0.50, 0.53), Vector2(0.50, 0.37), Vector2(0.50, 0.22), Vector2(0.50, 0.10),
	Vector2(0.60, 0.55), Vector2(0.63, 0.40), Vector2(0.65, 0.28), Vector2(0.66, 0.17),
	Vector2(0.68, 0.61), Vector2(0.74, 0.49), Vector2(0.78, 0.39), Vector2(0.80, 0.30),
]

var landmarks: Array = []
var gesture_number := -1
var hand_side := ""
var _display_points: Array[Vector2] = []
## "" when the hand is framed properly, otherwise the receiver's state. Only
## changes the ring: the skeleton itself must keep reading as the same control.
var proximity := ""
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_landmarks(points: Array) -> void:
	landmarks = points.duplicate()
	if landmarks.size() != 21:
		_display_points.clear()
	queue_redraw()


func set_gesture(number: int, side: String = "") -> void:
	gesture_number = number
	hand_side = side


func set_proximity(state: String) -> void:
	if proximity == state:
		return
	proximity = state
	queue_redraw()


func _flat_gesture(number: int) -> Array:
	var pose: Array = REST_POSE.duplicate()
	# Fixed hand orientation and size. Closed fingers bend into the palm.
	for i in range(4):
		if i >= number:
			var base: int = 5 + i * 4
			var knuckle: Vector2 = pose[base]
			pose[base + 1] = knuckle + Vector2(0.0, 0.07)
			pose[base + 2] = knuckle + Vector2(0.01, 0.12)
			pose[base + 3] = knuckle + Vector2(0.015, 0.15)
	if number < 5:
		pose[2] = Vector2(0.36, 0.69)
		pose[3] = Vector2(0.41, 0.65)
		pose[4] = Vector2(0.45, 0.66)
	# Always show the player's left hand, with thumb on the right in the preview.
	for i in range(pose.size()):
		pose[i] = Vector2(1.0 - pose[i].x, pose[i].y)
	return pose


func _process(delta: float) -> void:
	if not proximity.is_empty():
		_pulse = fmod(_pulse + delta, 1.0)
		queue_redraw()
	if landmarks.size() != 21:
		return
	var target := normalized_positions(_flat_gesture(gesture_number if gesture_number >= 0 else 5), _flat_gesture(5))
	if _display_points.size() != 21:
		_display_points = target
	else:
		# Smooth display positions only; the rhythm input keeps its original timing.
		var weight := 1.0 - exp(-12.0 * minf(delta, 0.1))
		for i in range(21):
			_display_points[i] = _display_points[i].lerp(target[i], weight)
	queue_redraw()


func normalized_positions(points: Array, reference: Array = []) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if points.size() != 21:
		return result
	# Keep the same full-hand reference for every pose, so the palm stays fixed.
	var anchor_points: Array = reference if reference.size() == 21 else points
	var minimum: Vector2 = anchor_points[0]
	var maximum: Vector2 = anchor_points[0]
	for item in anchor_points:
		minimum = minimum.min(item)
		maximum = maximum.max(item)
	var center := (minimum + maximum) * 0.5
	var palm := maxf((anchor_points[5] - anchor_points[17]).length(), (anchor_points[0] - anchor_points[9]).length())
	var max_radius := 0.001
	for item in anchor_points:
		max_radius = maxf(max_radius, (item - center).length())
	var scale_factor := minf(43.0 / maxf(palm, 0.001), 63.0 / max_radius)
	for item in points:
		result.append(size * 0.5 + Vector2(0, -6) + (item - center) * scale_factor)
	return result


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.49
	draw_circle(center, radius, Color(0.12, 0.055, 0.025, 0.91))
	var ring := Color("f5bd64")
	var ring_width := 2.5
	if not proximity.is_empty():
		# Slow one-second breath, same language as the workbench hint frame.
		ring = Color("ffb454")
		ring_width = 2.5 + 1.8 * (0.5 + 0.5 * sin(_pulse * TAU))
	draw_arc(center, radius - 2.0, 0.0, TAU, 72, ring, ring_width, true)
	draw_arc(center, radius - 11.0, 0.0, TAU, 72, Color(1.0, 0.8, 0.48, 0.36), 1.5, true)
	var active := landmarks.size() == 21
	var points := _display_points if active and _display_points.size() == 21 else normalized_positions(_flat_gesture(gesture_number if active and gesture_number >= 0 else 5), _flat_gesture(5))
	var line_color := Color("ffe0a2") if active else Color(0.93, 0.70, 0.39, 0.62)
	var joint_color := Color("fff2cf") if active else Color(0.98, 0.82, 0.55, 0.68)
	for edge in CONNECTIONS:
		draw_line(points[edge[0]], points[edge[1]], line_color, 3.0, true)
	for point in points:
		draw_circle(point, 3.3, joint_color)
	draw_circle(Vector2(size.x * 0.5 - 8.5, size.y - 37), 4.0, Color("70d889") if active else Color("ad8061"))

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_landmarks(points: Array) -> void:
	landmarks = points.duplicate()
	queue_redraw()


func normalized_positions(points: Array) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if points.size() != 21:
		return result
	var center := Vector2.ZERO
	for item in points:
		center += item
	center /= 21.0
	var palm := maxf((points[5] - points[17]).length(), (points[0] - points[9]).length())
	var max_radius := 0.001
	for item in points:
		max_radius = maxf(max_radius, (item - center).length())
	var scale_factor := minf(43.0 / maxf(palm, 0.001), 63.0 / max_radius)
	for item in points:
		result.append(size * 0.5 + (item - center) * scale_factor)
	return result


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.49
	draw_circle(center, radius, Color(0.12, 0.055, 0.025, 0.91))
	draw_arc(center, radius - 2.0, 0.0, TAU, 72, Color("f5bd64"), 5.0, true)
	draw_arc(center, radius - 11.0, 0.0, TAU, 72, Color(1.0, 0.8, 0.48, 0.36), 1.5, true)
	var active := landmarks.size() == 21
	var points := normalized_positions(landmarks if active else REST_POSE)
	var line_color := Color("ffe0a2") if active else Color(0.93, 0.70, 0.39, 0.62)
	var joint_color := Color("fff2cf") if active else Color(0.98, 0.82, 0.55, 0.68)
	for edge in CONNECTIONS:
		draw_line(points[edge[0]], points[edge[1]], line_color, 3.0, true)
	for point in points:
		draw_circle(point, 3.3, joint_color)
	draw_circle(Vector2(size.x * 0.5, size.y - 18), 4.0, Color("70d889") if active else Color("ad8061"))

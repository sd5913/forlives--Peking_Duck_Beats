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

## Drawn width of the palm (index knuckle to pinky knuckle) in preview pixels.
## 43 filled most of a 195 px circle, which left no margin for a sweep - the hand
## looked crammed against the ring. 36 keeps a visible gap all round.
const PALM_PIXELS := 36.0
## Hard ceiling on the drawn distance from the palm, so an exaggerated pose can
## never reach the ring.
const HAND_RADIUS := 53.0

var landmarks: Array = []
var gesture_number := -1
var hand_side := ""
## True on the roasting board: draw the real 21 landmarks instead of a canned
## finger-count pose, so a slap and a chop visibly move the skeleton.
var live := false
var _display_points: Array[Vector2] = []
## Second hand drawn by the cooking station's two-hand fold. Empty when only one
## hand (or none) is tracked, so the preview never invents a partner hand.
var second_landmarks: Array = []
var _second_display_points: Array[Vector2] = []
## "" when the hand is framed properly, otherwise the receiver's state. Only
## changes the ring: the skeleton itself must keep reading as the same control.
var proximity := ""
var _pulse := 0.0
## Last palm centre seen, kept for diagnostics. Placement no longer drifts from
## it: the skeleton is always drawn centred on the circle.
var _anchor := Vector2(0.5, 0.5)
var _flash := 0.0
var _flash_kind := ""
## Rotation of the "searching" dashes drawn while the roasting board waits for a
## hand. A frozen placeholder pose used to read as a working tracker.
var _spin := 0.0
const IDLE_SPIN := 1.1
## MediaPipe drops the hand for a frame or two whenever it moves fast - exactly
## during a slap. Blanking the skeleton on the first missing sample is what made
## the preview look like it "stops the moment I move", so the last detected pose
## is held (and faded) for a moment before the search dashes come back.
const HOLD_SECONDS := 0.35
var _held: Array = []
var _hold_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_landmarks(points: Array) -> void:
	landmarks = points.duplicate()
	if landmarks.size() == 21:
		_held = landmarks.duplicate()
		_hold_left = HOLD_SECONDS
	queue_redraw()


func set_second_hand(points: Array) -> void:
	second_landmarks = points.duplicate() if points.size() == 21 else []
	_second_display_points = []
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


## One gold pulse when a stroke is recognised: the player must never wonder
## whether the slap registered.
func flash_stroke(kind: String) -> void:
	_flash = 1.0
	_flash_kind = kind
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta / 0.35)
		queue_redraw()
	if not proximity.is_empty():
		_pulse = fmod(_pulse + delta, 1.0)
		queue_redraw()
	# Whether a sample arrived THIS frame - not whether something is left to draw,
	# otherwise the bridged pose would keep the hold timer from ever expiring.
	var tracked := landmarks.size() == 21
	if live and not tracked:
		if _hold_left > 0.0:
			_hold_left = maxf(0.0, _hold_left - delta)
			queue_redraw()
		else:
			_spin = fmod(_spin + delta * IDLE_SPIN, TAU)
			queue_redraw()
	if not tracked:
		return
	var target: Array[Vector2]
	var second_target: Array[Vector2] = []
	if live and second_landmarks.size() == 21:
		var layout := _two_hand_layout()
		target = _live_target_from(landmarks, layout["h1"], layout["palm"])
		second_target = _live_target_from(second_landmarks, layout["h2"], layout["palm"])
	else:
		target = _live_target(delta) if live else normalized_positions(_flat_gesture(gesture_number if gesture_number >= 0 else 5), _flat_gesture(5))
	if target.size() != 21:
		return
	var weight := 1.0 - exp(-12.0 * minf(delta, 0.1))
	if _display_points.size() != 21:
		_display_points = target
	else:
		# Smooth display positions only; the rhythm input keeps its original timing.
		for i in range(21):
			_display_points[i] = _display_points[i].lerp(target[i], weight)
	if second_target.size() == 21:
		if _second_display_points.size() != 21:
			_second_display_points = second_target
		else:
			for i in range(21):
				_second_display_points[i] = _second_display_points[i].lerp(second_target[i], weight)
	queue_redraw()


## The 21 points actually drawn: the live sample, or the last good one while a
## short tracking dropout is bridged.
func _shown() -> Array:
	if landmarks.size() == 21:
		return landmarks
	if _hold_left > 0.0 and _held.size() == 21:
		return _held
	return []


## 1.0 while a real sample is on screen, fading to 0 across the dropout bridge.
func _shown_alpha() -> float:
	if landmarks.size() == 21:
		return 1.0
	return clampf(_hold_left / HOLD_SECONDS, 0.0, 1.0)


## Live skeleton with a fixed drawn size, pinned to the middle of the circle. The
## palm sets the scale, so distance from the lens never changes how big the hand
## looks, and the hand's own bounding-box centre is what sits on the hub: a hand
## held at the edge of the camera frame still draws centred instead of drifting
## against the rim. Strokes are judged on the raw landmarks by the receiver, so
## nothing here can affect recognition - the gold ring and arrow carry that.
func _live_target(_delta: float) -> Array[Vector2]:
	var source := _shown()
	if source.size() == 21:
		var palm_center := Vector2.ZERO
		for index in [0, 5, 9, 13, 17]:
			palm_center += source[index]
		palm_center /= 5.0
		_anchor = palm_center
	return _live_target_from(source)


func _live_target_from(source: Array, hub: Vector2 = Vector2.INF, palm_pixels: float = PALM_PIXELS) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if source.size() != 21:
		return result
	var palm := maxf((source[5] - source[17]).length(), 0.001)
	# Centre on the bounding box, not the palm: the fingers reach much further
	# than the wrist, so a palm-centred hand always sat high in the circle.
	var minimum: Vector2 = source[0]
	var maximum: Vector2 = source[0]
	for item in source:
		minimum = minimum.min(item)
		maximum = maximum.max(item)
	var middle := (minimum + maximum) * 0.5
	var offsets: Array[Vector2] = []
	for item in source:
		offsets.append((item - middle) * (palm_pixels / palm))
	# Shrink the whole hand rather than clamping joints: clamping each point to
	# the rim sheared the shape, which read as "the gesture never shows completely".
	var spread := 0.001
	for offset in offsets:
		spread = maxf(spread, offset.length())
	var limit := size.x * 0.42
	var room := limit * 0.78
	if spread > room:
		var squeeze := room / spread
		for index in range(offsets.size()):
			offsets[index] *= squeeze
	if hub == Vector2.INF:
		hub = size * 0.5
	for offset in offsets:
		result.append(hub + offset)
	return result


## Horizontal centre of a hand's 21 landmarks, in the same normalised frame the
## camera sent, so two hands can keep their real left/right relationship.
func _hand_center(source: Array) -> Vector2:
	var minimum: Vector2 = source[0]
	var maximum: Vector2 = source[0]
	for item in source:
		minimum = minimum.min(item)
		maximum = maximum.max(item)
	return (minimum + maximum) * 0.5


## Place both hands side by side like the real frame: each hand's hub follows its
## real horizontal centre, and both hands shrink so they fit inside the circle at
## the same time without overlapping.
func _two_hand_layout() -> Dictionary:
	var c1 := _hand_center(landmarks)
	var c2 := _hand_center(second_landmarks)
	var mid := (c1.x + c2.x) * 0.5
	# Keep the real left/right order and spacing, but never let the two hubs sit
	# closer than a minimum span, otherwise nearly-touching hands overlap again.
	var span := maxf(absf(c1.x - c2.x), 0.35)
	var pad := size.x * 0.20
	var usable := size.x - 2.0 * pad
	var h1 := Vector2(pad + (c1.x - (mid - span * 0.5)) / span * usable, size.y * 0.5)
	var h2 := Vector2(pad + (c2.x - (mid - span * 0.5)) / span * usable, size.y * 0.5)
	return {"h1": h1, "h2": h2, "palm": PALM_PIXELS * 0.45}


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
	var scale_factor := minf(PALM_PIXELS / maxf(palm, 0.001), HAND_RADIUS / max_radius)
	for item in points:
		result.append(size * 0.5 + Vector2(0, -6) + (item - center) * scale_factor)
	return result


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.49
	var shown := _shown()
	var active := shown.size() == 21
	draw_circle(center, radius, Color(0.12, 0.055, 0.025, 0.91))
	var ring := Color("f5bd64")
	var ring_width := 2.5
	if not proximity.is_empty():
		# Slow one-second breath, same language as the workbench hint frame.
		ring = Color("ffb454")
		ring_width = 2.5 + 1.8 * (0.5 + 0.5 * sin(_pulse * TAU))
	draw_arc(center, radius - 2.0, 0.0, TAU, 72, ring, ring_width, true)
	draw_arc(center, radius - 11.0, 0.0, TAU, 72, Color(1.0, 0.8, 0.48, 0.36), 1.5, true)
	if live and not active:
		# Searching: eight slow dashes turn while the board waits for a hand,
		# so an empty frame never looks like a hand that is being tracked.
		var dash := Color(1.0, 0.8, 0.48, 0.45)
		for i in range(8):
			var start := _spin + float(i) * TAU / 8.0
			draw_arc(center, radius - 20.0, start, start + TAU / 16.0, 8, dash, 2.0, true)
	if _flash > 0.0:
		# Recognition pulse: the ring brightens and a matching arrow shows which
		# stroke was accepted (left for a slap, down for a chop).
		var gold := Color(1.0, 0.89, 0.55, 0.9 * _flash)
		draw_arc(center, radius - 6.0 + (1.0 - _flash) * 22.0, 0.0, TAU, 72, gold, 2.0 + 3.0 * _flash, true)
		if _flash_kind in ["slap", "chop"]:
			var tip := center + (Vector2(-1, 0) if _flash_kind == "slap" else Vector2(0, 1)) * (radius - 22.0)
			var tail := center + (Vector2(1, 0) if _flash_kind == "slap" else Vector2(0, -1)) * 10.0
			draw_line(tail, tip, gold, 3.0, true)
			var side := tip + (Vector2(1, 0) if _flash_kind == "slap" else Vector2(0, -1)) * 9.0
			draw_colored_polygon(PackedVector2Array([tip + (tip - tail).normalized() * 6.0, side + Vector2(0, -5), side + Vector2(0, 5)]), gold)
	if live and not active:
		# Nothing detected: no invented hand here. A canned pose is what made the
		# preview look like it was "recognising a fixed gesture", so the searching
		# dashes carry the whole "waiting for you" message.
		return
	var points := _display_points if active and _display_points.size() == 21 else normalized_positions(_flat_gesture(gesture_number if active and gesture_number >= 0 else 5), _flat_gesture(5))
	# Tracking dropouts fade instead of blinking out.
	var fade := _shown_alpha() if active else 1.0
	# The cooking station keeps its canned 1-5 poses, but dimmer than live input.
	var idle_alpha := 0.40 if live else 0.62
	var line_color := Color("ffe0a2") if active else Color(0.93, 0.70, 0.39, idle_alpha)
	var joint_color := Color("fff2cf") if active else Color(0.98, 0.82, 0.55, idle_alpha + 0.06)
	line_color.a *= fade
	joint_color.a *= fade
	for edge in CONNECTIONS:
		draw_line(points[edge[0]], points[edge[1]], line_color, 3.0, true)
	for point in points:
		draw_circle(point, 3.3, joint_color)
	if live and second_landmarks.size() == 21:
		var second_points: Array[Vector2] = _second_display_points
		if second_points.size() != 21:
			var layout := _two_hand_layout()
			second_points = _live_target_from(second_landmarks, layout["h2"], layout["palm"])
		if second_points.size() == 21:
			var second_line := Color("9fd4ff")
			var second_joint := Color("d6ecff")
			for edge in CONNECTIONS:
				draw_line(second_points[edge[0]], second_points[edge[1]], second_line, 3.0, true)
			for point in second_points:
				draw_circle(point, 2.8, second_joint)

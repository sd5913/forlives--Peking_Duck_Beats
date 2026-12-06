extends RefCounted
## Fast rhythm gestures: pinch edge, short spoon arc, and a two-hand inward fold.
## The caller arms the type printed on the current chart cue. No drag-and-drop.
var action := "place"
var previous: Array = []
var identity: Array = []
var anchor: Array = []
var path: Array = []
var last_time := -1.0
var last_emit := -100.0
var rest := 0.0
var locked := false
var progress := 0.0
var opened_once := false
var closed_frames := 0
var moving_until := -1.0
var last_movement_time := -1.0

func reset() -> void:
	previous.clear()
	identity.clear()
	anchor.clear()
	path.clear()
	last_time = -1.0
	last_emit = -100.0
	rest = 0.0
	locked = false
	progress = 0.0
	opened_once = false
	closed_frames = 0
	moving_until = -1.0
	last_movement_time = -1.0

static func extract(points: Array, side: String, aspect: float) -> Dictionary:
	if points.size() != 21 or not is_finite(aspect) or aspect <= 0:
		return {}
	var p: Array[Vector2] = []
	for v in points:
		if not v is Array or v.size() < 2 or not (v[0] is float or v[0] is int) or not (v[1] is float or v[1] is int):
			return {}
		var point := Vector2(float(v[0]) * aspect, float(v[1]))
		if not point.is_finite():
			return {}
		p.append(point)
	var size := p[0].distance_to(p[9])
	if size < 0.025 or size > 0.8:
		return {}
	var center := Vector2.ZERO
	for i in [0, 5, 9, 13, 17]:
		center += p[i] / 5.0
	var fingers := 0
	for pair in [[8, 6], [12, 10], [16, 14], [20, 18]]:
		if p[pair[0]].distance_to(p[0]) < p[pair[1]].distance_to(p[0]) * 1.12:
			fingers += 1
	return {"side": side, "x": center.x, "y": center.y, "size": size, "pinch": p[4].distance_to(p[8]) / size, "grip": fingers >= 3, "folded": fingers, "angle": (p[17] - p[5]).angle()}

func update(hands: Array, now: float) -> String:
	if not is_finite(now) or (last_time >= 0 and (now <= last_time or now - last_time > .22)):
		reset()
		return ""
	var dt := 0.0 if last_time < 0 else minf(.1, now - last_time)
	last_time = now
	if action == "roll":
		if hands.size() < 2:
			# A fold needs both hands, but one dropped frame must not clear the
			# anchor mid-fold. Keep the anchor and wait; a real release is caught
			# by the note window or the next cooking-kind switch.
			previous.clear()
			return ""
	elif hands.size() != 1:
		reset()
		return ""
	hands = hands.duplicate()
	hands.sort_custom(func(a, b): return a.x < b.x)
	var ids: Array = hands.map(func(h): return h.side)
	if action != "roll" and not identity.is_empty() and ids != identity:
		reset()
		return ""
	identity = ids
	var center := Vector2.ZERO
	var size := 0.0
	var closed := true
	var opened := true
	for h in hands:
		center += Vector2(h.x, h.y) / hands.size()
		size += float(h.size) / hands.size()
		closed = closed and h.pinch < .36
		opened = opened and h.pinch > .62
	var travel := 0.0
	if not previous.is_empty():
		travel = center.distance_to(previous[0]) / size
		if travel > 1.8:
			reset()
			return ""
		rest = rest + dt if travel < .025 else 0.0
	previous = [center]
	# A smear keeps the HOLD alive whenever the spoon actually moves, however
	# slowly and in either direction. Speed and curvature do not gate the sauce.
	if action == "spread" and (hands[0].grip or closed) and travel >= .003:
		moving_until = now + .05
		last_movement_time = now
	if locked:
		# A completed fold remains locked until the next cue resets this detector.
		if action == "roll":
			return ""
		if now - last_emit >= .15 and (opened or (action == "spread" and rest >= .10)):
			reset()
			opened_once = opened
		return ""
	var done := false
	if action == "place":
		# Opening only rearms the pinch. The CLOSED edge is the beat, not release.
		opened_once = opened_once or opened
		closed_frames = closed_frames + 1 if closed else 0
		progress = minf(1, float(closed_frames) / 2)
		done = opened_once and closed_frames >= 2
	elif action == "spread":
		if not (hands[0].grip or closed):
			path.clear()
			return ""
		# Straight-line smear. Speed and curvature do not matter: a slow drag
		# counts the same as a quick one. Only net travel from where the spoon
		# first started moving is judged, so the player can smear at any pace.
		if path.is_empty():
			path.append([now, center])
		var displacement := center.distance_to(path[0][1]) / size
		progress = minf(1, displacement / .15)
		done = displacement >= .15
	elif action == "roll":
		# Keep both palms in place. The fingers themselves go from open to bent.
		var both_open: bool = hands.all(func(h): return int(h.get("folded", 0)) <= 1)
		var both_bent: bool = hands.all(func(h): return int(h.get("folded", 0)) >= 2)
		opened_once = opened_once or both_open
		closed_frames = closed_frames + 1 if both_bent and opened_once else 0
		progress = minf(1, float(closed_frames) / 2)
		done = opened_once and closed_frames >= 2

	if done:
		locked = true
		last_emit = now
		progress = 1
		return action
	return ""

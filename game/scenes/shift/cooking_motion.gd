extends RefCounted
## Cooking-only port of the team's tested motion lab. Coordinates are normalized
## by wrist-to-middle-knuckle length, never by screen pixels. No roasting rules.
var action := "place"
var anchor: Array = []
var previous: Array = []
var origins: Array = []
var identity: Array = []
var path: Array[Vector2] = []
var last_time := -1.0
var last_emit := -100.0
var rest := 0.0
var folded := false
var locked := false
var progress := 0.0

func reset() -> void:
	anchor.clear()
	previous.clear()
	origins.clear()
	identity.clear()
	path.clear()
	last_time = -1.0
	last_emit = -100.0
	rest = 0.0
	folded = false
	locked = false
	progress = 0.0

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
	return {"side": side, "x": center.x, "y": center.y, "size": size, "pinch": p[4].distance_to(p[8]) / size, "grip": fingers >= 3}

func update(hands: Array, now: float) -> String:
	if not is_finite(now) or (last_time >= 0 and (now <= last_time or now - last_time > 0.22)):
		reset()
		return ""
	var dt := 0.0 if last_time < 0 else minf(0.1, now - last_time)
	last_time = now
	if hands.size() != (2 if action == "roll" else 1):
		reset()
		return ""
	hands = hands.duplicate()
	hands.sort_custom(func(a, b): return a.x < b.x)
	var ids: Array = hands.map(func(h): return h.side)
	if (ids.size() == 2 and ids[0] == ids[1]) or (not identity.is_empty() and ids != identity):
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
		closed = closed and h.pinch < 0.36
		opened = opened and h.pinch > 0.62
	if not previous.is_empty():
		var travel := center.distance_to(previous[0]) / size
		if travel > 1.8:
			reset()
			return ""
		rest = rest + dt if travel < 0.10 else 0.0
	previous = [center]
	if locked:
		if now - last_emit > 0.45 and (rest >= 0.22 if action == "spread" else opened):
			reset()
		return ""
	if anchor.is_empty():
		if not closed and not (action == "spread" and hands[0].grip):
			return ""
		anchor = [center, size, now, absf(hands[-1].x - hands[0].x)]
		origins = hands.map(func(h): return Vector2(h.x, h.y))
		return ""
	var elapsed := now - float(anchor[2])
	var scale: float = anchor[1]
	var origin: Vector2 = anchor[0]
	if elapsed > 3.0:
		reset()
		return ""
	path.append(center)
	if path.size() > 150:
		path.pop_front()
	var done := false
	if action == "place":
		var dy := (center.y - origin.y) / scale
		progress = clampf(dy / 0.40, 0, 1)
		done = opened and dy >= 0.40 and elapsed >= 0.15
		if opened and not done:
			reset()
	elif action == "spread":
		if not (hands[0].grip or closed):
			reset()
			return ""
		if path.size() >= 10:
			var low := path[0]
			var high := low
			for point in path:
				low = low.min(point)
				high = high.max(point)
			var middle := (low + high) * 0.5
			var minimum := INF
			var maximum := 0.0
			var mean := 0.0
			var sweep := 0.0
			var travel := 0.0
			for i in path.size():
				var radius := path[i].distance_to(middle) / scale
				minimum = minf(minimum, radius)
				maximum = maxf(maximum, radius)
				mean += radius / path.size()
				if i > 0:
					var step := wrapf((path[i] - middle).angle() - (path[i - 1] - middle).angle(), -PI, PI)
					sweep += step
					travel += absf(step)
			progress = minf(1.0, absf(sweep) / (PI * 1.75))
			done = elapsed >= 0.35 and elapsed <= 2.8 and mean > 0.22 and mean < 1.5 and minimum > 0.10 and maximum / maxf(0.01, minimum) < 3 and absf(sweep) > PI * 1.75 and absf(sweep) / maxf(0.000001, travel) > 0.82 and path[0].distance_to(path[-1]) / scale < 0.5
	elif action == "roll":
		if not closed or float(anchor[3]) < 0.8 * scale:
			reset()
			return ""
		var inward := minf(hands[0].x - origins[0].x, origins[1].x - hands[1].x) / scale
		var push := minf(hands[0].y - origins[0].y, hands[1].y - origins[1].y) / scale
		folded = folded or inward >= 0.20
		progress = 0.5 * clampf(inward / 0.20, 0, 1) + (0.5 * clampf(push / 0.50, 0, 1) if folded else 0.0)
		done = folded and push >= 0.50 and elapsed >= 0.25 and elapsed <= 2.8
	if done:
		locked = true
		last_emit = now
		progress = 1.0
		return action
	return ""

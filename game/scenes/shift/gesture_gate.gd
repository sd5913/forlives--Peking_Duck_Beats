extends RefCounted
## Suppress held gestures; rhythm mode can accept a stable change of pose.
var stable_seconds := 0.5
var release_seconds := 0.25
var candidate := -1
var held_seconds := 0.0
var neutral_seconds := 0.0
var armed := true
var allow_changed_gesture := false
var last_triggered := -1


func invalidate() -> void:
	armed = false
	last_triggered = -1
	candidate = -1
	held_seconds = 0.0
	neutral_seconds = 0.0


func sample(number: int, delta: float) -> int:
	if delta <= 0.0:
		return -1
	if number < 0 or number > 5:
		candidate = -1
		held_seconds = 0.0
		neutral_seconds += delta
		if neutral_seconds >= release_seconds:
			armed = true
			last_triggered = -1
		return -1
	neutral_seconds = 0.0
	if not armed and (not allow_changed_gesture or last_triggered < 0 or number == last_triggered):
		candidate = -1
		held_seconds = 0.0
		return -1
	if candidate != number:
		candidate = number
		held_seconds = 0.0
	held_seconds += delta
	if held_seconds + 0.00001 >= stable_seconds:
		armed = false
		last_triggered = number
		return number
	return -1

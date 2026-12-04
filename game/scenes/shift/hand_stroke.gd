extends RefCounted
## Motion gestures for the roasting station: a slap that sweeps right to left, and
## a downward chop. Pure math on the palm trajectory, so the test suite can feed
## synthetic paths without a camera or a scene.

## Sliding window of palm samples. A gesture that takes 0.6s - a first-timer's
## careful wave - has to fit inside it, otherwise the window trims the start of the
## stroke and the travel never adds up. Two cues are 0.6s apart on the board, but
## firing clears the samples and starts a 0.5s cooldown, so a long window cannot
## turn one motion into two events.
const WINDOW := 0.50
## Only the palm's PATH is judged - no hand shape, no palm angle, no finger pose.
## A fist, a flat palm and a knife hand all sweep the same point, so the gesture
## is recognised by motion alone. Both spans are measured as travel along the path,
## so a stroke at 20 or 30 degrees costs the same effort as a flat one.
const SLAP_SPAN := 0.22
const CHOP_SPAN := 0.20
## The long axis has to dominate, otherwise every diagonal wave reads as a stroke.
## 1.3 still refuses a clean 45-degree wave (ratio 1.0) but lets a stroke drift up
## to about 37 degrees off axis, which is what a real arm actually does.
const AXIS_RATIO := 1.3
const COOLDOWN := 0.5
const REST_SPEED := 0.34
const REST_HOLD := 0.15
## Belt and braces on top of the rest rule: if no frames were fed (hand out of
## frame, camera hiccup) the rest timer never accumulates, so a long silence also
## re-arms the gesture.
const REARM_SECONDS := 0.9
## Screen coordinates: y grows downward, so a right-to-left sweep has dx < 0.
const SLAP_DIRECTION := -1.0

var _samples: Array = []
var _cooldown := 0.0
var _rest := 0.0
var _armed := true
var _fired_at := -100.0
## Last emitted stroke, for the preview's feedback ring.
var last_kind := ""


func reset() -> void:
	_samples.clear()
	_cooldown = 0.0
	_rest = 0.0
	_armed = true
	last_kind = ""


## Feed one palm position per frame. Returns "slap", "chop" or "".
func feed(palm: Vector2, now: float, delta: float) -> String:
	var step := clampf(delta, 0.0, 0.1)
	_cooldown = maxf(0.0, _cooldown - step)
	if now - _fired_at > REARM_SECONDS:
		_armed = true
	_samples.append({"t": now, "p": palm})
	while _samples.size() > 1 and now - float(_samples[0].t) > WINDOW:
		_samples.pop_front()
	if _samples.size() < 3:
		return ""
	var first: Vector2 = _samples[0].p
	var last: Vector2 = _samples[-1].p
	var span: float = now - float(_samples[0].t)
	if span < 0.1:
		return ""
	# Speed is measured on the window, not frame to frame: a single jittery frame
	# must not look like a stroke, and a held hand must not keep counting as one.
	var speed: float = (last - first).length() / span
	if speed < REST_SPEED:
		_rest += step
		if _rest >= REST_HOLD:
			_armed = true
		return ""
	_rest = 0.0
	if not _armed or _cooldown > 0.0:
		return ""
	var dx: float = last.x - first.x
	var dy: float = last.y - first.y
	# Travel is the whole path length, not its x or y component. Measuring a slap by
	# dx alone meant a sweep drifting 30 degrees down needed 15% more travel than a
	# flat one to pass, so the same effort was accepted or rejected depending on the
	# angle of the arm. Direction is still checked separately, by AXIS_RATIO.
	var travel: float = Vector2(dx, dy).length()
	var kind := ""
	if travel >= SLAP_SPAN and SLAP_DIRECTION * dx > 0.0 and absf(dx) / maxf(absf(dy), 0.02) >= AXIS_RATIO:
		kind = "slap"
	elif travel >= CHOP_SPAN and dy > 0.0 and dy / maxf(absf(dx), 0.02) >= AXIS_RATIO:
		kind = "chop"
	if kind.is_empty():
		return ""
	_armed = false
	_cooldown = COOLDOWN
	_fired_at = now
	last_kind = kind
	_samples.clear()
	return kind

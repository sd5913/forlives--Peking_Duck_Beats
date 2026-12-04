extends SceneTree
## Motion recogniser for the roasting board: right-to-left slap, downward chop,
## exactly one event per stroke, and nothing at all for slow or diagonal motion.

const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
const Stroke = preload("res://scenes/shift/hand_stroke.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_interruption_discards_partial_motion()
	_slap_sweeps_right_to_left()
	_short_sweep_still_counts()
	_slap_wrong_direction_is_ignored()
	_chop_goes_down()
	_off_axis_chop_still_counts()
	_diagonal_is_ignored()
	_slow_drift_is_ignored()
	_cooldown_swallows_the_second_swipe()
	print("Hand stroke: right-to-left slap, downward chop, one event per stroke, cooldown and rejected motions passed")
	quit()


func _slap_sweeps_right_to_left() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.86, 0.5), Vector2(0.44, 0.51), 0.3)
	assert(hits == ["slap"], "a right-to-left sweep is one slap, got %s" % [hits])


## A slack, short wave has to count too: the threshold used to sit at 0.28, which
## meant the player had to cross more than a quarter of the camera to register.
func _short_sweep_still_counts() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.80, 0.5), Vector2(0.56, 0.5), 0.3)
	assert(hits == ["slap"], "a short right-to-left wave still lands, got %s" % [hits])


func _slap_wrong_direction_is_ignored() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.44, 0.5), Vector2(0.86, 0.5), 0.3)
	assert(hits.is_empty(), "left to right is not the roasting slap, got %s" % [hits])


func _chop_goes_down() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.5, 0.26), Vector2(0.51, 0.68), 0.3)
	assert(hits == ["chop"], "a downward cut is one chop, got %s" % [hits])


## A chop is never perfectly vertical. Ratio here is 0.32 / 0.22 = 1.45, which the
## old 1.6 rule threw away; a real arm drifts sideways on the way down.
func _off_axis_chop_still_counts() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.60, 0.28), Vector2(0.38, 0.60), 0.3)
	assert(hits == ["chop"], "a slightly slanted cut still lands, got %s" % [hits])


func _diagonal_is_ignored() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.72, 0.32), Vector2(0.44, 0.60), 0.3)
	assert(hits.is_empty(), "a diagonal wave is neither stroke, got %s" % [hits])


func _slow_drift_is_ignored() -> void:
	var stroke = Stroke.new()
	var hits := _sweep(stroke, Vector2(0.80, 0.5), Vector2(0.48, 0.5), 1.2)
	assert(hits.is_empty(), "moving the hand slowly is not a slap, got %s" % [hits])


func _cooldown_swallows_the_second_swipe() -> void:
	var stroke = Stroke.new()
	var now := 0.0
	var first := _sweep(stroke, Vector2(0.86, 0.5), Vector2(0.44, 0.5), 0.3, now)
	now += 0.3
	assert(first == ["slap"], "the first sweep lands")
	# A second sweep starting 0.1s later must not produce a second event: the hand
	# has not rested, and the board would otherwise double-turn a duck.
	var second := _sweep(stroke, Vector2(0.86, 0.5), Vector2(0.44, 0.5), 0.3, now + 0.1)
	assert(second.is_empty(), "a swipe inside the cooldown is ignored, got %s" % [second])
	# After the cooldown and a rest, the gesture is armed again.
	var third := _sweep(stroke, Vector2(0.86, 0.5), Vector2(0.44, 0.5), 0.3, now + 1.1)
	assert(third == ["slap"], "the gesture re-arms after resting, got %s" % [third])


## Walks a straight line in 30 steps and collects every stroke reported.
func _sweep(stroke, from: Vector2, to: Vector2, duration: float, start: float = 0.0) -> Array:
	var hits: Array = []
	var steps := 12
	var dt := duration / float(steps)
	for i in range(steps + 1):
		var weight := float(i) / float(steps)
		var palm := from.lerp(to, weight)
		var kind: String = stroke.feed(palm, start + dt * float(i), dt)
		if not kind.is_empty():
			hits.append(kind)
	return hits


func _interruption_discards_partial_motion() -> void:
	var receiver = Receiver.new()
	for i in range(3):
		assert(receiver.stroke.feed(Vector2(0.80 - 0.075 * i, 0.5), 0.06 * i, 0.06).is_empty())
	# Pause, popup and navigation use invalidate(). The remaining short fragment
	# must not complete a sweep begun before that interruption.
	receiver.invalidate()
	for i in range(3):
		assert(receiver.stroke.feed(Vector2(0.56 - 0.01 * i, 0.5), 0.18 + 0.06 * i, 0.06).is_empty(), "old motion cannot cross an input boundary")
	receiver.free()

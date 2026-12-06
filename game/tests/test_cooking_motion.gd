extends SceneTree
const Motion = preload("res://scenes/shift/cooking_motion.gd")
const Round = preload("res://scenes/rhythm/rhythm_round.gd")
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
func hand(x: float, y: float, pinch := .2, side := "Left") -> Dictionary:
	return {"side": side, "x": x, "y": y, "size": .2, "pinch": pinch, "grip": true}
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for side in ["Left", "Right"]:
		var m := Motion.new()
		m.update([hand(.5, .4, .8, side)], 0)
		assert(m.update([hand(.5, .4, .2, side)], .033) == "")
		assert(m.update([hand(.5, .4, .2, side)], .066) == "place", "pinch triggers without drag or release")
		assert(m.update([hand(.5, .4, .2, side)], .1) == "", "held pinch does not repeat")
	var parked := Motion.new()
	for i in range(10):
		assert(parked.update([hand(.5, .4)], i * .033) == "", "a hand already closed cannot auto-place")
	var gap := Motion.new()
	gap.update([hand(.5, .4, .8)], 0)
	assert(gap.update([hand(.5, .4)], .5) == "", "tracking gap cancels a partial pinch")
	var spoon := Motion.new()
	spoon.action = "spread"
	for i in range(20):
		assert(spoon.update([hand(.5, .4)], i * .033) == "", "holding a spoon still does not add sauce")
	var hits := 0
	for i in range(8):
		if spoon.update([hand(.5, .4 + .04 * i)], .7 + i * .1) == "spread":
			hits += 1
	assert(hits == 1, "a slow straight smear is one sauce event")
	var straight := Motion.new()
	straight.action = "spread"
	var straight_hits := 0
	for i in range(8):
		if straight.update([hand(.3 + .02 * i, .4)], i * .033) == "spread":
			straight_hits += 1
	assert(straight_hits == 1, "a straight slide alone counts as one smear")
	var roll := Motion.new()
	roll.action = "roll"
	roll.update([hand(.3, .4), hand(.7, .4, .2, "Right")], 0)
	assert(roll.update([hand(.35, .4), hand(.65, .4, .2, "Right")], .066) == "roll", "fold triggers without a second downward push")
	var relaxed := Motion.new()
	relaxed.action = "roll"
	for i in range(5):
		assert(relaxed.update([hand(.3, .4, .8), hand(.7, .4, .8, "Right")], i * .033) == "", "two hands appearing or staying still cannot auto-roll")
	assert(relaxed.update([hand(.33, .4, .8, "Right"), hand(.67, .4, .8, "Right")], .20) == "roll", "open hands can gently fold even if handedness labels flicker")
	assert(relaxed.update([hand(.36, .4, .8), hand(.64, .4, .8, "Right")], .40) == "", "holding a completed fold cannot score twice")
	var together := Motion.new()
	together.action = "roll"
	together.update([hand(.3, .4, .8), hand(.7, .4, .8, "Right")], 0)
	assert(together.update([hand(.35, .4, .8), hand(.75, .4, .8, "Right")], .066) == "", "moving both hands sideways is not an inward fold")
	var one := Motion.new()
	one.action = "roll"
	assert(one.update([hand(.3, .4)], 0) == "", "a single fist cannot roll")
	var round := Round.new()
	round.configure([1, 5])
	round.started = true
	round.time = 6
	assert(round.side_number(1) == 2 and round.side_number(2) == 3 and round.side_number(3) == 4)
	assert(not round.strike(round.side_number(1)) and round.mistakes == 1, "unwanted side still penalized")
	round.time = 10.8
	assert(not round.strike(round.motion_number("place")), "duck pinch cannot substitute for sauce")
	assert(round.strike(round.motion_number("spread")), "spoon action catches sauce")
	round.time = 15.6
	assert(not round.strike(round.motion_number("roll")), "incomplete wraps still fail")
	var receiver := Receiver.new()
	root.add_child(receiver)
	receiver.set_process(false)
	receiver.cooking_motion.update([hand(.5, .4, .8)], 0)
	receiver.invalidate()
	assert(receiver.cooking_motion.update([hand(.5, .4)], .066) == "", "popup invalidation cancels partial input")
	receiver.free()
	print("Cooking inputs: fast duck pinch, 1/2/3 sides, straight smear, inward fold, reset and original penalties passed")
	quit()

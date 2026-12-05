extends SceneTree
const Motion = preload("res://scenes/shift/cooking_motion.gd")
const Round = preload("res://scenes/rhythm/rhythm_round.gd")
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")

func hand(x: float, y: float, pinch := 0.2, side := "Left") -> Dictionary:
	return {"side": side, "x": x, "y": y, "size": 0.2, "pinch": pinch, "grip": true}

func _initialize() -> void:
	for side in ["Left", "Right"]:
		var m := Motion.new()
		assert(m.update([hand(.5, .4, .2, side)], 0) == "")
		assert(m.update([hand(.5, .45, .2, side)], .1) == "")
		assert(m.update([hand(.5, .50, .8, side)], .2) == "place")
		assert(m.update([hand(.5, .51, .8, side)], .3) == "", "held release never repeats")
	var early := Motion.new()
	early.update([hand(.5, .4)], 0)
	assert(early.update([hand(.5, .4, .8)], .2) == "", "opening without lowering is not placement")
	var gap := Motion.new()
	gap.update([hand(.5, .4)], 0)
	assert(gap.update([hand(.5, .6, .8)], .5) == "", "tracking gap cancels unfinished placement")
	var spoon := Motion.new()
	spoon.action = "spread"
	spoon.update([hand(.6, .5)], 0)
	var hits := 0
	for i in range(1, 41):
		var angle := TAU * i / 40.0
		if spoon.update([hand(.5 + .1 * cos(angle), .5 + .1 * sin(angle))], i * .025) == "spread":
			hits += 1
	assert(hits == 1, "one spoon circle is one sauce event")
	var roll := Motion.new()
	roll.action = "roll"
	roll.update([hand(.3, .4), hand(.7, .4, .2, "Right")], 0)
	roll.update([hand(.36, .4), hand(.64, .4, .2, "Right")], .1)
	roll.update([hand(.36, .46), hand(.64, .46, .2, "Right")], .2)
	assert(roll.update([hand(.36, .52), hand(.64, .52, .2, "Right")], .3) == "roll")
	var one := Motion.new()
	one.action = "roll"
	assert(one.update([hand(.3, .4)], 0) == "", "one hand cannot roll")
	var round := Round.new()
	round.configure([1, 5])
	round.started = true
	round.time = 6.0
	assert(round.motion_number("place") == 2, "placement selects chart food, never filters by wanted recipe")
	assert(not round.strike(round.motion_number("place")) and round.mistakes == 1, "unwanted food still penalized")
	round.time = 10.8
	assert(not round.strike(round.motion_number("place")), "place cannot substitute for sauce")
	assert(round.strike(round.motion_number("spread")), "spoon circle catches sauce")
	round.time = 14.4
	assert(not round.strike(round.motion_number("roll")), "incomplete wraps still fail")
	var receiver := Receiver.new()
	root.add_child(receiver)
	receiver.set_process(false)
	receiver.cooking_motion.update([hand(.5, .4)], 0)
	receiver.invalidate()
	assert(receiver.cooking_motion.update([hand(.5, .5, .8)], .2) == "", "popup invalidation cancels partial motion")
	receiver.queue_free()
	print("Cooking motions: both hands separately, place/spoon/two-hand roll, resets, chart mapping and original penalties passed")
	quit()

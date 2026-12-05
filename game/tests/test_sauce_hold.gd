extends SceneTree
const Round = preload("res://scenes/rhythm/rhythm_round.gd")
func _initialize() -> void:
	var success := Round.new()
	success.configure([5])
	success.started = true
	success.time = 10.8
	assert(success.strike(5) and not success.sauce_hold.is_empty())
	assert(5 not in success.collected and success.hits == 0, "hold head alone must not add or score sauce")
	for i in range(12):
		success.hold_sauce_input(true)
		success.advance(.05)
	assert(success.sauce_hold.is_empty() and 5 in success.collected and success.hits == 1, "continuous spreading earns sauce only at the tail")
	var points: int = success.points
	success.advance(.1)
	assert(success.points == points and success.hits == 1, "tail must never award twice")
	var broken := Round.new()
	broken.configure([5])
	broken.started = true
	broken.time = 10.8
	assert(broken.strike(5))
	broken.hold_sauce_input(true)
	broken.advance(.2)
	assert(broken.sauce_hold.is_empty() and 5 not in broken.collected and broken.mistakes == 1, "stopping early breaks the hold")
	var late := Round.new()
	late.configure([5])
	late.started = true
	late.time = 11.2
	assert(not late.strike(5) and late.sauce_hold.is_empty(), "hold head keeps the original timing window")
	var excluded := Round.new()
	excluded.configure([1])
	excluded.started = true
	excluded.time = 10.8
	assert(not excluded.strike(5) and excluded.mistakes == 1 and excluded.sauce_hold.is_empty(), "unwanted sauce still penalized")
	print("Sauce HOLD: on-beat head, continuous input, tail-only ingredient/score, early break, no duplicate and exclusions passed")
	quit()

extends SceneTree
const Round = preload("res://scenes/rhythm/rhythm_round.gd")
func _initialize() -> void:
	var success := Round.new()
	success.configure([5])
	success.started = true
	success.time = 11.4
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
	broken.time = 11.4
	assert(broken.strike(5))
	broken.hold_sauce_input(true)
	broken.advance(.2)
	assert(broken.sauce_hold.is_empty() and 5 not in broken.collected and broken.mistakes == 1, "stopping early breaks the hold")
	var late := Round.new()
	late.configure([5])
	late.started = true
	late.time = 12.5
	assert(not late.strike(5) and late.sauce_hold.is_empty(), "hold head keeps the wider motion window")
	var excluded := Round.new()
	excluded.configure([1])
	excluded.started = true
	excluded.time = 11.4
	assert(not excluded.strike(5) and excluded.mistakes == 1 and excluded.sauce_hold.is_empty(), "unwanted sauce still penalized")
	# The full HOLD is required even at either edge of the wide gesture window.
	for offset in [-.8, .8]:
		var delayed := Round.new()
		delayed.configure([5])
		delayed.started = true
		delayed.time = 11.4 + offset
		assert(delayed.strike(5))
		for frame in range(11):
			delayed.hold_sauce_input(true)
			delayed.advance(.05)
		assert(5 not in delayed.collected, "early/late input cannot shorten the 0.6 second HOLD")
		delayed.hold_sauce_input(true)
		delayed.advance(.051)
		assert(5 in delayed.collected, "early/late input completes after a full sustained HOLD")
	var grid := Round.new()
	grid.configure([1, 2, 3, 4, 5])
	for cycle in range(1, 4):
		grid.cycle = cycle
		grid._append_cycle()
	for note in grid.notes:
		assert(absf(note.time / Round.BEAT - roundf(note.time / Round.BEAT)) < .0001, "all chart cycles remain aligned with the music beat")
	print("Sauce HOLD: on-beat head, continuous input, tail-only ingredient/score, early break, no duplicate and exclusions passed")
	quit()

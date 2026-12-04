extends SceneTree
## Two-gesture flow: the third cut queues the plate and the round advances by
## itself, so a "send plate" input is no longer required. Manual strike(2) stays
## valid for keyboard players and the older suites.

const Roast = preload("res://scenes/rhythm/roast_round.gd")
const Visual = preload("res://scenes/rhythm/roast_visual.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_auto_send_needs_no_input()
	_manual_send_still_works()
	_auto_send_can_be_switched_off()
	_slap_turns_the_closest_duck()
	_hint_line_is_stable_and_explicit()
	print("Roast auto-send: third cut queues the plate, the next duck starts on its own, manual send still works, and one slap picks the closest duck")
	quit()


## A slap carries no target: the round has to pick the duck whose aura is closest,
## prefer one already inside the window, and stay deterministic on a tie.
func _slap_turns_the_closest_duck() -> void:
	var round = Roast.new()
	round.started = true
	assert(round.slap_target() == 0, "the earliest aura is the target at the start")
	round.time = 5.9
	assert(round.slap_target() == 1, "duck 2 takes over as its aura closes")
	round.time = 6.0
	assert(round.slap_target() == 1, "a duck inside the window wins outright")
	assert(round.strike(8), "a slap turns that duck")
	assert(round.sides == [0, 1, 0], "only the closest duck was turned")
	round.targets = [6.0, 6.0, 6.0]
	round.time = 6.0
	assert(round.slap_target() == 0, "a tie goes to the leftmost duck")
	# Sending is automatic now, so a slap during slicing is not a plate hand-off.
	round.stage = "slice"
	assert(not round.strike(8), "a slap does nothing on the chopping board")


## One anchor for every stage and every cut count: the instruction line never
## carries the cut counter, so it cannot jump between cuts 1 / 2 / 3.
func _hint_line_is_stable_and_explicit() -> void:
	assert(Visual.HINT_RECT.size.x > 0.0 and Visual.HINT_RECT.size.y > 0.0, "the instruction line has a fixed anchor")
	assert(Visual.HINT_SLICE.contains("Chop"), "the slicing line names the chop")
	assert(Visual.HINT_SLICE.contains("sends itself"), "the slicing line promises the automatic hand-off")
	assert(Visual.HINT_ROAST.contains("Slap right to left"), "the roasting line names the slap direction")
	assert(not Visual.HINT_SLICE.contains("finger") and not Visual.HINT_ROAST.contains("finger"), "no finger counting is advertised")
	assert(Visual.CARD_ACTIONS.size() == 2, "two gesture cards, not three")
	assert(Visual.CARD_ACTIONS == [8, 1], "card one slaps, card two chops")


func _auto_send_needs_no_input() -> void:
	var round = _board_ready()
	# Plate one: cut three times, never press the send key.
	_cut_three_times(round)
	var cut_done_at: float = round.time
	assert(round.cuts == 3, "three cuts fill the plate")
	assert(not round.sending, "the plate waits for a readable beat")
	assert(is_equal_approx(round.send_at, cut_done_at + Roast.AUTO_SEND_DELAY), "send is queued half a beat later")
	assert(round.judgment.begins_with("Plate full"), "the plate reports itself as full")

	_advance_to(round, cut_done_at + 0.2)
	assert(not round.sending, "nothing leaves before the queue elapses")
	assert(round.served == 0, "no plate served yet")

	_advance_to(round, cut_done_at + Roast.AUTO_SEND_DELAY + 0.02)
	assert(round.sending, "the plate leaves without any input")
	assert(round.served == 1, "one plate served")

	_advance_to(round, round.next_duck_at + 0.02)
	assert(not round.sending and round.cuts == 0, "the next duck starts on a fresh plate")
	assert(round.stage == "slice", "the board keeps slicing without a station switch")
	assert(round.next_cut > round.time - 0.02, "the new cut chart is realigned to a strong beat")

	# Plates two and three follow the same rule and end the batch.
	for plate in range(2):
		_advance_to(round, round.next_cut)
		_cut_three_times(round)
		_advance_to(round, round.send_at + 0.02)
		assert(round.sending and round.served == plate + 2, "plate %d sent automatically" % (plate + 2))
		_advance_to(round, round.next_duck_at + 0.02)
	assert(round.completed and round.stage == "ready", "the third plate closes the batch")
	assert(round.score() == 100, "no input was skipped, so timing stays perfect")


func _manual_send_still_works() -> void:
	var round = _board_ready()
	_cut_three_times(round)
	var queued_at: float = round.send_at
	assert(round.strike(2), "keyboard send still leaves the board")
	assert(round.sending and round.served == 1, "manual send serves one plate")
	assert(round.send_at == 0.0, "the queue is cleared so it cannot send twice")
	_advance_to(round, queued_at + Roast.AUTO_SEND_DELAY + 0.2)
	assert(round.served == 1, "the auto queue never duplicates a plate")
	assert(not round.strike(2), "a plate already on its way cannot be sent again")


func _auto_send_can_be_switched_off() -> void:
	var round = _board_ready()
	round.auto_send = false
	_cut_three_times(round)
	_advance_to(round, round.time + 1.5)
	assert(not round.sending and round.served == 0, "manual mode waits for the player")
	assert(round.strike(2) and round.served == 1, "manual mode still sends on demand")


func _board_ready():
	var round = Roast.new()
	round.started = true
	round.auto_send = true
	for turn in range(2):
		for duck in range(3):
			_advance_to(round, round.targets[duck])
			assert(round.strike(duck + 1), "duck %d turn %d" % [duck + 1, turn + 1])
	_advance_to(round, round.ready_at + 0.01)
	assert(round.stage == "slice", "the batch reaches the chopping board")
	return round


func _cut_three_times(round) -> void:
	for cut in range(3):
		_advance_to(round, round.next_cut)
		assert(round.strike(1), "cut %d accepted" % (cut + 1))


func _advance_to(round, target: float) -> void:
	var guard := 0
	while round.time + 0.0001 < target and guard < 4000:
		round.advance(minf(0.01, target - round.time))
		guard += 1

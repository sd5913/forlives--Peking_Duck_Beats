extends SceneTree
## Ghost-hand teaching demos: when they appear, when they stop, and whether the
## hand lands exactly on the beat the player has to copy.
const Game = preload("res://scenes/shift/shift_game.tscn")
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	set_meta("mk_guide_seen_prepare", true)
	set_meta("mk_guide_seen_roast", true)
	game = Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	game.rhythm_clock.playback_enabled = false
	var session = game.session
	if session.guest_intro_stage != "off":
		for delta in [2.0, 1.8, 1.0]: session.advance_intro(delta)
		while session.guest_intro_stage == "speaking": session.advance_guest_line()
		assert(session.confirm_guest_order())
		for delta in [2.0, .8, 1.0]: session.advance_intro(delta)
	else:
		assert(session.accept_current())
	game._navigate("roast")
	game._refresh()
	assert(session.start_roast_rhythm())
	game._refresh()
	var worktop = game._roasting_view.worktop
	var round = session.roast_round()
	# The worktop refreshes itself from its own _process; this suite drives frames
	# by hand, so pull one refresh in before reading its state.
	worktop.update_view()

	# --- the sweep is offered before the first turn --------------------------
	assert(worktop.sweep_demo_visible(), "the first duck teaches the slap")
	assert(not session.slap_demo_seen, "the demo is not marked as learned yet")

	# The ghost is fully transparent at both ends of its own sweep, so it never
	# sits still on screen looking like the player's real hand.
	assert(is_equal_approx(worktop.sweep_alpha(0.0), 0.0), "the ghost fades in")
	assert(is_equal_approx(worktop.sweep_alpha(0.5), 1.0), "the ghost is solid mid-sweep")
	assert(is_equal_approx(worktop.sweep_alpha(1.0), 0.0), "the ghost fades out on arrival")

	# --- its timing is the aura's timing ------------------------------------
	round.time = round.targets[0]
	worktop.update_view()
	assert(is_equal_approx(worktop.sweep_progress(), 1.0), "the palm lands when the aura closes")
	round.time = round.targets[0] - 0.65
	worktop.update_view()
	assert(is_equal_approx(worktop.sweep_progress(), 0.0), "the sweep starts one aura ramp earlier")

	# --- turning the first duck over retires the demo ------------------------
	round.time = round.targets[0]
	assert(session.perform_action(1))
	round.time = round.targets[0]
	assert(session.perform_action(1))
	assert(round.sides[0] == 2, "the first duck is fully turned")
	worktop.update_view()
	assert(not worktop.sweep_demo_visible(), "a fully turned duck stops the sweep demo")
	assert(session.slap_demo_seen, "the session remembers the player learned it")

	# --- the board teaches the chop -----------------------------------------
	for duck in [1, 2]:
		for turn in range(2):
			round.time = round.targets[duck]
			assert(session.perform_action(duck + 1))
	round.advance(0.9)
	assert(round.stage == "slice", "the chopping board is up")
	worktop.update_view()
	assert(worktop.chop_demo_visible(), "the board teaches the knife hand")
	assert(is_equal_approx(worktop.chop_alpha(1.0), 1.0), "the knife hand stays solid through the landing")
	assert(is_equal_approx(worktop.chop_alpha(0.0), 0.0), "the knife hand fades in from nothing")
	round.time = round.next_cut
	worktop.update_view()
	assert(is_equal_approx(worktop.chop_progress(), 1.0), "the blade lands when the rings meet")

	# --- one finished plate retires the chop demo ---------------------------
	for cut in range(3):
		round.time = round.next_cut
		assert(session.perform_action(1))
	round.advance(0.5)
	assert(round.served == 1, "the first plate left on its own")
	worktop.update_view()
	assert(not worktop.chop_demo_visible(), "a served plate stops the chop demo")
	assert(session.chop_demo_seen, "the session remembers the chop was taught")

	# --- restart clears both flags -----------------------------------------
	session.restart()
	assert(not session.slap_demo_seen and not session.chop_demo_seen, "a new shift teaches again")

	game.queue_free()
	await process_frame
	print("Station demos: sweep taught on duck one, chop taught on the first plate, both land on the beat, both retire and reset")
	quit()

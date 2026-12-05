extends SceneTree
## Synthetic fresh camera frames -> actual cooking receiver -> unchanged rhythm
## judge. This is a timing simulation, not a human webcam accuracy claim.
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
const Game = preload("res://scenes/shift/shift_game.tscn")
var game
var receiver
var trial
var fps := 30.0
var events: Array = []
var now := 0.0
var delivery_delay := 0.0

func _initialize() -> void:
	_run.call_deferred()

func raw_hand(x: float, y: float, pinch: float, side := "Left") -> Dictionary:
	var p: Array = []
	for i in range(21):
		p.append([x, y + .1])
	p[0] = [x, y + .2]
	p[5] = [x - .06, y + .02]
	p[9] = [x, y]
	p[13] = [x + .05, y + .02]
	p[17] = [x + .09, y + .05]
	for i in [6, 10, 14, 18]:
		p[i] = [x, y + .08]
	for i in [8, 12, 16, 20]:
		p[i] = [x, y + .15]
	p[4] = [x + pinch * .2, y + .15]
	return {"side": side, "points": p}

func sample(time: float, hands: Array, number := -1) -> void:
	game.rhythm_clock.tick(maxf(0, time + delivery_delay - trial.time))
	receiver.cooking_kind = trial.expected_motion()
	now = time
	receiver._feed_cooking({"hands": hands, "timestamp": time, "aspect": 1.0, "number": number})

func idle(until: float) -> void:
	while now + 1.0 / fps < until:
		sample(now + 1.0 / fps, [raw_hand(.45, .4, .8)])

func place(target: float) -> void:
	idle(target)
	for i in range(3):
		sample(target + float(i) / fps, [raw_hand(.45, .4, .2)])

func side(target: float, fingers: int) -> void:
	idle(target)
	var h := raw_hand(.45, .4, .8)
	for i in range(fingers):
		h.points[[8, 12, 16][i]][1] = .25
	for i in range(5):
		sample(target + float(i) / fps, [h], fingers)

func circle(target: float) -> void:
	idle(target)
	var count := maxi(3, ceili(.75 * fps))
	for i in range(count + 1):
		var f := float(i) / count
		var angle := TAU * f
		sample(target + f * .75, [raw_hand(.45 + .10 * cos(angle), .4 + .10 * sin(angle), .2)])

func roll(target: float) -> void:
	idle(target - .2)
	sample(target - .2, [raw_hand(.28, .4, .2), raw_hand(.70, .4, .2, "Right")])
	sample(target - .1, [raw_hand(.28, .4, .2), raw_hand(.70, .4, .2, "Right")])
	var count := maxi(2, ceili(.1 * fps))
	for i in range(count + 1):
		var inward := .06 * float(i) / count
		sample(target + float(i) / count * .1, [raw_hand(.28 + inward, .4, .2), raw_hand(.70 - inward, .4, .2, "Right")])

func _run() -> void:
	for settings in [[15.0, 0.0], [30.0, 0.0], [60.0, 0.0], [15.0, .15], [30.0, .15]]:
		var rate: float = settings[0]
		fps = rate
		delivery_delay = settings[1]
		game = Game.instantiate()
		game.roast_rhythm_enabled = false
		root.add_child(game)
		game.set_process(false)
		receiver = game.receiver
		receiver.set_process(false)
		game.rhythm_clock.playback_enabled = false
		if root.focus_exited.is_connected(game._on_focus_lost):
			root.focus_exited.disconnect(game._on_focus_lost)
		var session = game.session
		if session.guest_intro_stage != "off":
			for delta in [2.0, 1.8, 1.0]:
				session.advance_intro(delta)
			while session.guest_intro_stage == "speaking":
				session.advance_guest_line()
			assert(session.confirm_guest_order())
			for delta in [2.0, .8, 1.0]:
				session.advance_intro(delta)
		else:
			assert(session.accept_current())
		assert(session.navigate("roast"))
		assert(session.perform_action(1))
		session.advance_time(12)
		assert(session.perform_action(2) and session.perform_action(3))
		session.advance_time(1)
		assert(session.navigate("prepare"))
		game._refresh()
		assert(session.start_rhythm())
		receiver.cooking_enabled = true
		receiver.enabled = true
		trial = session.rhythm_round()

		now = 0
		events.clear()
		receiver.cooking_triggered.connect(func(kind):
			events.append({"kind": kind, "time": trial.time, "judgment": trial.judgment})
		)
		receiver.gesture_triggered.connect(func(fingers):
			events.append({"kind": "side_%d" % fingers, "time": trial.time, "judgment": trial.judgment})
		)

		place(4.8)
		side(6.0, 1)
		side(7.2, 3)
		side(8.4, 2)
		circle(10.8)
		roll(14.4)
		print("CAMERA TIMING ", rate, " FPS + ", delivery_delay, "s delivery: ", JSON.stringify(events))
		assert(trial.completed and trial.mistakes == 0 and (trial.score() == 100 if delivery_delay == 0 else trial.score() >= 75), "fast on-beat motions must play the original chart without changing its timing or penalties")
		assert(events.size() == 6, "one duck pinch, three mapped side poses, one sauce arc and one fold")
		session.advance_time(1)
		assert(session.current_food().stage == "ready", "actual game food must finish, not just the isolated rhythm model")
		assert(session.serve_current(), "actual order must be servable after camera inputs")
		game.free()
	print("Camera-to-chart simulation passed at 15/30/60 FPS; pinch, short arc and inward fold all trigger within the original beat window")
	quit()

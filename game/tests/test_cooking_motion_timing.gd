extends SceneTree
## Synthetic fresh camera frames -> actual cooking receiver -> unchanged rhythm
## judge. This is a timing simulation, not a human webcam accuracy claim.
const OPEN_HAND = preload("res://tests/test_two_hand_preview.gd").POSE
const Receiver = preload("res://scenes/shift/gesture_receiver.gd")
const Game = preload("res://scenes/shift/shift_game.tscn")
var game
var receiver
var trial
var fps := 30.0
var events: Array = []
var now := 0.0
var delivery_delay := 0.0
var mirrored_input := false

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
	if mirrored_input:
		hands = hands.duplicate(true)
		for h in hands:
			for point in h.points:
				point[0] = 1.0 - float(point[0])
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

func roll_hand(x: float, bent: bool, side_name := "Left") -> Dictionary:
	var p: Array = []
	for point in OPEN_HAND:
		var direction := -1.0 if side_name == "Left" else 1.0
		p.append([x + (point.x - .5) * .24 * direction, .4 + (point.y - .5) * .24])
	if bent:
		for tip in [8, 12, 16, 20]:
			var knuckle: Array = p[tip - 3]
			p[tip] = [knuckle[0], knuckle[1] + .024]
			p[tip - 1] = [(p[tip - 2][0] + p[tip][0]) * .5, (p[tip - 2][1] + p[tip][1]) * .5]
	return {"side": side_name, "points": p}

func roll(target: float) -> void:
	idle(target - .2)
	for i in range(3):
		sample(target - .2 + i / fps, [roll_hand(.28, false), roll_hand(.70, false, "Right")])
	var left_points: Array = roll_hand(.28, false).points
	var right_points: Array = roll_hand(.70, false, "Right").points
	assert(left_points[4][0] > left_points[0][0] and right_points[4][0] < right_points[0][0], "simulate a mirrored left/right pair with both palms toward the camera")
	assert(not trial.completed, "two open stationary hands cannot finish the wrap")
	for i in range(4):
		sample(target + i / fps, [roll_hand(.28, true), roll_hand(.70, true, "Right")])

func _run() -> void:
	for settings in [[15.0, 0.0, false], [30.0, 0.0, false], [60.0, 0.0, false], [15.0, .15, false], [30.0, .15, false], [30.0, 0.0, true]]:
		var rate: float = settings[0]
		fps = rate
		delivery_delay = settings[1]
		mirrored_input = settings[2]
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
		circle(11.2)
		roll(15.6)
		print("MIRRORED=", mirrored_input, " CAMERA TIMING ", rate, " FPS + ", delivery_delay, "s delivery: ", JSON.stringify(events))
		assert(trial.completed and trial.mistakes == 0 and (trial.score() == 100 if delivery_delay == 0 else trial.score() >= 75), "fast on-beat motions must play the original chart without changing its timing or penalties")
		assert(events.size() == 6, "one duck pinch, three mapped side poses, one sauce smear and one finger curl")
		session.advance_time(1)
		assert(session.current_food().stage == "ready", "actual game food must finish, not just the isolated rhythm model")
		assert(session.serve_current(), "actual order must be servable after camera inputs")
		game.free()
	print("Camera-to-chart simulation passed at 15/30/60 FPS; pinch, sauce smear and stationary-palm finger curl all trigger within the original beat window")
	quit()

extends SceneTree
## Score balance profiles: "relaxed" ships by default, "classic" keeps the
## original strict formula as a harder scoring mode. Both run the same guests,
## recipes and rhythm charts, so every assertion replays identical play.

const Session = preload("res://scenes/shift/shift_session.gd")
var checks := 0
var failures := 0
var session


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)


## One full order from acceptance to serve. quality_seconds decides the duck's
## heat, rhythm_score >= 0 injects a preparation timing result (the rhythm round
## itself is covered by its own test).
func play(quality_seconds: float, rhythm_score: int) -> Dictionary:
	session.rhythm_enabled = false
	session.roast_rhythm_enabled = false
	session.restart()
	var id: String = session.manager.selected_order_id
	session.accept_current()
	session.navigate("roast")
	session.perform_action(1)
	session.advance_time(quality_seconds)
	session.perform_action(2)
	session.perform_action(3)
	session.advance_time(1.0)
	session.navigate("prepare")
	for number in [1, 2, 3, 4, 5]:
		session.perform_action(number)
	session.perform_action(0)
	session.advance_time(1.0)
	if rhythm_score >= 0:
		session.rhythm_enabled = true
		session.food[id]["rhythm_score"] = rhythm_score
	var served: bool = session.serve_current()
	session.rhythm_enabled = false
	if not served:
		return {}
	return session.rating.duplicate(true)


func _run() -> void:
	session = Session.new()
	root.add_child(session)
	check(session.scoring_mode == "relaxed", "relaxed balance ships as the default")
	check("relaxed" in session.scoring_modes() and "classic" in session.scoring_modes(), "both profiles load from the rules file")
	check(session.next_scoring_mode() == "classic", "the switch rotates to the classic profile")
	check(session.scoring_mode_label() == "Relaxed" and session.scoring_mode_hint() != "", "profile label and hint are data driven")
	check(not session.set_scoring_mode("hardcore"), "unknown profile names are rejected")
	check(session.scoring_mode == "relaxed", "a rejected profile leaves the balance untouched")

	var patience: float = float(session.rules.patience_seconds)

	# Identical play, weak rhythm round (40/100). This is the case that used to
	# collapse to 26 points: every ingredient was right but the timing capped it.
	var relaxed_weak: Dictionary = play(12.0, 40)
	check(not relaxed_weak.is_empty(), "relaxed run serves the order")
	if relaxed_weak.is_empty():
		session.queue_free()
		await process_frame
		print("Scoring modes: %d checks, %d failures" % [checks, failures])
		quit()
		return
	check(int(relaxed_weak.prep_score) == roundi(100 * 0.7 + 40 * 0.3), "relaxed blends a weak rhythm instead of capping the recipe")
	check(int(relaxed_weak.roast_score) == 100, "cooked duck keeps full roast points")
	check(relaxed_weak.scoring_mode == "relaxed", "the result records the profile that scored it")

	# The clock: relaxed is full inside the grace window, classic folds all of it.
	var relaxed_remaining: float = float(relaxed_weak.order.remaining_seconds)
	check(is_equal_approx(relaxed_weak.wait_score, clampf(relaxed_remaining / (patience * 0.5) * 100.0, 0.0, 100.0)), "relaxed clock uses the grace window")
	check(is_equal_approx(relaxed_weak.wait_score, 100.0), "a normal-paced cook keeps full clock points in relaxed")

	session.set_scoring_mode("classic")
	check(session.scoring_mode == "classic", "classic profile is selectable")
	var classic_weak: Dictionary = play(12.0, 40)
	check(int(classic_weak.prep_score) == 40, "classic still caps prep at the rhythm score")
	check(is_equal_approx(classic_weak.wait_score, clampf(float(classic_weak.order.remaining_seconds) / patience * 100.0, 0.0, 100.0)), "classic folds the whole clock")
	check(classic_weak.scoring_mode == "classic", "classic results are labelled as such")
	check(int(classic_weak.total) < int(relaxed_weak.total), "relaxed scores higher for identical play")

	# Flawless play: relaxed must be able to reach the Happy band.
	session.set_scoring_mode("relaxed")
	var perfect: Dictionary = play(12.0, 100)
	check(int(perfect.prep_score) == 100 and int(perfect.roast_score) == 100, "flawless play keeps every station at 100")
	check(int(perfect.total) == 100 and perfect.reaction == "Happy", "flawless relaxed play reaches Happy")

	# A burnt duck: relaxed keeps a real penalty without wiping the station.
	var burnt_relaxed: Dictionary = play(19.0, 100)
	check(int(burnt_relaxed.roast_score) == 55, "relaxed keeps 55 points for a burnt duck")
	check(int(burnt_relaxed.total) >= 80, "a burnt duck can still land in the Satisfied band")

	session.set_scoring_mode("classic")
	var burnt_classic: Dictionary = play(19.0, 100)
	check(int(burnt_classic.roast_score) == 0, "classic still zeroes a burnt duck")
	check(int(burnt_classic.total) < int(burnt_relaxed.total), "classic punishes a burn harder than relaxed")

	# Raw duck sits between the two extremes.
	session.set_scoring_mode("relaxed")
	var raw_relaxed: Dictionary = play(5.0, 100)
	check(int(raw_relaxed.roast_score) == 70, "relaxed keeps 70 points for a raw duck")
	session.set_scoring_mode("classic")
	var raw_classic: Dictionary = play(5.0, 100)
	check(int(raw_classic.roast_score) == 40, "classic keeps the original 40 for a raw duck")

	session.set_scoring_mode("relaxed")
	session.queue_free()
	await process_frame
	print("Scoring modes: %d checks, %d failures" % [checks, failures])
	quit()

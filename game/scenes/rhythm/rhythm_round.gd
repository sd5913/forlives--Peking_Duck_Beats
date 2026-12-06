extends RefCounted
## Enmin Wu's 100 BPM catch/skip/roll rules, adapted to one real shift ticket.
const BEAT := 0.6
const WINDOW := 0.32
## Dynamic gestures (spread / roll) fire gradually, so they get a wider beat
## window than the instant pinch / finger-count poses.
const MOTION_WINDOW := 1.0
const PERFECT := 0.14
const PATTERN := [1, 2, 4, 3, 2, 5, 4, 3]
## One chart loop: the roll note plus its window, so the next cycle starts only
## after the fold has had its full second to land.
const CYCLE_SECONDS := BEAT * 30.0
var required: Array[int] = []
var collected: Array[int] = []
var notes: Array[Dictionary] = []
var time := 0.0
var started := false
var completed := false
var cycle := 0
var points := 0
var possible := 0
var combo := 0
var best := 0
var mistakes := 0
var hits := 0
var skips := 0
var judgment := "Read the ticket, then start the rhythm."
var revision := 0
const SAUCE_DURATION := BEAT
const HOLD_GRACE := .12
var sauce_hold: Dictionary = {}
var hold_last_seen := -100.0
var hold_head_distance := 0.0


func configure(numbers: Array[int]) -> void:
	required.assign(numbers)
	_append_cycle()


func _append_cycle() -> void:
	var base := cycle * CYCLE_SECONDS
	# Keep every cue and every repeated cycle on the music's 100 BPM grid.
	# Preserve the extra room around the team's two dynamic gestures.
	var beat := 8
	for ingredient in PATTERN:
		if ingredient == 5:
			beat += 1
		notes.append({"time": base + beat * BEAT, "ingredient": ingredient, "done": false, "duration": SAUCE_DURATION if ingredient == 5 else 0.0})
		beat += 3 if ingredient == 5 else 2
	notes.append({"time": base + (beat + 1) * BEAT, "ingredient": 0, "done": false})



func wanted(note: Dictionary) -> bool:
	return note.ingredient == 0 or (note.ingredient in required and note.ingredient not in collected)


func reward(value: int) -> void:
	points += value
	possible += value
	combo += 1
	best = maxi(best, combo)


func fail(text: String) -> void:
	possible += 100
	mistakes += 1
	combo = 0
	judgment = text
	revision += 1


func advance(delta: float) -> void:
	if not started or completed or delta <= 0:
		return
	time += delta
	_advance_sauce_hold()
	for note in notes:
		if not note.done and note != sauce_hold and time > float(note.time) + _note_window(note):
			note.done = true
			if wanted(note):
				fail("Missed roll — catch missing items next cycle" if note.ingredient == 0 else "Miss")
			else:
				skips += 1
				reward(40)
				judgment = "Good skip"
				revision += 1
	if time > (cycle + 1) * CYCLE_SECONDS:
		cycle += 1
		_append_cycle()


func strike(number: int) -> bool:
	if not started or completed:
		return false
	var candidate: Dictionary = {}
	var distance := 1e9
	for note in notes:
		var gap := absf(time - float(note.time))
		if not note.done and gap <= _note_window(note) and gap < distance:
			candidate = note
			distance = gap
	if candidate.is_empty():
		fail("Off beat")
		return false
	if candidate.ingredient != number:
		fail("Wrong gesture")
		return false
	if candidate == sauce_hold:
		return false
	candidate.done = true
	if not wanted(candidate):
		fail("Not needed — let it pass")
		return false
	if number == 5:
		candidate.done = false
		candidate.hold_started = time
		sauce_hold = candidate
		hold_last_seen = time
		hold_head_distance = distance
		judgment = "Spreading — keep moving until the tail ends"
		revision += 1
		return true
	if number == 0:
		if collected.size() != required.size():
			fail("Wrap incomplete — catch missing items next cycle")
			return false
		completed = true
		reward(200)
		judgment = "Wrap complete!"
	else:
		collected.append(number)
		hits += 1
		reward(100)
		if distance > PERFECT:
			points -= 30
		judgment = "Perfect!" if distance <= PERFECT else "Good!"
	revision += 1
	return true


func score() -> int:
	return clampi(roundi(100.0 * points / maxi(1, possible)), 0, 100)


## Spread (5) and roll (0) are motion gestures and get the wider window; the
## instant poses keep the tight one.
func _note_window(note: Dictionary) -> float:
	return MOTION_WINDOW if note.ingredient == 0 or note.ingredient == 5 else WINDOW


## Camera events map to ingredient IDs, never to a missing recipe item.
func motion_number(kind: String) -> int:
	return {"place": 1, "spread": 5, "roll": 0}.get(kind, -1)

func side_number(fingers: int) -> int:
	return fingers + 1 if fingers in [1, 2, 3] else -1


func expected_motion() -> String:
	if not sauce_hold.is_empty():
		return "spread"
	for note in notes:
		if not note.done and float(note.time) >= time - _note_window(note):
			return "roll" if note.ingredient == 0 else ("spread" if note.ingredient == 5 else ("place" if note.ingredient == 1 else "sides"))
	return "place"


func hold_sauce_input(active: bool) -> void:
	if active and not sauce_hold.is_empty():
		hold_last_seen = time

func _advance_sauce_hold() -> void:
	if sauce_hold.is_empty():
		return
	var tail := float(sauce_hold.hold_started) + float(sauce_hold.duration)
	if minf(time, tail) - hold_last_seen > HOLD_GRACE:
		sauce_hold.done = true
		sauce_hold = {}
		fail("Sauce interrupted — keep spreading to the tail")
	elif time >= tail:
		sauce_hold.done = true
		sauce_hold = {}
		collected.append(5)
		hits += 1
		reward(100)
		if hold_head_distance > PERFECT:
			points -= 30
		judgment = "Perfect!" if hold_head_distance <= PERFECT else "Good!"
		revision += 1

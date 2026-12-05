extends RefCounted
## Enmin Wu's 100 BPM catch/skip/roll rules, adapted to one real shift ticket.
const BEAT := 0.6
const WINDOW := 0.32
const PERFECT := 0.14
const PATTERN := [1, 2, 4, 3, 2, 5, 4, 3]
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


func configure(numbers: Array[int]) -> void:
	required.assign(numbers)
	_append_cycle()


func _append_cycle() -> void:
	var base := cycle * 12.0
	for i in PATTERN.size():
		notes.append({"time": base + 4.8 + i * 1.2, "ingredient": PATTERN[i], "done": false})
	notes.append({"time": base + 14.4, "ingredient": 0, "done": false})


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
	for note in notes:
		if not note.done and time > float(note.time) + WINDOW:
			note.done = true
			if wanted(note):
				fail("Missed roll — catch missing items next cycle" if note.ingredient == 0 else "Miss")
			else:
				skips += 1
				reward(40)
				judgment = "Good skip"
				revision += 1
	if time > cycle * 12.0 + 14.4 + WINDOW:
		cycle += 1
		_append_cycle()


func strike(number: int) -> bool:
	if not started or completed:
		return false
	var candidate: Dictionary = {}
	var distance := WINDOW + 1.0
	for note in notes:
		var gap := absf(time - float(note.time))
		if not note.done and gap < distance:
			candidate = note
			distance = gap
	if candidate.is_empty() or distance > WINDOW:
		fail("Off beat")
		return false
	if candidate.ingredient != number:
		fail("Wrong gesture")
		return false
	candidate.done = true
	if not wanted(candidate):
		fail("Not needed — let it pass")
		return false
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


## Solid-food placement selects the oncoming chart item, including unwanted
## items. The unchanged strike() owns timing, duplicates, exclusions and score.
func motion_number(kind: String) -> int:
	if kind == "spread":
		return 5
	if kind == "roll":
		return 0
	var candidate: Dictionary = {}
	var distance := INF
	for note in notes:
		var gap := absf(time - float(note.time))
		if not note.done and gap < distance:
			distance = gap
			candidate = note
	if not candidate.is_empty() and candidate.ingredient in [1, 2, 3, 4]:
		return candidate.ingredient
	return 1

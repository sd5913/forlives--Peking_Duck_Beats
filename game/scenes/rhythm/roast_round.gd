extends RefCounted
## Enmin's turn/remove and three-cut rhythm, scoped to one actual guest ticket.
const BEAT := 0.6
const PERFECT := 0.09
const GOOD := 0.18
const WINDOW := 0.28
var started := false
var completed := false
var time := 0.0
var stage := "roast"
var side := 0
var target := 4.8
var started_side := 0.0
var original_due := 4.8
var scorch := 0.0
var burnt := false
var cuts := 0
var next_cut := 0.0
var points := 0
var possible := 0
var combo := 0
var mistakes := 0
var revision := 0
var judgment := "Start roasting this ticket's duck."
var last_cut := -10.0


func advance(delta: float) -> void:
	if not started or completed or delta <= 0:
		return
	time += delta
	if stage == "roast":
		# A retried cue never resets the original burning deadline.
		scorch = maxf(scorch, clampf((time - original_due - WINDOW) / (6 * BEAT), 0, 1))
		if scorch >= 1 and not burnt:
			burnt = true
			fail("Burnt — finish the duck to continue", 100)
		while time > target + WINDOW:
			fail("Late — watch the glow")
			target += 4 * BEAT
	elif stage == "slice" and cuts < 3:
		while time > next_cut + WINDOW:
			fail("Miss — wait for the next ring")
			next_cut += 2 * BEAT


func fail(text: String, penalty: int = 20) -> void:
	possible += penalty
	combo = 0
	mistakes += 1
	judgment = text
	revision += 1


func grade(offset: float) -> void:
	possible += 100
	var gap := absf(offset)
	points += 100 if gap <= PERFECT else (70 if gap <= GOOD else 40)
	combo = combo + 1 if gap <= GOOD else 0
	judgment = "Perfect!" if gap <= PERFECT else (("Good — early" if offset < 0 else "Good — late") if gap <= GOOD else ("Early" if offset < 0 else "Late"))
	revision += 1


func strike(number: int) -> bool:
	if not started or completed:
		return false
	if stage == "roast":
		if number != 1:
			fail("Use 1 for this ticket's duck")
			return false
		if absf(time - target) > WINDOW:
			fail("Wait for the aura")
			return false
		grade(time - target)
		side += 1
		if side == 1:
			started_side = time
			target = (floorf(time / BEAT) + 8) * BEAT
			original_due = target
		else:
			stage = "slice"
			next_cut = (floorf((time + 1.2) / (2 * BEAT)) + 1) * (2 * BEAT)
		return true
	if stage == "slice":
		if number == 2:
			if cuts != 3:
				fail("Three cuts fill one plate")
				return false
			completed = true
			stage = "ready"
			judgment = "Plate ready — go to Cooking Station"
			revision += 1
			return true
		if number != 1 or cuts >= 3:
			return false
		if absf(time - next_cut) > WINDOW:
			fail("Wait until the rings meet")
			return false
		grade(time - next_cut)
		cuts += 1
		last_cut = time
		next_cut += 2 * BEAT
		return true
	return false


func score() -> int:
	return 0 if burnt else clampi(roundi(100.0 * points / maxi(1, possible)), 0, 100)

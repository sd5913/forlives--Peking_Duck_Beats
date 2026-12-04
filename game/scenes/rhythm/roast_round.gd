extends RefCounted
## Three ducks, three cuts per duck and three plates, following Enmin's playtest.
const BEAT := 0.6
const PERFECT := 0.09
const GOOD := 0.18
const WINDOW := 0.28
## Pause between the third cut and the plate flying out, so the full plate is
## readable before the board resets. Half a beat at BEAT = 0.6.
const AUTO_SEND_DELAY := 0.35
var started := false
var completed := false
var from_stock := false
## With two gestures there is no "send plate" input: the third cut queues the
## plate and the round advances on its own. Manual strike(2) stays valid so
## keyboard players and the legacy suites keep the same behaviour.
var auto_send := true
var send_at := 0.0
var time := 0.0
var stage := "roast"
var sides := [0, 0, 0]
var targets := [4.8, 6.0, 7.2]
var starts := [0.0, 0.0, 0.0]
var original_due := [4.8, 6.0, 7.2]
var scorch := [0.0, 0.0, 0.0]
var charred := [false, false, false]
var duck_points := [0, 0, 0]
var cuts := 0
var served := 0
var next_cut := 0.0
var points := 0
var combo := 0
var mistakes := 0
var revision := 0
var judgment := "Start the three-duck batch."
var last_cut := -10.0
var ready_at := 0.0
var next_duck_at := 0.0
var sending := false
var burnt: bool:
	get: return charred.has(true)

func advance(delta: float) -> void:
	if not started or completed or delta <= 0:
		return
	time += delta
	if stage == "roast":
		for i in range(3):
			if sides[i] >= 2:
				continue
			scorch[i] = maxf(scorch[i], clampf((time - original_due[i] - WINDOW) / (6 * BEAT), 0, 1))
			if scorch[i] >= 1 and not charred[i]:
				charred[i] = true
				fail("Duck %d burnt — finish the batch" % (i + 1), i, 100)
			while time > targets[i] + WINDOW:
				fail("Late — watch the glow", i)
				targets[i] += 4 * BEAT
	elif stage == "transition" and time >= ready_at:
		stage = "slice"
		next_cut = strong_beat(time)
	elif stage == "slice":
		if sending:
			if time >= next_duck_at:
				sending = false
				if served == 3:
					completed = true
					stage = "ready"
					judgment = "Plate ready — three plates for Cooking Station"
				else:
					cuts = 0
					next_cut = strong_beat(time)
					judgment = "Next duck — fresh plate"
				revision += 1
		elif cuts >= 3 and auto_send and send_at > 0.0 and time >= send_at:
			_begin_send()
		elif cuts < 3:
			while time > next_cut + WINDOW:
				fail("Miss — wait for the next ring", served)
				next_cut += 2 * BEAT

func strong_beat(after: float) -> float:
	return (floorf((after + 1.2) / (2 * BEAT)) + 1) * (2 * BEAT)

func fail(text: String, duck: int, penalty: int = 20) -> void:
	points = maxi(0, points - penalty)
	duck_points[duck] = maxi(0, duck_points[duck] - penalty)
	combo = 0
	mistakes += 1
	judgment = text
	revision += 1

func grade(offset: float, duck: int) -> void:
	var gap := absf(offset)
	var earned := 100 if gap <= PERFECT else (70 if gap <= GOOD else 40)
	points += earned
	duck_points[duck] += earned
	combo = combo + 1 if gap <= GOOD else 0
	judgment = "Perfect!" if gap <= PERFECT else (("Good — early" if offset < 0 else "Good — late") if gap <= GOOD else ("Early" if offset < 0 else "Late"))
	revision += 1

func strike(number: int) -> bool:
	if not started or completed or sending:
		return false
	if number == 8:
		# A slap carries no target of its own, so the round picks the duck whose
		# aura is closest to closing and runs the normal turn judgement on it.
		if stage not in ["roast", "transition"]:
			return false
		var target := slap_target()
		return false if target < 0 else strike(target + 1)
	if stage == "roast":
		var i := number - 1
		if i < 0 or i > 2 or sides[i] >= 2:
			return false
		if absf(time - targets[i]) > WINDOW:
			fail("Wait for the aura", i)
			return false
		grade(time - targets[i], i)
		sides[i] += 1
		if sides[i] == 1:
			starts[i] = time
			targets[i] = (floorf(time / BEAT) + 8) * BEAT
			original_due[i] = targets[i]
		elif sides == [2, 2, 2]:
			stage = "transition"
			ready_at = time + 0.7
			judgment = "All three ready — to the chopping board"
		return true
	if stage == "slice":
		if number == 2:
			if cuts != 3:
				judgment = "Three cuts fill one plate"
				return false
			return _begin_send()
		if number != 1 or cuts >= 3:
			return false
		if absf(time - next_cut) > WINDOW:
			fail("Wait until the rings meet", served)
			return false
		grade(time - next_cut, served)
		cuts += 1
		last_cut = time
		next_cut += 2 * BEAT
		if cuts == 3 and auto_send:
			# Queue the plate: the round moves on without a second gesture.
			send_at = time + AUTO_SEND_DELAY
			judgment = "Plate full — sending"
		return true
	return false


## The one path that leaves the board, shared by the auto queue and by the
## manual send used on keyboard and in the legacy suites.
func _begin_send() -> bool:
	if cuts != 3 or sending:
		return false
	send_at = 0.0
	served += 1
	sending = true
	next_duck_at = time + (1.1 if served == 3 else 0.35)
	revision += 1
	return true

## Which duck a slap should turn: the one whose aura is closest to closing. A duck
## already inside WINDOW wins outright; otherwise the nearest one takes the hit and
## the usual Early/Late judgement still teaches the timing. Ties go leftmost so the
## choice is reproducible.
func slap_target() -> int:
	var best := -1
	var best_gap := INF
	for i in range(3):
		if sides[i] >= 2:
			continue
		var gap: float = absf(time - targets[i])
		if gap <= WINDOW:
			return i
		if gap < best_gap:
			best_gap = gap
			best = i
	return best


func plate_score(index: int) -> int:
	return 0 if charred[index] else clampi(roundi(duck_points[index] / 5.0), 0, 100)

func score() -> int:
	return clampi(roundi(points / 15.0), 0, 100)

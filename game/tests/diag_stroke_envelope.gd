extends SceneTree
## Diagnostic: the stroke recogniser's acceptance envelope.
##
## Not part of the regression suite. Feeds synthetic straight-line palm paths at
## every combination of travel, angle and duration and prints what the recogniser
## makes of them, so "how lenient is it really" is a table instead of a guess.
## Re-run after touching any constant in hand_stroke.gd.
##
##   Godot --headless --path game --script res://tests/diag_stroke_envelope.gd

const Stroke = preload("res://scenes/shift/hand_stroke.gd")

const SPANS := [0.10, 0.14, 0.18, 0.20, 0.22, 0.26, 0.30, 0.36, 0.44]
const ANGLES := [0.0, 10.0, 20.0, 30.0, 35.0, 40.0, 45.0, 60.0]
const DURATIONS := [0.12, 0.20, 0.30, 0.40, 0.60, 0.90, 1.20]
const PROBE_SPAN := 0.30


func _initialize() -> void:
	_run()


func _run() -> void:
	print("Stroke envelope — WINDOW %0.2fs, SLAP %0.2f, CHOP %0.2f, AXIS %0.2f, COOLDOWN %0.2fs" % [
		Stroke.WINDOW, Stroke.SLAP_SPAN, Stroke.CHOP_SPAN, Stroke.AXIS_RATIO, Stroke.COOLDOWN])
	print("")
	print("SLAP: right to left, rows = travel (frame heights), cols = drift below horizontal")
	print_row_header(ANGLES)
	for span in SPANS:
		var row := "  %0.2f  " % span
		for angle in ANGLES:
			var radians := deg_to_rad(angle)
			var travel := Vector2(-span * cos(radians), span * sin(radians))
			row += pad(classify(Vector2(0.90, 0.45), Vector2(0.90, 0.45) + travel, 0.30)) + " "
		print(row)
	print("")
	print("CHOP: downward, rows = travel, cols = drift away from vertical")
	print_row_header(ANGLES)
	for span in SPANS:
		var row := "  %0.2f  " % span
		for angle in ANGLES:
			var radians := deg_to_rad(angle)
			var travel := Vector2(span * sin(radians), span * cos(radians))
			row += pad(classify(Vector2(0.50, 0.18), Vector2(0.50, 0.18) + travel, 0.30)) + " "
		print(row)
	print("")
	print("SPEED: travel held at %0.2f, rows = direction, cols = duration in seconds" % PROBE_SPAN)
	var header := "          "
	for duration in DURATIONS:
		header += pad("%0.2fs" % duration) + " "
	print(header)
	for angle in [0.0, 30.0, 45.0]:
		var radians := deg_to_rad(angle)
		var row := "  %2d deg  " % int(angle)
		for duration in DURATIONS:
			var travel := Vector2(-PROBE_SPAN * cos(radians), PROBE_SPAN * sin(radians))
			row += pad(classify(Vector2(0.90, 0.45), Vector2(0.90, 0.45) + travel, duration)) + " "
		print(row)
	print("")
	print("Legend: slap / chop = accepted as that stroke, -- = rejected")
	quit(0)


func print_row_header(angles: Array) -> void:
	var header := "          "
	for angle in angles:
		header += pad("%d deg" % int(angle)) + " "
	print(header)


## Walks the path in 12 steps and reports the first stroke it recognises.
func classify(from: Vector2, to: Vector2, duration: float) -> String:
	var stroke = Stroke.new()
	var steps := 12
	var dt := duration / float(steps)
	var result := "--"
	for i in range(steps + 1):
		var weight := float(i) / float(steps)
		var kind: String = stroke.feed(from.lerp(to, weight), dt * float(i), dt)
		if not kind.is_empty():
			result = kind
			break
	return result


func pad(text: String) -> String:
	return text.rpad(6)

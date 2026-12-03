extends Control
## Animated dashed frame drawn over the workbench tab the player should open
## next. Procedural so it needs no artwork and keeps the tab's own filled style
## readable underneath. Mouse-transparent: clicks fall through to the button.

## Warm gold that reads on both the paper tab and the dark header band.
var accent := Color("ffd06f")

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pad := 10.0
	var base := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
	if base.size.x <= 1.0 or base.size.y <= 1.0:
		return
	# Size breathing carries the "come here" cue: the frame itself grows and
	# shrinks by a few pixels. The alpha and the running dash phase ride the same
	# wave, so the whole frame moves as one instead of flickering against itself.
	# The frame never sits on the tab's own border, otherwise the smallest phase
	# reads as "fading out" instead of "pulling in".
	var breathe := 0.5 + 0.5 * sin(_time * 3.0 - PI * 0.5)
	var frame := base.grow(2.0 + 3.0 * breathe)
	var pulse := 0.6 + 0.4 * breathe
	var dash := 11.0
	var gap := 7.0
	var phase := fmod(_time * 34.0, dash + gap)
	# Dark under-stroke first: the same dashes must read on the light paper tab
	# and on the dark wood band, so the gold gets its own contrast edge.
	_dash_rect(frame.grow(2.5), phase, dash, gap, Color(accent.r, accent.g, accent.b, pulse * 0.20), 6.0)
	_dash_rect(frame, phase, dash, gap, Color(0.16, 0.06, 0.02, pulse * 0.62), 5.0)
	_dash_rect(frame, phase, dash, gap, Color(accent.r, accent.g, accent.b, pulse), 3.0)


func _dash_rect(rect: Rect2, phase: float, dash: float, gap: float, color: Color, width: float) -> void:
	var corners := [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]
	for i in corners.size():
		_dash_line(corners[i], corners[(i + 1) % corners.size()], phase, dash, gap, color, width)


func _dash_line(from: Vector2, to: Vector2, phase: float, dash: float, gap: float, color: Color, width: float) -> void:
	var length := from.distance_to(to)
	if length <= 0.001:
		return
	var direction := (to - from) / length
	var step := dash + gap
	var cursor := phase - step
	while cursor < length:
		var start := maxf(cursor, 0.0)
		var finish := minf(cursor + dash, length)
		if finish > start:
			draw_line(from + direction * start, from + direction * finish, color, width, true)
		cursor += step

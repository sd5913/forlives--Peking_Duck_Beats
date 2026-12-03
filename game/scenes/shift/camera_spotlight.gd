extends Control
## Dims the whole canvas except one rectangular slot, so the highlighted control
## is the only thing that reads as active. Mouse-transparent on purpose: the dim
## is a nudge, the hard gate lives on the Start button that needs the camera.

## Slot left fully transparent, in this control's local coordinates.
var hole := Rect2()
## Warm brown-black that keeps the artwork readable underneath. Too light and the
## dim disappears into the dark kitchen wood, so this stays deliberately heavy.
var dim := Color(0.02, 0.01, 0.0, 0.55)
var edge := Color("ffd06f")
## Seconds to reach full strength; the switch into the prompt never snaps.
var fade_seconds := 0.22
var _elapsed := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if _elapsed >= fade_seconds:
		set_process(false)
		return
	_elapsed = minf(_elapsed + delta, fade_seconds)
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if area.size.x <= 1.0 or area.size.y <= 1.0:
		return
	var strength := 1.0
	if fade_seconds > 0.0:
		strength = clampf(_elapsed / fade_seconds, 0.0, 1.0)
		strength = 1.0 - pow(1.0 - strength, 2.0)
	if strength <= 0.0:
		return
	var shade := Color(dim.r, dim.g, dim.b, dim.a * strength)
	if hole.size.x <= 1.0 or hole.size.y <= 1.0:
		draw_rect(area, shade, true)
		return
	var slot := hole.intersection(area)
	# Four bands instead of a punched-through shape: the slot stays fully
	# transparent so the control underneath keeps its original contrast.
	if slot.position.y > area.position.y:
		draw_rect(Rect2(area.position, Vector2(area.size.x, slot.position.y - area.position.y)), shade, true)
	if slot.end.y < area.end.y:
		draw_rect(Rect2(Vector2(area.position.x, slot.end.y), Vector2(area.size.x, area.end.y - slot.end.y)), shade, true)
	if slot.position.x > area.position.x:
		draw_rect(Rect2(Vector2(area.position.x, slot.position.y), Vector2(slot.position.x - area.position.x, slot.size.y)), shade, true)
	if slot.end.x < area.end.x:
		draw_rect(Rect2(Vector2(slot.end.x, slot.position.y), Vector2(area.end.x - slot.end.x, slot.size.y)), shade, true)
	# Warm halo fading outward, so the cut-out reads as a spotlight rather than a
	# rectangular hole punched in a black sheet. Bands start where the cut-out
	# ends and stop short of the neighbouring tab.
	for i in 3:
		var alpha := (0.18 - 0.05 * float(i)) * strength
		draw_rect(slot.grow(8.0 + 7.0 * float(i)), Color(edge.r, edge.g, edge.b, alpha), false, 7.0)
	draw_rect(slot.grow(1.0), Color(edge.r, edge.g, edge.b, 0.24 * strength), false, 2.0)

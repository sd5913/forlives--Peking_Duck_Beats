extends "res://scenes/roasting/roasting_station.gd"
const Visual = preload("res://scenes/rhythm/roast_visual.gd")
var worktop: Control


func build() -> void:
	_picture(self, _texture("art/scene_empty.png"), Rect2(0, 0, 1536, 1024))
	# Keep only the brand: shared navigation and pause controls are drawn above.
	var header_texture := AtlasTexture.new()
	header_texture.atlas = _texture("ui/header.png")
	header_texture.region = Rect2(0, 0, 326, 114)
	_picture(self, header_texture, Rect2(2, 0, 326, 114))
	for entry in [["order", 362], ["roast", 634], ["prepare", 910]]:
		var destination: String = entry[0]
		buttons["nav_" + destination] = _hit(Rect2(entry[1], 8, 248, 72), func(): host._navigate(destination))
	buttons.pause = _hit(Rect2(1452, 14, 64, 64), host._pause)
	_picture(self, _texture("ui/order_rope.png"), Rect2(26, 106, 958, 42))
	_ticket()
	_queue()
	worktop = Visual.new()
	worktop.size = Vector2(1440, 900)
	worktop.scale = Vector2(1536.0 / 1440.0, 1024.0 / 900.0)
	add_child(worktop)
	worktop.initialize(host)
	for i in worktop.cards.size():
		buttons["action_%d" % (i + 1)] = worktop.cards[i]
	refresh_times()


func refresh_times() -> void:
	if is_instance_valid(patience):
		var ticket: Dictionary = session.manager.get_order(session.manager.selected_order_id)
		patience.text = "Patience: %ds" % ceili(ticket.get("remaining_seconds", 0))

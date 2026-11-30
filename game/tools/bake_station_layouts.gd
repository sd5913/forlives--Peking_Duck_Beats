extends SceneTree
## Export genuine editable controls from the approved builders, not flattened screenshots.
const Game = preload("res://scenes/shift/shift_game.tscn")


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.receiver.set_process(false)
	root.focus_exited.disconnect(game._on_focus_lost)
	game.session._arrive()
	game.session._arrive()
	game.session._arrive()
	game._refresh()
	await process_frame
	await process_frame
	_save(game._order_view, "OrderStation", "res://scenes/shift/order_station.tscn")
	game.session.accept_current()
	game.session.navigate("roast")
	var first_id: String = game.session.manager.selected_order_id
	for index in [1, 2]:
		game.session.select_order(game.session.manager.get_visible_orders()[index].order_id)
		game.session.accept_current()
		game.session.perform_action(1)
	game.session.advance_time(12.0)
	game.session.select_order(first_id)
	game._refresh()
	await process_frame
	await process_frame
	_save(game._roasting_view, "RoastingStation", "res://scenes/roasting/roasting_station.tscn")
	game.queue_free()
	await process_frame
	print("Saved editable order and roasting station nodes")
	quit()


func _save(view: Control, title: String, path: String) -> void:
	var scene := Control.new()
	scene.name = title
	scene.size = Vector2(1536, 1024)
	scene.set_script(view.get_script())
	for child in view.get_children():
		var copy := child.duplicate(0)
		scene.add_child(copy)
		_own(copy, scene)
	var packed := PackedScene.new()
	assert(packed.pack(scene) == OK)
	assert(ResourceSaver.save(packed, path) == OK)
	scene.free()


func _own(node: Node, root_node: Node) -> void:
	node.owner = root_node
	if node is Control and node.has_meta("layout_rect"):
		var design_rect: Rect2 = node.get_meta("layout_rect")
		node.position = design_rect.position
		node.size = design_rect.size
	for child in node.get_children():
		_own(child, root_node)

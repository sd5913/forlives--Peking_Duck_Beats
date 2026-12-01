extends SceneTree
## Diagnostic: list every visible Label/Button that still contains ASCII letters
## after the player has chosen Chinese. Run headless; no assertions, print only.
const Session = preload("res://scenes/shift/shift_session.gd")
const TitleScreen = preload("res://scenes/title/title_screen.tscn")
var found: Array[String] = []


func walk(node: Node, path: String) -> void:
	if node is Label and not (node as Label).text.is_empty():
		_check((node as Label).text, path + "/Label")
	elif node is Button and not (node as Button).text.is_empty():
		_check((node as Button).text, path + "/Button")
	elif node is Button:
		for child in node.get_children():
			if child is Label:
				_check((child as Label).text, path + "/ButtonCaption")
	for child in node.get_children():
		walk(child, path + "/" + node.name)


func _check(text: String, path: String) -> void:
	var hit := false
	for i in range(text.length()):
		var ch := text.unicode_at(i)
		if (ch >= 65 and ch <= 90) or (ch >= 97 and ch <= 122):
			hit = true
			break
	if hit and not found.has(text):
		found.append(text)
		print("EN  ", path, " :: ", text.substr(0, 90))


func _init() -> void:
	var title = TitleScreen.instantiate()
	root.add_child(title)
	await process_frame
	title._toggle_language()
	print("=== TITLE language=", title.language, " cover=", title._resolve_cover().resource_path)
	walk(title, "TITLE")
	title.queue_free()

	var sess := Session.new()
	root.add_child(sess)
	set_meta("mk_language", "zh")
	set_meta("mk_guest_intro", true)
	var game = load("res://scenes/shift/shift_game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	print("=== GAME language=", game.language, " session=", game.session.language, " receiver=", game.receiver.language)
	for station in ["order", "roast", "prepare"]:
		game.session.station = station
		game._dirty = true
		await process_frame
		await process_frame
		print("=== STATION ", station, " message=", game.session.message)
		walk(game, "GAME/" + station)
	game.session.set_paused(true)
	game._dirty = true
	await process_frame
	await process_frame
	print("=== PAUSED")
	walk(game, "GAME/paused")
	print("=== camera status=", game.receiver.status)
	print("TOTAL distinct strings=", found.size())
	quit(0)

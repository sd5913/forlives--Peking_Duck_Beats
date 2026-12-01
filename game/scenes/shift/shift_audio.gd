extends Node
## Persistent audio presentation; gameplay state and score calculations stay in the session.
signal cue_played(cue: String)
const FILES := {"music": "kitchen_music", "fire": "oven_fire", "ingredient": "ingredient_add", "sauce": "sauce_spread", "arrival": "order_arrival", "score": "score_reveal", "ui": "ui_click"}
var host: Control
var session: Node
var players: Dictionary = {}
var muted := false
var playback_enabled := DisplayServer.get_name() != "headless"
var _created := 0
var _ingredients: Dictionary = {}
var _scored_order := ""


func initialize(game: Control) -> void:
	host = game
	session = game.session
	for cue in FILES:
		var player := AudioStreamPlayer.new()
		player.name = "Audio_" + cue
		var stream: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % FILES[cue]).duplicate()
		stream.loop = cue in ["music", "fire"]
		player.stream = stream
		player.volume_db = -20.0 if cue == "music" else (-28.0 if cue == "fire" else -10.0)
		add_child(player)
		players[cue] = player
	_created = session.created_count
	_remember_ingredients()
	if playback_enabled:
		players.music.play()
		players.fire.play()
	session.changed.connect(sync)
	get_tree().node_added.connect(_bind_button)
	sync()


func _bind_button(node: Node) -> void:
	if node is BaseButton and host.is_ancestor_of(node):
		node.pressed.connect(func(): play_cue("ui"))


func play_cue(cue: String) -> void:
	if muted or session.paused or not players.has(cue):
		return
	if playback_enabled:
		players[cue].play()
	cue_played.emit(cue)


func toggle_mute() -> void:
	muted = not muted
	sync()


func _remember_ingredients() -> void:
	_ingredients.clear()
	for id in session.food:
		_ingredients[id] = session.food[id].ingredients.duplicate()


func sync() -> void:
	if session.created_count < _created:
		_ingredients.clear()
		_scored_order = ""
	if session.rating.is_empty():
		_scored_order = ""
	if session.created_count > _created:
		play_cue("arrival")
	_created = session.created_count
	for id in session.food:
		var before: Array = _ingredients.get(id, [])
		for ingredient in session.food[id].ingredients:
			if ingredient not in before:
				play_cue("sauce" if ingredient == "sweet_sauce" else "ingredient")
	_remember_ingredients()
	if not session.rating.is_empty() and host._rating_stage() == 4 and _scored_order != str(session.rating.order_id):
		_scored_order = str(session.rating.order_id)
		play_cue("score")
	var rhythm_active: bool = session.rhythm_enabled and session.station == "prepare" and session.current_food().get("stage") == "preparing" and session.rhythm_round().started
	players.music.stream_paused = session.paused or muted or rhythm_active
	players.fire.stream_paused = session.paused or muted or session.station != "roast" or session.oven_count() == 0 or not session.rating.is_empty() or session.summary_visible
	for cue in ["ingredient", "sauce", "arrival", "score", "ui"]:
		players[cue].stream_paused = session.paused or muted


func _exit_tree() -> void:
	for player in players.values():
		player.stop()
		player.stream = null
	players.clear()

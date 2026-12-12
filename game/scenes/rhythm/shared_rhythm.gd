extends "res://scenes/preparation_handoff/shared_preparation.gd"
## Keep the team's editable cooking chrome; Enmin's components replace the worktop.
const Piece = preload("res://scenes/rhythm/components/rhythm_piece.gd")
const Burst = preload("res://scenes/rhythm/components/hit_burst.gd")
const TARGET := Vector2(635, 532)
var round
var target: Control
var combo_feedback: Control
var score_label: Label
var plate: TextureRect
var start_button: Button
var notes: Array[Control] = []
var action_buttons: Dictionary = {}
var last_revision := -1
var fx_root: Control
var last_hit := 0
var flights: Array[Tween] = []
var plate_fillings: Array[TextureRect] = []
const SAUCE_SPREAD = preload("res://assets/ui/preparation_handoff/filling_sauce.png")
var sauce_material: ShaderMaterial


func initialize(game: Control) -> void:
	super.initialize(game)
	round = session.rhythm_round()
	_replace_cooking_gesture_art()
	for child in view.get_node("Game").get_children():
		if child.name not in ["OrderHanger", "OrderTicket", "Queue1", "Queue2", "Queue3", "StatusStrip", "Complete"]:
			child.hide()
	for button in correction_buttons.values():
		button.hide()
	for button in view.gesture_card_buttons:
		button.hide()
	for button in view.side_ingredient_buttons.values():
		button.hide()
	# Existing cards keep their artwork; only input hotspots change.
	_add_action(view.get_node("Gestures/Card1"), Rect2(0, 0, 466, 157), 1)
	for i in range(4):
		_add_action(view.get_node("Gestures/Card2"), Rect2(14 + i * 110, 52, 105, 103), i + 2)
	_add_action(view.get_node("Gestures/Card3"), Rect2(0, 0, 466, 157), 0)
	_piece("rhythm_lane", Rect2(620, 462, 786, 141))
	plate = TextureRect.new()
	# Ignore the PNG's native minimum BEFORE assigning its bounded layout size.
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.texture = load("res://assets/rhythm/single_pancake_plate.png")
	plate.position = Vector2(314, 385)
	plate.size = Vector2(290, 275)
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	for number in range(1, 6):
		var filling := TextureRect.new()
		filling.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# A bowl identifies the incoming cue; only sauce belongs on the pancake.
		filling.texture = SAUCE_SPREAD if number == 5 else Piece.FOOD_TEXTURES[number]
		filling.position = Vector2(60, 87 + number * 7)
		filling.size = Vector2(165, 80)
		filling.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		filling.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(filling)
		plate_fillings.append(filling)
		if number == 5:
			var sauce_patch:=AtlasTexture.new()
			sauce_patch.atlas=SAUCE_SPREAD
			sauce_patch.region=Rect2(160,175,245,180)
			filling.texture=sauce_patch
			filling.stretch_mode=TextureRect.STRETCH_SCALE
			filling.position=Vector2(55,85)
			filling.size=Vector2(180,65)
			plate.move_child(filling,0) # Sauce goes under the solid ingredients.
			var shader:=Shader.new()
			shader.code="shader_type canvas_item; uniform float spread : hint_range(0.0,1.0) = 1.0; void fragment(){ vec4 c=texture(TEXTURE,UV); c.a *= 1.0-smoothstep(spread-0.04,spread,UV.x); COLOR=c; }"
			sauce_material=ShaderMaterial.new()
			sauce_material.shader=shader
			filling.material=sauce_material
	target = _piece("hit_target", Rect2(555, 452, 160, 160))
	combo_feedback = _piece("rhythm_feedback", Rect2(535, 353, 185, 95))
	var frame := _piece("instruction_plaque", Rect2(741, 355, 648, 51))
	frame.instruction = ""
	score_label = host._label(self, "", Rect2(765, 365, 610, 40), 24)
	score_label.add_theme_font_override("font", host._serif_font)
	score_label.clip_text = false
	var instruction := _piece("instruction_plaque", Rect2(710, 610, 486, 40))
	instruction.instruction = "Match the ticket. Let unwanted food pass."
	start_button = host._button(self, "Start Game", Rect2(885, 408, 230, 48), func(): host.start_station_game("prepare", session.start_rhythm))
	start_button.focus_mode = Control.FOCUS_NONE
	fx_root = Control.new()
	fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_root)
	_update()


## Preserve the contributor's cards, fonts, frames and six original hit targets.
## Keep the ingredient pictures clear of the captions on the middle card.
func _replace_cooking_gesture_art() -> void:
	for entry in [["Card1/Gesture1", "place"], ["Card2/Gesture5", "spread"], ["Card3/GestureFist", "roll"]]:
		var picture: TextureRect = view.get_node("Gestures/" + entry[0])
		picture.texture = load("res://assets/ui/cooking_motion/%s.png" % entry[1])
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for entry in [["Gesture2", "gesture_1.png"], ["Gesture3", "gesture_2.png"], ["Gesture4", "gesture_3.png"]]:
		view.get_node("Gestures/Card2/" + entry[0]).texture = load("res://assets/ui/preparation_handoff/" + entry[1])
	var captions := ["1 Hawthorn", "2 Scallion", "3 Cucumber", "Sauce · HOLD"]
	for i in range(captions.size()):
		var caption: Label = view.get_node("Gestures/Card2/SideLabel%d" % (i + 1))
		var icon: TextureRect = view.get_node("Gestures/Card2/Gesture%d" % (i + 2))
		caption.text = captions[i]
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(64, 64)
		icon.position.x = caption.get_rect().get_center().x - icon.size.x * 0.5
		icon.position.y = caption.position.y - icon.size.y - 4.0
	view.get_node("Gestures/Card1/Hint").text = "Pinch once on the beat"
	view.get_node("Gestures/Card3/Hint").text = "Both hands · curl fingers"


func _piece(file: String, rect: Rect2) -> Control:
	var piece: Control = load("res://scenes/rhythm/components/" + file + ".tscn").instantiate()
	piece.position = rect.position
	piece.size = rect.size
	add_child(piece)
	return piece


func _add_action(parent: Control, rect: Rect2, number: int) -> void:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "Duck: pinch / D" if number == 1 else (("Side: gesture or key %d" % (number - 1)) if number in [2, 3, 4] else ("Sauce: keep spreading / hold S" if number == 5 else "Both hands: curl fingers / Space"))
	if number == 5:
		button.button_down.connect(host.sauce_mouse_down)
		button.button_up.connect(host.sauce_mouse_up)
	else:
		button.pressed.connect(func(): host._perform_action(number))
	parent.add_child(button)
	action_buttons[number] = button


func _process(_delta: float) -> void:
	if round == null:
		return
	_update()


func _update() -> void:
	# The legacy display refresh restores these two nodes; keep the old plate out.
	view.get_node("Game/Plate").hide()
	view.get_node("Game/RolledPlate").hide()
	var stage: String = session.current_food().get("stage", "waiting")
	var available: bool = session.can_interact() and stage == "preparing"
	start_button.visible = not round.started and stage != "ready"
	start_button.disabled = not available
	start_button.tooltip_text = "Start the cooking rhythm" if available else "Accept the order, then roast and slice the duck first"
	for button in action_buttons.values():
		button.disabled = not available or not round.started or round.completed
	while notes.size() < round.notes.size():
		var note := _piece("ingredient_note", Rect2(0, 0, 102, 102))
		note.ingredient = round.notes[notes.size()].ingredient
		note.gesture_icon = _gesture_icon_for(note.ingredient)
		notes.append(note)
		move_child(fx_root, -1)
	for i in notes.size():
		var data: Dictionary = round.notes[i]
		var x: float = TARGET.x + (data.time - round.time) * 260 - 51
		var holding: bool = data == round.sauce_hold and not round.sauce_hold.is_empty()
		notes[i].hold_length = minf(maxf(0, float(data.get("duration", 0)) - (round.time - float(data.hold_started) if holding else 0)) * 260, maxf(0, 1400 - (TARGET.x if holding else x + 51)))
		notes[i].hold_active = holding
		notes[i].position = Vector2(TARGET.x - 51 if holding else x, TARGET.y - 51)
		notes[i].visible = round.started and not round.completed and not data.done and (holding or (x >= TARGET.x - 85 and x <= 1304))
	combo_feedback.combo = round.combo
	for i in plate_fillings.size():
		plate_fillings[i].visible = (i + 1 in round.collected or (i == 4 and not round.sauce_hold.is_empty())) and not round.completed
	if not round.sauce_hold.is_empty():
		sauce_material.set_shader_parameter("spread", clampf((round.time - float(round.sauce_hold.hold_started)) / float(round.sauce_hold.duration), 0, 1))
	score_label.text = "Score %04d    Timing %d / 100" % [round.points, round.score()]
	if stage == "preparing":
		view.feedback.text = round.judgment if round.started else "Ready — click Start Game."
	elif stage == "wrapping":
		view.feedback.text = "Rolling the wrap…"
	elif stage == "ready":
		view.feedback.text = "Wrap ready — Complete Order to serve"
	elif session.manager.get_order(order_id).get("status") == "pending":
		view.feedback.text = "Accept this ticket at Order Station first."
	else:
		view.feedback.text = "Finish roasting and slicing this duck first."
	view.get_node("Gestures/Card1/Status").text = "Pinch once on the beat"
	view.get_node("Gestures/Card3/Status").text = "Both hands: curl fingers"
	if round.completed:
		var variant := 2 if 3 not in round.required else (3 if 5 not in round.required else 1)
		plate.texture = load("res://assets/rhythm/order_%02d_single_wrap.png" % variant)
	if last_revision != round.revision:
		last_revision = round.revision
		var brief: String = "Spreading…" if not round.sauce_hold.is_empty() else (round.judgment if round.judgment.length() <= 24 and round.judgment != "Good skip" and round.started else "")
		combo_feedback.show_result(brief, round.combo)
		if round.hits > last_hit:
			last_hit = round.hits
			_fly(round.collected.back())
		if round.judgment in ["Perfect!", "Good!", "Wrap complete!"]:
			target.flash()
			var burst := Burst.new()
			burst.position = TARGET - Vector2(130, 130)
			burst.size = Vector2(260, 260)
			fx_root.add_child(burst)
	# Pause visual effects along with the chart, including all-orders overlays.
	var frozen: bool = session.paused or host._popup_open()
	target.set_process(not frozen)
	combo_feedback.set_process(not frozen)
	for effect in fx_root.get_children():
		effect.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	for flight in flights:
		if flight.is_valid():
			if frozen:
				flight.pause()
			else:
				flight.play()


func _gesture_icon_for(number: int) -> Texture2D:
	if number in [2, 3, 4]:
		return Piece.NUMBER_TEXTURES[number - 1]
	return load("res://assets/ui/cooking_motion/%s.png" % ("roll" if number == 0 else ("spread" if number == 5 else "place")))


func _fly(number: int) -> void:
	if number==5:
		sauce_material.set_shader_parameter("spread", 1.0)
		return
	var food := _piece("ingredient_note", Rect2(TARGET - Vector2(51, 51), Vector2(102, 102)))
	remove_child(food)
	fx_root.add_child(food)
	food.ingredient = number
	food.gesture_icon = _gesture_icon_for(number)
	var tween := create_tween().set_parallel(true)
	flights.append(tween)
	tween.finished.connect(func(): flights.erase(tween))
	tween.tween_property(food, "position", Vector2(414, 469), 0.32)
	tween.tween_property(food, "scale", Vector2(0.34, 0.34), 0.32)
	tween.tween_property(food, "modulate:a", 0.0, 0.12).set_delay(0.23)
	tween.chain().tween_callback(food.queue_free)


func _spread_sauce() -> void:
	# The bowl stays in the rhythm lane. A short wipe spreads the actual sauce.
	sauce_material.set_shader_parameter("spread",0.0)
	var tween:=create_tween()
	flights.append(tween)
	tween.tween_method(func(value: float): sauce_material.set_shader_parameter("spread",value),0.0,1.04,0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func(): flights.erase(tween))

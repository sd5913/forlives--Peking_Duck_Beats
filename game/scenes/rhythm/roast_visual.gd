extends Control
## Work-area rendering adapted from Enmin Wu's roasting playtest; shared UI lives in the host.
const PALE = preload("res://assets/roast_rhythm/duck_undercooked.png")
const READY = preload("res://assets/roast_rhythm/duck_ready.png")
const BURNT = preload("res://assets/roast_rhythm/duck_burnt.png")
const WHOLE = preload("res://assets/roast_rhythm/headless_roast.png")
const ROOM = preload("res://assets/roast_rhythm/scene_empty.png")
const BEAT := 0.6
const APPROACH := 1.2
const GOOD := 0.18
const PERFECT := 0.09
## Shared anchor for the instruction line. Keeping one rect for every stage and
## every cut count stops the text from drifting between cuts 1/2/3.
const HINT_RECT := Rect2(350, 682, 1060, 34)
const HINT_ROAST := "1 / 2 / 3 fingers turn the matching duck when its aura closes"
const HINT_SLICE := "Slice — 1 finger   ·   Send plate / switch station — 2 fingers"
var host: Control
var round
var play: Control
var stage := "start"
var now := 0.0
var sides := [0, 0, 0]
var targets := [4.8, 6.0, 7.2]
var flash := 0.0
var cuts := 0
var sending := false
var transitioning := false
var next_cut := 0.0
var hit_age := 10.0
var hit_strength := 1.0
var hit_positive := true
var judge: Node2D
var roast_layer: Control
var slice_layer: Control
var duck_nodes: Array[Control] = []
var waiting: Array[TextureRect] = []
var board_duck: TextureRect
var plate_food: TextureRect
var cleaver: TextureRect
var hint: Label
var feedback: Label
var start_button: Button
var cards: Array[Button] = []
var last_revision := -1

func initialize(game: Control) -> void:
	host = game
	round = host.session.roast_round()
	play = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	roast_layer = Control.new()
	roast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(roast_layer)
	for i in range(3):
		var duck := Control.new()
		duck.position = Vector2(410 + i * 320, 370)
		duck.size = Vector2(240, 300)
		duck.pivot_offset = Vector2(120, 150)
		duck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roast_layer.add_child(duck)
		pic(duck, PALE, Rect2(30, 0, 180, 260))
		pic(duck, READY, Rect2(30, 0, 180, 260))
		pic(duck, BURNT, Rect2(30, 0, 180, 260))
		duck_nodes.append(duck)
	slice_layer = Control.new()
	slice_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slice_layer)
	board_duck = pic(slice_layer, WHOLE, Rect2(775,450,340,185))
	plate_food = pic(slice_layer, plate_state(0), Rect2(385,415,340,260))
	cleaver = pic(slice_layer, load("res://assets/roast_rhythm/cleaver_painted.png"), Rect2(990,390,150,180))
	cleaver.pivot_offset = Vector2(110,35)
	for i in range(2):
		waiting.append(pic(slice_layer, WHOLE, Rect2(1185, 445 + i * 110, 210, 112)))
	judge = Node2D.new()
	judge.z_index = 5
	judge.draw.connect(draw_judgement)
	add_child(judge)
	feedback = host._label(self, "", Rect2(600,306,805,62), 27, Color("ffe8a4"))
	feedback.add_theme_font_override("font", host._serif_font)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# One fixed line under the play area. The text never depends on cut progress,
	# so all three cuts keep exactly the same anchor and width.
	hint = host._label(self, "", HINT_RECT, 21, Color("ffe6ad"))
	hint.name = "RoastHint"
	hint.add_theme_font_override("font", host._serif_font)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.clip_text = false
	for i in range(3):
		pic(self, load("res://assets/roasting/ui/gesture_card_base.png"), Rect2(16+i*480,724,466,157))
		if i < 3:
			pic(self, host._textures["hand_%d" % (i+1)], Rect2(40+i*480,740,95,125))
		var card: Button = host._button(self, "", Rect2(145+i*480,740,320,122), func(): host._perform_action(i+1))
		card.focus_mode = Control.FOCUS_NONE
		card.add_theme_font_override("font", host._serif_font)
		card.add_theme_font_size_override("font_size", 19)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var clear := StyleBoxEmpty.new()
			card.add_theme_stylebox_override(state, clear)
		card.add_theme_color_override("font_color", Color("542c14"))
		card.add_theme_color_override("font_disabled_color", Color("82603e"))
		cards.append(card)
	start_button = host._button(self, "Start roast", Rect2(775,560,300,65), func(): host.start_station_game("roast", host.session.start_roast_rhythm))
	start_button.focus_mode = Control.FOCUS_NONE
	update_view()

func pic(parent: Node, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _process(_delta: float) -> void:
	update_view()

func update_view() -> void:
	now = round.time
	stage = ("handoff" if round.completed else round.stage) if round.started else "start"
	cuts = round.cuts
	next_cut = round.next_cut
	sides = round.sides
	targets = round.targets
	sending = round.sending
	roast_layer.visible = stage in ["start","roast","transition"]
	slice_layer.visible = stage in ["slice","handoff"]
	var accepted: bool = host.session.manager.get_order(host.session.manager.selected_order_id).get("status") == "accepted"
	start_button.visible = not round.started
	start_button.disabled = not accepted or not host.session.can_interact() or host.session.oven_count() >= int(host.session.rules.oven_slots)
	var running: bool = round.started and not round.completed and host.session.can_interact() and not host._popup_open()
	start_button.text = "Use prepared plate" if not host.session.roast_stock.is_empty() else "Start roast"
	for i in range(3):
		cards[i].disabled = not running or (round.stage == "roast" and sides[i] >= 2) or (round.stage != "roast" and (i == 2 or sending or (i == 0 and cuts >= 3) or (i == 1 and cuts != 3)))
		cards[i].text = "%d. Turn duck %d\nSecond cue: take out" % [i + 1, i + 1] if stage in ["start", "roast", "transition"] else ["1. Slice when rings meet\nThree cuts fill one plate", "2. Send full plate\nThen the next duck arrives", "Plates sent: %d / 3\nScore: %d" % [round.served, round.points]][i]
	if round.started:
		feedback.text = round.judgment
	elif not accepted:
		feedback.text = "Accept this ticket at Order Station first."
	elif not host.session.can_interact():
		feedback.text = "Resume the game before starting the roast."
	elif host.session.oven_count() >= int(host.session.rules.oven_slots):
		feedback.text = "Oven full — finish another roast first."
	else:
		feedback.text = "Ticket accepted — click Start roast."
	hint.text = "Watch each aura — 1 / 2 / 3 select the matching duck" if stage in ["start", "roast", "transition"] else "Cuts %d / 3 — press 1 when rings meet; 2 sends a full plate" % cuts
	if round.from_stock:
		cards[2].text = "Prepared plate reserved\nRemaining stock: %d" % host.session.roast_stock.size()
		hint.text = "This order has a duck plate — continue at Cooking Station"
	for i in range(3):
		var duck: Control = duck_nodes[i]
		duck.visible = sides[i] < 2
		duck.get_child(1).modulate.a = clampf((now - round.starts[i]) / maxf(BEAT, round.original_due[i] - round.starts[i]), 0, 1)
		duck.get_child(2).modulate.a = round.scorch[i]
		var turn_age: float = now - round.starts[i]
		duck.scale.x = maxf(.08, absf(cos(turn_age * PI / .4))) if sides[i] == 1 and turn_age < .4 else 1.0
	for i in range(2):
		waiting[i].visible = not round.from_stock and i < 2 - round.served
	plate_food.position.x = 385.0 - (105.0 * clampf((now - (round.next_duck_at - .35)) / .35, 0, 1) if sending else 0.0)
	plate_food.modulate.a = 0.0 if sending and round.served == 3 else 1.0
	if cuts == 0:
		board_duck.texture = WHOLE
		board_duck.size = Vector2(340,185)
	elif cuts == 1:
		board_duck.texture = atlas("carving_atlas_v2.png",Rect2(0,80,512,400))
		board_duck.size = Vector2(245,185)
	else:
		board_duck.texture = atlas("carving_atlas_v2.png",Rect2(560,80,420,400))
		board_duck.size = Vector2(175,185)
	board_duck.visible = cuts < 3
	plate_food.texture = plate_state(cuts)
	hit_age = maxf(0, now-round.last_cut)
	flash = maxf(0, 1-hit_age*3)*.4
	cleaver.position = Vector2(1000-float(cuts)*65,390+maxf(0,1-hit_age*4)*48)
	cleaver.rotation = -.1*maxf(0,1-hit_age*4)
	if last_revision != round.revision:
		last_revision = round.revision
		hit_positive = not (round.judgment.begins_with("Miss") or round.judgment.begins_with("Wait"))
	queue_redraw()
	judge.queue_redraw()

func _draw() -> void:
	if not is_instance_valid(play): return
	# Central play area only. Existing header, tickets and cards remain untouched.
	var rect := Rect2(350,350,1065,330)
	draw_style_box(panel(Color("39200e")),rect)
	draw_texture_rect_region(ROOM,Rect2(355,355,1055,320),Rect2(50,830,1400,160))
	if stage in ["start","roast","transition"]:
		draw_texture_rect_region(ROOM,Rect2(385,370,995,280),Rect2(940,350,570,365))
		for i in range(3):
			var x := 530+i*320
			draw_line(Vector2(x,365),Vector2(x,390),Color("c99a56"),3)
			if sides[i]<2:
				var near := absf(targets[i]-now)
				var alpha := maxf(0,1-near/0.65)*0.75
				for k in range(1): draw_arc(Vector2(x,515),105+k*5,0,TAU,64,Color(1,0.77,0.28,alpha/(k+1)),2,true)
				if alpha>0:
					draw_arc(Vector2(x,515),115,-1.4,0.5,32,Color(1,0.84,0.45,alpha),3,true)
					draw_colored_polygon(PackedVector2Array([Vector2(x+98,570),Vector2(x+113,558),Vector2(x+112,580)]),Color(1,0.84,0.45,alpha))
			for j in range(6):
				var p := Vector2(410+i*320+j*36,640)
				draw_circle(p,6+sin(now*5+j)*2,Color(1,0.39,0.05,0.5))
	else:
		# Separate raised maple board, visibly lighter than the surrounding table.
		var shadow:=panel(Color(0.08,0.025,0.01,0.45))
		shadow.border_width_left=0; shadow.border_width_right=0
		shadow.border_width_top=0; shadow.border_width_bottom=0
		draw_style_box(shadow,Rect2(758,432,410,235))
		var edge:=panel(Color("82502c"))
		edge.border_color=Color("61391d")
		draw_style_box(edge,Rect2(750,426,410,236))
		var surface:=panel(Color("c69258"))
		surface.border_color=Color("e2b47b")
		surface.set_border_width_all(2)
		draw_style_box(surface,Rect2(750,418,410,232))
		for i in range(18):
			var y:=430+i*12
			var grain:=PackedVector2Array()
			for j in range(25): grain.append(Vector2(762+j*16,y+sin(j*0.43+i*0.8)*2.3))
			draw_polyline(grain,Color(0.4,0.22,0.1,0.12),1,true)
		draw_line(Vector2(768,643),Vector2(1142,643),Color("efc58b"),1.5,true)
		if flash>0: draw_rect(Rect2(750,420,410,235),Color(1,0.87,0.53,flash),false,4)

func draw_judgement() -> void:
	if stage!="slice": return
	var center:=Vector2(925,535)
	# Accepted hit stays visible even after cut 3, when the approach ring disappears.
	if hit_age<0.5:
		var phase:=hit_age/0.5
		var fade:=1.0-phase
		var c:=Color(1,0.79,0.26,fade*hit_strength) if hit_positive else Color(0.9,0.35,0.23,fade*0.55)
		var radius:=62+phase*65
		for k in range(4):
			var halo:=c; halo.a*=0.12
			judge.draw_arc(center,radius+k*3,0,TAU,96,halo,8,true)
		judge.draw_arc(center,radius,0,TAU,96,c,3*fade+1,true)
		if hit_positive:
			judge.draw_arc(center,62+phase*25,0,TAU,96,Color(1,0.95,0.74,fade*0.8*hit_strength),2,true)
			for i in range(12):
				var angle:=i*TAU/12+0.1
				var direction:=Vector2(cos(angle),sin(angle))
				var p:=center+direction*(62+phase*100)
				var tail:=center+direction*(57+phase*82)
				judge.draw_line(tail,p,c,1.6,true)
				var reach:=(2+4*fade)*hit_strength
				judge.draw_line(p-Vector2(reach,0),p+Vector2(reach,0),c,1.8,true)
				judge.draw_line(p-Vector2(0,reach),p+Vector2(0,reach),c,1.8,true)
	if cuts>=3 or sending or transitioning: return
	var left:=next_cut-now
	if left>APPROACH: return
	var inner:=62.0
	var outer:=inner+clampf(left/APPROACH,0,1)*64.0
	var colour:=Color("ffe6a0") if absf(left)<=GOOD else Color(1,0.85,0.5,0.85)
	var pulse:=0.65+0.15*sin(now*TAU/BEAT)
	for k in range(4):
		judge.draw_arc(center,inner+k*2,0,TAU,96,Color(1,0.74,0.23,0.07*pulse),9,true)
		judge.draw_arc(center,outer+k*2,0,TAU,96,Color(1,0.82,0.35,0.08),6,true)
	judge.draw_arc(center,inner,0,TAU,96,Color(1,0.88,0.58,0.75),2,true)
	judge.draw_arc(center,outer,0,TAU,96,colour,3,true)
	# Two small travelling glints follow the moving rim, without covering the food.
	for i in range(2):
		var angle:=now*1.7+i*PI
		judge.draw_arc(center,outer,angle,angle+0.28,16,Color(1,0.97,0.78,0.95),4,true)
		var p:=center+Vector2(cos(angle),sin(angle))*outer
		judge.draw_circle(p,2.6,Color("fff4cc"))
	if absf(left)<=PERFECT:
		judge.draw_arc(center,inner+4,0,TAU,96,Color(1,0.9,0.63,0.6),7,true)
		judge.draw_arc(center,inner,0,TAU,96,Color("fff5d4"),4,true)

func atlas(file: String, region: Rect2) -> AtlasTexture:
	var t:=AtlasTexture.new()
	t.atlas=load("res://assets/roast_rhythm/"+file)
	t.region=region
	return t

func plate_state(n: int) -> AtlasTexture:
	return atlas("radial_plates_v3.png",Rect2((n%2)*768, floori(n/2.0)*512,768,512))

func panel(color: Color) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=color; s.border_color=Color("c98c40"); s.set_border_width_all(3); s.set_corner_radius_all(15)
	return s

func filled_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points:=PackedVector2Array()
	for i in range(64): points.append(center+Vector2(cos(i*TAU/64)*radius.x,sin(i*TAU/64)*radius.y))
	draw_colored_polygon(points,color)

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
## Every line starts with the hand tag: the camera ignores the player's left hand
## on this board, so the constraint belongs in the one place they always read.
const HINT_ROAST := "Right hand · Slap right to left — the duck whose aura closes gets turned"
const HINT_SLICE := "Right hand · Chop — three cuts fill a plate, then the plate sends itself on"
## Two gestures only: slap (turn) and chop (slice). Actions travel through
## _perform_action; 8 is the "slap, you pick the duck" pseudo action.
const CARD_ACTIONS := [8, 1]
## One drawing per gesture: an open palm with a slap spark, and a knife hand with
## its own impact marks. Both are 256x256 so the cards stay visually paired.
const CARD_ICONS := [
	"res://assets/ui/gestures/hand_slap.png",
	"res://assets/ui/gestures/hand_chop.png",
]
## Card artwork is 480x160 (3:1), but the cards themselves are wider bars that run
## almost the full canvas width. Stretching the texture would squash the rounded
## corners, so the plate is drawn as a nine-slice: the two ends keep their own
## pixels and only the flat parchment in the middle grows.
const CARD_MARGIN := 20.0
const CARD_GAP := 16.0
const CARD_WIDTH := (1440.0 - CARD_MARGIN * 2.0 - CARD_GAP) * 0.5
const CARD_START := CARD_MARGIN
const CARD_HEIGHT := 157.0
const CARD_TOP := 724.0
## Width of the end caps preserved verbatim by the nine-slice.
const CARD_PATCH := 36
## Teaching sweep on the first duck. The ghost hand rides the same 0.65s ramp the
## aura uses, so it reaches the left edge exactly when the aura closes: the player
## sees the motion first and the timing second, on the same beat.
const DEMO_HAND := preload("res://assets/ui/gestures/hand_slap.png")
const DEMO_CENTER := Vector2(530, 515)
const DEMO_FROM := Vector2(142, -74)
const DEMO_TO := Vector2(-142, 14)
const DEMO_ARC := 44.0
const DEMO_RAMP := 0.65
const DEMO_TILT := -0.34
const DEMO_SIZE := 104.0
## The knife-hand ghost on the board. It is rotated to point its fused fingers at
## the food, so the pose reads as a downward chop rather than a raised hand.
const CHOP_DEMO := preload("res://assets/ui/gestures/hand_chop.png")
const CHOP_CENTER := Vector2(925, 535)
const CHOP_FROM := Vector2(0, -186)
const CHOP_TO := Vector2(4, -54)
## Side view of a knife hand: the drawing's fingers are rotated a quarter turn
## further so the palm lies horizontal and the blade edge faces the food. Fingers
## pointing straight down read as a stab, not a flat-hand chop.
const CHOP_TILT := PI * 1.5 - 0.12
const CHOP_SIZE := 110.0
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
var demo: Node2D
var roast_layer: Control
var slice_layer: Control
var duck_nodes: Array[Control] = []
var waiting: Array[TextureRect] = []
var board_duck: TextureRect
var plate_food: TextureRect
var cleaver: TextureRect
var hint: Label
var status: Label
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
	# The teaching ghosts live on their own layer above the ducks and the board:
	# this Control draws itself before its children, so anything painted in _draw()
	# would slide underneath the bird it is supposed to demonstrate on.
	demo = Node2D.new()
	demo.z_index = 8
	demo.draw.connect(draw_demo)
	add_child(demo)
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
	# Cut / plate / score readout used to live on the third card; with two gesture
	# cards it sits above the play area instead.
	status = host._label(self, "", Rect2(352, 292, 260, 52), 17, Color("ffe6ad"))
	status.name = "RoastStatus"
	status.add_theme_font_override("font", host._serif_font)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.clip_text = false
	# Two wide cards. The artwork is a 480x160 plate with rounded corners, so it is
	# drawn as a nine-slice rather than a stretched TextureRect: only the flat
	# parchment between the two end caps is scaled, the corners stay round.
	for i in range(CARD_ICONS.size()):
		var card_x := CARD_START + float(i) * (CARD_WIDTH + CARD_GAP)
		card_plate(self, load("res://assets/roasting/ui/gesture_card_base.png"), Rect2(card_x, CARD_TOP, CARD_WIDTH, CARD_HEIGHT))
		var icon: Texture2D = load(CARD_ICONS[i])
		if icon == null:
			icon = host._textures["hand_5"]
		pic(self, icon, Rect2(card_x + 30, CARD_TOP + 11, 112, 136))
		# The button spans the whole plate so the label centre lands on the card
		# centre instead of on the middle of the leftover space beside the icon,
		# and so a click anywhere on the card counts.
		var card: Button = host._button(self, "", Rect2(card_x + 6, CARD_TOP + 18, CARD_WIDTH - 12, 120), func(): host._perform_action(CARD_ACTIONS[i]))
		card.focus_mode = Control.FOCUS_NONE
		card.add_theme_font_override("font", host._serif_font)
		card.add_theme_font_size_override("font_size", 20)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var clear := StyleBoxEmpty.new()
			card.add_theme_stylebox_override(state, clear)
		card.add_theme_color_override("font_color", Color("542c14"))
		card.add_theme_color_override("font_disabled_color", Color("82603e"))
		cards.append(card)
	start_button = host._button(self, "Start roast", Rect2(775,560,300,65), func(): host.start_station_game("roast", host.session.start_roast_rhythm))
	start_button.focus_mode = Control.FOCUS_NONE
	update_view()

## Two cards only: slap turns, chop slices. Both actions are right-hand only, so
## every first line carries the hand tag - the player should never have to guess
## which hand the camera is watching.
func has_turnable_duck() -> bool:
	return sides[0] < 2 or sides[1] < 2 or sides[2] < 2


## The very first turn of a session is taught rather than described. Duck one is
## the only place it appears, and turning it fully switches the demo off for the
## rest of the session.
func sweep_demo_visible() -> bool:
	if stage != "roast" or sides[0] >= 2:
		return false
	return host != null and host.session != null and not host.session.slap_demo_seen


## 0 at the start of the aura's approach, 1 the moment it closes. The aura ramps
## its own alpha over the same window, so both read as one event.
func sweep_progress() -> float:
	return clampf(1.0 - (float(targets[0]) - now) / DEMO_RAMP, 0.0, 1.0)


## Right-upper to left-lower, bowed upward the way a real slap travels.
func sweep_point(p: float) -> Vector2:
	var point: Vector2 = (DEMO_CENTER + DEMO_FROM).lerp(DEMO_CENTER + DEMO_TO, p)
	return point - Vector2(0.0, sin(p * PI) * DEMO_ARC)


## Fade in as the sweep starts and out as it lands, so the ghost never sits still
## on screen pretending to be the player's own hand.
func sweep_alpha(p: float) -> float:
	return clampf(minf(p / 0.12, (1.0 - p) / 0.15), 0.0, 1.0)


func draw_sweep_demo() -> void:
	var p := sweep_progress()
	var alpha := sweep_alpha(p)
	if alpha <= 0.01:
		return
	var start := sweep_point(0.0)
	var previous := start
	var steps := 16
	for i in range(1, steps + 1):
		var t := p * float(i) / float(steps)
		var point := sweep_point(t)
		var fade := float(i) / float(steps)
		demo.draw_line(previous, point, Color(1.0, 0.88, 0.56, alpha * (0.16 + 0.50 * fade)), 3.0, true)
		previous = point
	var tip := sweep_point(p)
	var back := sweep_point(maxf(0.0, p - 0.05))
	var heading := (tip - back).normalized()
	if heading != Vector2.ZERO:
		var normal := Vector2(-heading.y, heading.x) * 10.0
		var tail := tip - heading * 14.0
		demo.draw_line(tail + normal, tip, Color(1.0, 0.88, 0.55, alpha * 0.9), 3.0, true)
		demo.draw_line(tail - normal, tip, Color(1.0, 0.88, 0.55, alpha * 0.9), 3.0, true)
	# Half-size translucent hand, tilted into the sweep.
	demo.draw_set_transform(tip, DEMO_TILT, Vector2.ONE)
	demo.draw_texture_rect(DEMO_HAND, Rect2(-DEMO_SIZE * 0.5, -DEMO_SIZE * 0.5, DEMO_SIZE, DEMO_SIZE), false, Color(1, 1, 1, alpha * 0.62))
	demo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## ===== Chopping-board teaching ghost =======================================
## The knife hand drops straight down the cut line and lands exactly when the two
## approach rings meet, so the player copies the motion and the timing at once.

func chop_demo_visible() -> bool:
	if stage != "slice" or cuts >= 3:
		return false
	return host != null and host.session != null and not host.session.chop_demo_seen


## Same ramp the rings use (APPROACH seconds before next_cut), so the palm reaches
## the food at the moment `next_cut - now` hits zero.
func chop_progress() -> float:
	return clampf(1.0 - (next_cut - now) / APPROACH, 0.0, 1.0)


func chop_point(p: float) -> Vector2:
	return (CHOP_CENTER + CHOP_FROM).lerp(CHOP_CENTER + CHOP_TO, p)


## The knife hand must stay solid right through the landing - that frame is the
## whole point of the demo - so it only fades in, never out.
func chop_alpha(p: float) -> float:
	return clampf(p / 0.12, 0.0, 1.0)


func draw_chop_demo() -> void:
	var p := chop_progress()
	var alpha := chop_alpha(p)
	if alpha <= 0.01:
		return
	var previous := chop_point(0.0)
	var steps := 16
	for i in range(1, steps + 1):
		var t := p * float(i) / float(steps)
		var point := chop_point(t)
		var fade := float(i) / float(steps)
		demo.draw_line(previous, point, Color(1.0, 0.88, 0.56, alpha * (0.18 + 0.55 * fade)), 3.5, true)
		previous = point
	var tip := chop_point(p)
	demo.draw_set_transform(tip, CHOP_TILT, Vector2.ONE)
	demo.draw_texture_rect(CHOP_DEMO, Rect2(-CHOP_SIZE * 0.5, -CHOP_SIZE * 0.5, CHOP_SIZE, CHOP_SIZE), false, Color(1, 1, 1, alpha * 0.64))
	demo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Both teaching layers draw above the ducks and the board.
func draw_demo() -> void:
	if sweep_demo_visible():
		draw_sweep_demo()
	if chop_demo_visible():
		draw_chop_demo()


func card_text(i: int) -> String:
	var slicing: bool = stage not in ["start", "roast", "transition"]
	if i == 0:
		if slicing:
			return "Slap — turn the duck (right hand)\nOnly while the ducks are roasting"
		return "Slap right to left (right hand)\nTurns the duck whose aura closes"
	if slicing:
		return "Chop (right hand)\nThree cuts fill the plate"
	return "Chop — the board (right hand)\nAfter all three ducks are turned"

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

## Nine-slice version of pic(), for art that has to grow along one axis without
## distorting its round corners. Top/bottom margins are left at zero on purpose:
## the plate stretches vertically by less than 2%, and keeping the full-height
## strips intact preserves the two hairlines ruled across the parchment.
func card_plate(parent: Node, texture: Texture2D, rect: Rect2) -> NinePatchRect:
	var node := NinePatchRect.new()
	node.texture = texture
	node.patch_margin_left = CARD_PATCH
	node.patch_margin_right = CARD_PATCH
	node.patch_margin_top = 0
	node.patch_margin_bottom = 0
	node.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	node.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	node.position = rect.position
	node.size = rect.size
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
	# Turning the first duck all the way over is the moment the player has clearly
	# learned the sweep, so the ghost hand never comes back in this session.
	if sides[0] >= 2 and host != null and host.session != null:
		host.session.slap_demo_seen = true
	# One full plate is enough to teach the chop; later plates keep only the rings.
	if round.served >= 1 and host != null and host.session != null:
		host.session.chop_demo_seen = true
	targets = round.targets
	sending = round.sending
	roast_layer.visible = stage in ["start","roast","transition"]
	slice_layer.visible = stage in ["slice","handoff"]
	var accepted: bool = host.session.manager.get_order(host.session.manager.selected_order_id).get("status") == "accepted"
	start_button.visible = not round.started
	start_button.disabled = not accepted or not host.session.can_interact() or host.session.oven_count() >= int(host.session.rules.oven_slots)
	var running: bool = round.started and not round.completed and host.session.can_interact() and not host._popup_open()
	start_button.text = "Use prepared plate" if not host.session.roast_stock.is_empty() else "Start roast"
	var roasting: bool = stage in ["start", "roast", "transition"]
	for i in range(cards.size()):
		var usable := false
		if running:
			usable = (i == 0 and has_turnable_duck()) if roasting else (i == 1 and cuts < 3)
		cards[i].disabled = not usable
		cards[i].text = card_text(i)
	status.text = "Cuts %d / 3  ·  Plates %d / 3\nScore %d" % [cuts, round.served, round.points]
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
	hint.text = HINT_ROAST if stage in ["start", "roast", "transition"] else HINT_SLICE
	if round.from_stock:
		status.text = "Prepared plate reserved\nRemaining stock: %d" % host.session.roast_stock.size()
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
	demo.queue_redraw()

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

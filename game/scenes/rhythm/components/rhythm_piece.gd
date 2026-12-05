@tool
extends Control
## Local component draft: neutral food cues, independent timing target.
## Native drawing stays crisp when resized. No correct/incorrect input on notes.
enum Kind { LANE, TARGET, NOTE, FEEDBACK, INSTRUCTION }
const FONT = preload("res://assets/fonts/bree_serif_regular.ttf")
const FOOD := ["finished_duck_wrap_plate.png", "filling_sliced_roast_duck_1.png", "filling_hawthorn_strips.png", "filling_scallion_strips.png", "filling_cucumber_strips_1.png", "filling_sauce.png"]
const FOOD_TEXTURES := [preload("res://assets/ui/preparation_handoff/finished_duck_wrap_plate.png"), preload("res://assets/ui/preparation_handoff/filling_sliced_roast_duck_1.png"), preload("res://assets/ui/preparation_handoff/filling_hawthorn_strips.png"), preload("res://assets/ui/preparation_handoff/filling_scallion_strips.png"), preload("res://assets/ui/preparation_handoff/filling_cucumber_strips_1.png"), preload("res://assets/ui/food/sweet_bean_sauce.png")]
## Gesture hint badges under each rolling note: 1-5 = finger count matched to
## the ingredient, 0 = fist/roll shown with the team's fist card artwork.
const NUMBER_TEXTURES := [preload("res://assets/ui/preparation_handoff/gesture_fist.png"), preload("res://assets/ui/preparation_handoff/order_thumbnail_1.png"), preload("res://assets/ui/preparation_handoff/order_thumbnail_2.png"), preload("res://assets/ui/preparation_handoff/order_thumbnail_3.png"), preload("res://assets/ui/preparation_handoff/order_thumbnail_4.png"), preload("res://assets/ui/preparation_handoff/order_thumbnail_5.png")]
@export var artwork: Texture2D:
	set(v):
		artwork = v
		queue_redraw()
@export var artwork_region := Rect2():
	set(v):
		artwork_region = v
		queue_redraw()
@export var kind: Kind = Kind.LANE:
	set(v):
		kind = v
		queue_redraw()
@export_range(0, 5) var ingredient := 4:
	set(v):
		ingredient = v
		queue_redraw()
@export var combo := 0:
	set(v):
		combo = v
		queue_redraw()
@export var judgment := "":
	set(v):
		judgment = v
		queue_redraw()
@export var instruction := "Match the order. Hit what you need. Let the rest pass.":
	set(v):
		instruction = v
		queue_redraw()
var hold_length := 0.0:
	set(v):
		hold_length = v
		queue_redraw()
var hold_active := false:
	set(v):
		hold_active = v
		queue_redraw()
var gesture_icon: Texture2D
var energy := 0.0
var feedback_seconds := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func flash() -> void:
	energy = 1.0
	queue_redraw()

func show_result(text: String, new_combo: int) -> void:
	# Call only after a judgment. Never label an upcoming ingredient.
	judgment = text
	combo = new_combo
	feedback_seconds = 0.85
	flash()

func clear_result() -> void:
	judgment = ""
	feedback_seconds = 0.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if energy > 0:
		energy = maxf(0.0, energy-delta*3.0)
		queue_redraw()
	if feedback_seconds > 0:
		feedback_seconds -= delta
		if feedback_seconds <= 0:
			clear_result()

func panel(rect: Rect2, color: Color, border: Color, thickness: int, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)

func centered(text: String, rect: Rect2, font_size: int, color: Color) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(FONT, Vector2(rect.position.x+(rect.size.x-width)*.5, rect.position.y+rect.size.y*.5+font_size*.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Draw the gesture hint just below the ingredient disc so players can read the
## required finger count at a glance: 1-5 badges, or the fist card for ROLL.
func _draw_gesture_badge() -> void:
	var badge: Texture2D = gesture_icon if gesture_icon != null else NUMBER_TEXTURES[clampi(ingredient, 0, 5)]
	if badge == null:
		return
	var side: float = minf(size.x, size.y) * 0.40
	var badge_rect := Rect2(size.x * 0.5 - side * 0.5, size.y - side * 0.86, side, side)
	# Light disc backing keeps the dark badge legible over any lane texture.
	draw_circle(badge_rect.position + badge_rect.size * 0.5, side * 0.54, Color("fff3d2", 0.95), true, -1, true)
	draw_circle(badge_rect.position + badge_rect.size * 0.5, side * 0.54, Color("d69b3c", 0.95), false, 2.0, true)
	draw_texture_rect(badge, badge_rect, false)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var gold := Color("d69b3c")
	var pale := Color("ffe4a1")
	if kind == Kind.NOTE and hold_length > 0:
		var bar := Rect2(size.x * .5, size.y * .5 - 29, hold_length, 58)
		panel(bar, Color("f5b94e") if hold_active else Color("f5d6a0"), gold, 4, 25)
		if hold_length > 16:
			panel(bar.grow(-6), Color("ffd782") if hold_active else Color("ffe7ba"), Color("fff1cf"), 1, 18)
		if hold_length - size.x * .5 > 65:
			centered("HOLD", Rect2(size.x, bar.position.y, hold_length - size.x * .5, bar.size.y), 20, Color("492a13"))
	if artwork != null:
		var region := artwork_region if artwork_region.has_area() else Rect2(Vector2.ZERO,artwork.get_size())
		draw_texture_rect_region(artwork,rect,region)
		if kind == Kind.TARGET:
			var c := size*.5
			var r := minf(size.x,size.y)*.40
			centered("HIT",Rect2(c-Vector2(r*.8,r*.4),Vector2(r*1.6,r*.4)),int(r*.27),Color("492a13"))
			centered("TARGET",Rect2(c-Vector2(r*.8,0),Vector2(r*1.6,r*.4)),int(r*.25),Color("492a13"))
			if energy > 0:
				draw_arc(c,r+energy*10,0,TAU,100,Color(1,.85,.4,energy),2+energy*4,true)
		elif kind == Kind.NOTE:
			var tex: Texture2D = FOOD_TEXTURES[ingredient]
			if tex:
				var source := Rect2(Vector2.ZERO,tex.get_size())
				var factor := minf(size.x,size.y)*.76/maxf(source.size.x,source.size.y)
				var ts := source.size*factor
				draw_texture_rect_region(tex,Rect2(size*.5-ts*.5,ts),source)
			_draw_gesture_badge()
		return
	match kind:
		Kind.LANE:
			panel(rect.grow(-2), Color("281208"), Color("5c2914"), 7, int(size.y*.5))
			panel(rect.grow(-8), Color("38190d"), gold, 3, int(size.y*.48))
			panel(rect.grow(-13), Color("431d0e"), Color("ffe0a1"), 1, int(size.y*.45))
			for i in range(13):
				var pts := PackedVector2Array()
				for j in range(41):
					var x := 24 + (size.x-48)*j/40.0
					pts.append(Vector2(x, 23+(size.y-46)*i/12.0+sin(j*.8+i*1.7)*2))
				draw_polyline(pts, Color(.66,.31,.12,.14), 1, true)
			draw_line(Vector2(28,size.y*.5), Vector2(size.x-28,size.y*.5), Color(.9,.6,.25,.18), 1)
		Kind.TARGET:
			var c := size*.5
			var r := minf(size.x,size.y)*.40
			for i in range(8, 0, -1):
				draw_arc(c,r+i*2.0,0,TAU,100,Color(1,.64,.09,(.025+energy*.018)*(9-i)),2.5,true)
			draw_circle(c,r, Color("8a4c17"),true,-1,true)
			draw_circle(c,r-4, Color("e7ae49"),true,-1,true)
			draw_circle(c,r-9, Color("fff0bd"),true,-1,true)
			draw_arc(c,r-14,0,TAU,100,gold,3,true)
			for i in range(24):
				var a := i*TAU/24.0
				var unit := Vector2(cos(a),sin(a))
				draw_line(c+unit*(r-12),c+unit*(r-5),pale,2,true)
			centered("HIT", Rect2(c-Vector2(r*.8,r*.4),Vector2(r*1.6,r*.4)),int(r*.27),Color("492a13"))
			centered("TARGET", Rect2(c-Vector2(r*.8,0),Vector2(r*1.6,r*.4)),int(r*.25),Color("492a13"))
		Kind.NOTE:
			var c := size*.5
			var r := minf(size.x,size.y)*.46
			draw_circle(c+Vector2(1,3),r,Color(0,0,0,.35),true,-1,true)
			draw_circle(c,r,Color("9c622a"),true,-1,true)
			draw_circle(c,r-3,gold,true,-1,true)
			draw_circle(c,r-5,Color("ffedc7"),true,-1,true)
			draw_arc(c,r-9,0,TAU,80,Color("e4c386"),1,true)
			var tex: Texture2D = FOOD_TEXTURES[ingredient]
			if tex:
				var factor := r*1.45/maxf(tex.get_width(),tex.get_height())
				var ts := tex.get_size()*factor
				draw_texture_rect(tex,Rect2(c-ts*.5,ts),false)
			_draw_gesture_badge()
		Kind.FEEDBACK:
			panel(Rect2(0,0,size.x,48),Color("64210f"),gold,2,16)
			panel(Rect2(5,5,size.x-10,38),Color("64210f"),Color("f1c773"),1,13)
			centered("Combo %d" % combo,Rect2(0,0,size.x,48),28,pale)
			if judgment != "":
				centered(judgment,Rect2(0,51,size.x,44),30,Color("ffe3a0"))
		Kind.INSTRUCTION:
			panel(rect,Color("a65b27"),Color("693a1b"),3,8)
			panel(rect.grow(-4),Color("ffe6b3"),gold,2,6)
			panel(rect.grow(-9),Color("ffe6b3"),Color("bf8b48"),1,3)
			centered(instruction,rect,20,Color("502c16"))

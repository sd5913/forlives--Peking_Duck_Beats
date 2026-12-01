extends Control
var phase := 0.0:
	set(v):
		phase = v
		queue_redraw()
var positive := true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(self,"phase",1.0,.42)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var c := size*.5
	var alpha := 1.0-phase
	var color := Color(1,.78,.27,alpha) if positive else Color(.86,.35,.23,alpha*.65)
	var r := 42+phase*58
	draw_arc(c,r,0,TAU,80,color,4*(1-phase)+1,true)
	if positive:
		for i in range(10):
			var angle := i*TAU/10
			var point := c+Vector2(cos(angle),sin(angle))*(40+phase*85)
			var reach := 3+alpha*5
			draw_line(point-Vector2(reach,0),point+Vector2(reach,0),color,1.8,true)
			draw_line(point-Vector2(0,reach),point+Vector2(0,reach),color,1.8,true)

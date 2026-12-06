extends Control
# Coklu dokunusa uygun yuvarlak buton; surukleyerek nisan alma destekli.

signal fired(aim)
signal pressed_down

var text = ""
var color = Color("c9733a")
var hold_repeat = false
var cooldown_fn: Callable
var finger = -1
var start = Vector2.ZERO
var drag = Vector2.ZERO

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event):
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.distance_to(global_position + size / 2.0) <= size.x / 2.0:
			finger = event.index
			start = event.position
			drag = Vector2.ZERO
			pressed_down.emit()
		elif not event.pressed and event.index == finger:
			finger = -1
			if not hold_repeat:
				fired.emit(drag if drag.length() > 24.0 else Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == finger:
		drag = event.position - start

func _process(_delta):
	if not is_visible_in_tree():
		finger = -1
	if hold_repeat and finger != -1:
		fired.emit(Vector2.ZERO)
	queue_redraw()

func _draw():
	var c = size / 2.0
	var r = size.x / 2.0
	draw_circle(c, r, Color(0.08, 0.06, 0.1, 0.6))
	draw_circle(c, r - 4.0, Color(color, 0.85 if finger == -1 else 1.0))
	if cooldown_fn.is_valid():
		var left = cooldown_fn.call()
		if left > 0.0:
			var pts = PackedVector2Array([c])
			for i in 25:
				var a = -PI / 2.0 + TAU * left * i / 24.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r - 4.0))
			if left > 0.03:
				draw_colored_polygon(pts, Color(0, 0, 0, 0.65))
	var font = ThemeDB.fallback_font
	draw_string(font, Vector2(0, c.y + 5), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color.WHITE)
	if finger != -1 and drag.length() > 24.0:
		draw_line(c, c + drag.limit_length(90.0), Color(1, 0.9, 0.5), 4.0)

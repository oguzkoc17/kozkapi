extends Control
# Yuzen sanal joystick: parmagin indigi yerde dogar.

var player
var finger = -1
var origin = Vector2.ZERO
var knob = Vector2.ZERO
const R = 70.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func release():
	finger = -1
	player.stick = Vector2.ZERO
	queue_redraw()

func _input(event):
	if not is_visible_in_tree():
		return
	var view = get_viewport_rect().size
	if event is InputEventScreenTouch:
		var zone = Rect2(0, view.y * 0.48, view.x * 0.36, view.y * 0.52)
		if event.pressed and finger == -1 and zone.has_point(event.position):
			finger = event.index
			origin = event.position
			knob = origin
			queue_redraw()
		elif not event.pressed and event.index == finger:
			release()
	elif event is InputEventScreenDrag and event.index == finger:
		knob = origin + (event.position - origin).limit_length(R)
		player.stick = (knob - origin) / R
		queue_redraw()

func _draw():
	var view = get_viewport_rect().size
	var o = origin if finger != -1 else Vector2(150, view.y - 140)
	var k = knob if finger != -1 else o
	draw_circle(o, R, Color(1, 1, 1, 0.12))
	draw_arc(o, R, 0, TAU, 40, Color(1, 0.8, 0.5, 0.6), 3.0)
	draw_circle(k, 30.0, Color(1, 0.75, 0.45, 0.65))

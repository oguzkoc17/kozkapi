extends Control

var world

func _process(_delta):
	queue_redraw()

func _dot(p: Vector2, color: Color, r: float):
	var t = world.to_tile(p) / float(world.N)
	var iso_pos = Vector2((t.x - t.y) * 0.5 + 0.5, (t.x + t.y) * 0.5)
	draw_circle(iso_pos * size, r, color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.1, 0.45))
	var s = size
	draw_polyline(PackedVector2Array([Vector2(s.x / 2, 0), Vector2(s.x, s.y / 2), Vector2(s.x / 2, s.y), Vector2(0, s.y / 2), Vector2(s.x / 2, 0)]), Color(1, 0.8, 0.5, 0.6), 1.0)
	_dot(world.iso(world.CITY), Color(1.0, 0.6, 0.2, 0.5), 12.0)
	_dot(world.npc_pos, Color("ffe25a"), 3.0)
	_dot(world.gate_pos, Color("c07bff"), 3.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.alive():
			_dot(e.global_position, Color("ff5a4a"), 5.0 if e == world.boss else 2.0)
	for b in world.bots:
		_dot(b.global_position, Color("7dff8a") if b.in_party else Color("bbbbbb"), 2.0)
	_dot(world.player.global_position, Color.WHITE, 3.5)

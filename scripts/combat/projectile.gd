extends Node2D
# Skill shot: delici koz oku.

const Art = preload("res://scripts/art/art.gd")
const Combat = preload("res://scripts/combat/combat.gd")

var source
var dir = Vector2.RIGHT
var damage = 20.0
var life = 0.9
var drift = Vector2.ZERO
var hit = []

func _ready():
	var l = Art.light(Color("ff8a3d"), 90.0, 1.2)
	l.position.y = -20
	add_child(l)

func _physics_process(delta):
	life -= delta
	global_position += (dir * 420.0 + drift) * delta
	if is_instance_valid(source):
		for t in Combat.targets_of(get_tree(), 0):
			if t.alive() and not hit.has(t) and Combat.dist(global_position, t.global_position) < t.body_radius + 14.0:
				hit.append(t)
				t.take_hit(damage, source, {"knock": 60.0})
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _draw():
	var back = -dir.normalized()
	draw_line(Vector2(0, -20), Vector2(0, -20) + back * 22.0, Color("ff7a2f"), 5.0)
	draw_circle(Vector2(0, -20), 5.0, Color("ffe9a0"))

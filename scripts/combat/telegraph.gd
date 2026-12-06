extends Node2D
# Yerde isaretli boss saldirisi. Botlar "telegraphs" grubunu okuyup kacar.

const Combat = preload("res://scripts/combat/combat.gd")

var source
var radius = 90.0
var delay = 1.1
var damage = 30.0
var t = 0.0

func _ready():
	add_to_group("telegraphs")
	z_index = -5

func contains(p: Vector2) -> bool:
	return Combat.dist(global_position, p) < radius + 12.0

func _physics_process(delta):
	t += delta
	queue_redraw()
	if t >= delay:
		if is_instance_valid(source) and source.alive():
			Combat.area(source, global_position, radius, damage, {"team": 1, "stun": 0.6, "knock": 80.0})
			Feel.shake(10.0)
			Feel.burst(global_position, Color("ff6a3d"), 30, 180.0)
			Sfx.play("boom")
		queue_free()

func _draw():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(1, 0.2, 0.1, 0.22))
	draw_circle(Vector2.ZERO, radius * minf(t / delay, 1.0), Color(1, 0.3, 0.1, 0.35))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1, 0.5, 0.2), 3.0)

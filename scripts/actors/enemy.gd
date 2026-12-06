extends CharacterBody2D

const Art = preload("res://scripts/art/art.gd")
const Combat = preload("res://scripts/combat/combat.gd")
const DB = preload("res://scripts/core/db.gd")

var world
var display_name = "Kul Surungeni"
var max_hp = 70.0
var hp = 70.0
var damage = 12.0
var speed = 70.0
var body_radius = 14.0
var color = Color("8a5560")
var size = 48
var aggro = 200.0
var home = Vector2.ZERO
var target
var cd = 0.0
var windup = 0.0
var stun_time = 0.0
var knock = Vector2.ZERO
var dead = false
var respawn = 0.0
var taunt_time = 0.0
var sprite: Sprite2D
var wobble = 0.0

func _ready():
	collision_layer = 0
	collision_mask = 1
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = body_radius * 0.7
	shape.shape = circle
	add_child(shape)
	add_to_group("enemies")
	sprite = Sprite2D.new()
	sprite.texture = Art.monster(color, size)
	sprite.position.y = -size * 0.4
	add_child(sprite)
	home = global_position
	hp = max_hp

func alive() -> bool:
	return not dead

func taunt(who):
	target = who
	taunt_time = 3.0

func find_target():
	if taunt_time > 0.0 and is_instance_valid(target) and target.alive():
		return
	target = null
	var best = aggro * world.sight()
	for h in get_tree().get_nodes_in_group("heroes"):
		var d = Combat.dist(global_position, h.global_position)
		if h.alive() and d < best and not world.is_safe(h.global_position):
			best = d
			target = h

func take_hit(amount: float, source, opts: Dictionary = {}):
	if dead:
		return
	var crit = randf() < 0.1
	var final_damage = amount * randf_range(0.9, 1.1) * (1.75 if crit else 1.0)
	if opts.get("fire", false) and world.is_raining():
		final_damage *= 0.9
	hp -= final_damage
	var from_player = source == world.player
	var finisher = opts.get("finisher", false)
	Feel.number(global_position, str(roundi(final_damage)), Color("ffd84a") if crit else Color.WHITE, 22 if crit or finisher else 14)
	Feel.burst(global_position + Vector2(0, -18), Color("ffb347"), 14 if crit else 6)
	if from_player:
		Feel.hit_stop(0.11 if crit else (0.09 if finisher else 0.045))
		Feel.shake(6.0 if crit else (5.0 if finisher else 2.0))
		Sfx.play("crit" if crit else "hit")
	sprite.modulate = Color(5, 5, 5)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.14)
	knock = (global_position - source.global_position).normalized() * opts.get("knock", 40.0) * 2.0 * knock_scale()
	if opts.has("stun"):
		stun_time = opts["stun"] * knock_scale()
	if hp <= 0.0:
		die()

func knock_scale() -> float:
	return 1.0

func die():
	dead = true
	respawn = 12.0
	Feel.burst(global_position + Vector2(0, -16), color.lightened(0.3), 22, 140.0)
	var t = create_tween()
	t.tween_property(sprite, "scale", Vector2(1.5, 0.1), 0.3)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	reward()

func reward():
	Game.gain_xp(20)
	Game.gold += randi_range(2, 8)
	Game.quest_event("kill")
	Game.add_item(DB.roll("enemy", world.night_luck()))

func revive():
	dead = false
	hp = max_hp
	global_position = home
	sprite.scale = Vector2.ONE
	modulate.a = 1.0

func _physics_process(delta):
	if dead:
		respawn -= delta
		if respawn <= 0.0:
			revive()
		return
	cd -= delta
	taunt_time -= delta
	wobble += delta * 6.0
	var walk = Vector2.ZERO
	if stun_time > 0.0:
		stun_time -= delta
		windup = 0.0
		sprite.rotation = sin(wobble * 2.0) * 0.2
	else:
		sprite.rotation = 0.0
		walk = act(delta)
	velocity = walk + knock
	knock = knock.move_toward(Vector2.ZERO, delta * 1500.0)
	move_and_slide()
	global_position = world.clamp_to_map(global_position)
	sprite.position.y = -size * 0.4 - absf(sin(wobble)) * (3.0 if walk.length() > 1.0 else 1.0)
	queue_redraw()

func act(delta) -> Vector2:
	find_target()
	if windup > 0.0:
		windup -= delta
		sprite.scale = Vector2(1.2, 0.85)
		if windup <= 0.0:
			sprite.scale = Vector2.ONE
			if is_instance_valid(target) and Combat.dist(global_position, target.global_position) < 55.0:
				target.take_hit(damage * world.night_power(), self, {"knock": 60.0})
		return Vector2.ZERO
	if target == null:
		var back = home - global_position
		return back.normalized() * speed * 0.5 if back.length() > 20.0 else Vector2.ZERO
	var d = Combat.dist(global_position, target.global_position)
	if d < 40.0:
		if cd <= 0.0:
			cd = 1.6
			windup = 0.4
		return Vector2.ZERO
	var dir = (target.global_position - global_position).normalized()
	if world.is_safe(global_position + dir * 20.0):
		return Vector2.ZERO
	return Vector2(dir.x, dir.y * 0.65) * speed

func _draw():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, body_radius, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	if hp < max_hp and not dead:
		draw_rect(Rect2(-20, -size - 4, 40, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-20, -size - 4, 40.0 * maxf(hp, 0.0) / max_hp, 4), Color("e0483e"))

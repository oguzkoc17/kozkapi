extends CharacterBody2D
# Ortak simulasyon. Girdi kaynagi (dokunmatik, bot AI, ileride ag) yalniz komut uretir:
# move_input, attack(), cast(n, dir), dash()

const PaperDoll = preload("res://scripts/art/paper_doll.gd")
const Art = preload("res://scripts/art/art.gd")
const Combat = preload("res://scripts/combat/combat.gd")
const Projectile = preload("res://scripts/combat/projectile.gd")
const DB = preload("res://scripts/core/db.gd")

const SKILLS = [
	{"cd": 3.0, "mp": 15.0}, {"cd": 8.0, "mp": 30.0}, {"cd": 20.0, "mp": 40.0},
]

var world
var display_name = "Kozcu"
var team = 0
var max_hp = 150.0
var hp = 150.0
var max_mp = 100.0
var mp = 100.0
var base_atk = 12.0
var armor = 5.0
var speed = 130.0
var body_radius = 14.0
var move_input = Vector2.ZERO
var knock = Vector2.ZERO
var stun_time = 0.0
var invuln = 0.0
var buff_time = 0.0
var cooldowns = [0.0, 0.0, 0.0]
var dash_cd = 0.0
var dash_time = 0.0
var attack_cd = 0.0
var combo = 0
var combo_window = 0.0
var dead = false
var respawn = 0.0
var spawn_point = Vector2.ZERO
var doll
var gear = {}

func _ready():
	collision_layer = 0
	collision_mask = 1
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 9.0
	shape.shape = circle
	add_child(shape)
	add_to_group("heroes")
	doll = PaperDoll.new()
	doll.equipment = gear
	add_child(doll)
	doll.face(Vector2.DOWN)
	spawn_point = global_position

func alive() -> bool:
	return not dead

func attack_power() -> float:
	var bonus = 0.0
	for item in gear.values():
		bonus += item.get("atk", 0)
	return (base_atk + bonus) * (1.3 if buff_time > 0.0 else 1.0)

func defense() -> float:
	var bonus = 0.0
	for item in gear.values():
		bonus += item.get("def", 0)
	return armor + bonus

func can_act() -> bool:
	return not dead and stun_time <= 0.0 and dash_time <= 0.0

func aim_assist(dir: Vector2, reach: float) -> Vector2:
	var best = dir
	var best_d = reach
	for t in Combat.targets_of(get_tree(), team):
		var to = t.global_position - global_position
		var d = Combat.dist(global_position, t.global_position)
		if t.alive() and d < best_d and absf(Combat.ground(dir).angle_to(Combat.ground(to))) < 0.55:
			best = to.normalized()
			best_d = d
	return best

func attack():
	if not can_act() or attack_cd > 0.0:
		return
	set_mounted(false)
	combo = (combo + 1) % 3 if combo_window > 0.0 else 0
	attack_cd = 0.5 if combo == 2 else 0.28
	combo_window = attack_cd + 0.45
	var dir = aim_assist(doll.facing, 90.0)
	doll.face(dir)
	doll.combo = combo
	doll.play("attack")
	Sfx.play("swing")
	var step = combo
	await get_tree().create_timer(0.14 if step == 2 else 0.1).timeout
	if dead or stun_time > 0.0:
		return
	var mult = [1.0, 1.1, 1.8][step]
	var opts = {"team": team, "dir": dir, "arc": 1.3, "knock": 150.0 if step == 2 else 40.0, "finisher": step == 2}
	Combat.area(self, global_position, 58.0, attack_power() * mult, opts)
	_slash(dir, step)

func _slash(dir: Vector2, step: int):
	var line = Line2D.new()
	var a = dir.angle()
	var r = 46.0 if step == 2 else 36.0
	for i in 9:
		var ang = a - 1.2 + i * 0.3
		line.add_point(Vector2(cos(ang) * r, sin(ang) * r * 0.6 - 20.0))
	line.width = 7.0 if step == 2 else 4.0
	line.default_color = Color(1.0, 0.85, 0.5, 0.9)
	add_child(line)
	var t = line.create_tween()
	t.tween_property(line, "modulate:a", 0.0, 0.16)
	t.tween_callback(line.queue_free)

func cast(index: int, dir: Vector2 = Vector2.ZERO) -> bool:
	var s = SKILLS[index]
	if not can_act() or cooldowns[index] > 0.0 or mp < s["mp"]:
		return false
	set_mounted(false)
	mp -= s["mp"]
	cooldowns[index] = s["cd"]
	if dir.length() < 0.1:
		dir = aim_assist(doll.facing, 300.0)
	doll.face(dir)
	doll.play("skill")
	Sfx.play("skill")
	match index:
		0:
			var p = Projectile.new()
			p.source = self
			p.dir = dir.normalized()
			p.damage = attack_power() * 1.6
			p.drift = world.wind_vector() * 40.0
			p.position = global_position
			get_parent().add_child(p)
		1:
			Combat.area(self, global_position, 100.0, attack_power() * 1.4, {"team": team, "stun": 1.0, "knock": 120.0, "fire": true})
			for i in 12:
				var ang = TAU * i / 12.0
				Feel.burst(global_position + Vector2(cos(ang) * 80.0, sin(ang) * 40.0), Color("ff7a2f"), 6, 60.0)
			Feel.shake(5.0)
		2:
			buff_time = 8.0
			Feel.burst(global_position + Vector2(0, -24), Color("ffd35a"), 24, 120.0)
	return true

func dash():
	if not can_act() or dash_cd > 0.0:
		return
	dash_cd = 1.5
	dash_time = 0.2
	invuln = 0.25
	var dir = move_input if move_input.length() > 0.1 else doll.facing
	knock = dir.normalized() * 660.0
	doll.face(dir)
	doll.play("dash")
	Sfx.play("dash")
	for i in 3:
		var ghost = PaperDoll.new()
		ghost.equipment = gear
		ghost.position = global_position + dir.normalized() * i * 36.0
		ghost.modulate = Color(0.6, 0.8, 1.0, 0.45)
		get_parent().add_child(ghost)
		ghost.face(dir)
		var t = ghost.create_tween()
		t.tween_property(ghost, "modulate:a", 0.0, 0.2 + i * 0.05)
		t.tween_callback(ghost.queue_free)

func set_mounted(on: bool):
	if doll.mounted == on or not gear.has("mount"):
		return
	doll.mounted = on
	doll.refresh()
	Feel.burst(global_position, Color(0.8, 0.7, 0.6), 12, 70.0)

func take_hit(damage: float, source, opts: Dictionary = {}):
	if dead or invuln > 0.0:
		return
	var final_damage = maxf(1.0, damage * 100.0 / (100.0 + defense() * 3.0))
	hp -= final_damage
	set_mounted(false)
	doll.play("hurt")
	flash()
	Feel.number(global_position, str(roundi(final_damage)), Color("ff5a5a"))
	if is_instance_valid(source):
		knock = (global_position - source.global_position).normalized() * opts.get("knock", 40.0) * 2.0
	if opts.has("stun"):
		stun_time = opts["stun"]
		doll.play("stun")
	on_damaged()
	if hp <= 0.0:
		die()

func on_damaged():
	pass

func flash():
	doll.modulate = Color(4, 4, 4)
	create_tween().tween_property(doll, "modulate", Color.WHITE, 0.14)

func die():
	dead = true
	hp = 0.0
	stun_time = 0.0
	respawn = 8.0
	doll.mounted = false
	doll.refresh()
	doll.play("death")

func revive():
	dead = false
	hp = max_hp
	mp = max_mp
	invuln = 2.0
	global_position = spawn_point
	doll.play("revive")

func _physics_process(delta):
	for i in 3:
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	dash_time = maxf(0.0, dash_time - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	combo_window = maxf(0.0, combo_window - delta)
	invuln = maxf(0.0, invuln - delta)
	buff_time = maxf(0.0, buff_time - delta)
	if dead:
		respawn -= delta
		if respawn <= 0.0:
			revive()
		return
	mp = minf(max_mp, mp + delta * 4.0)
	if stun_time > 0.0:
		stun_time -= delta
		if stun_time <= 0.0:
			doll.play("idle")
		move_input = Vector2.ZERO
	think(delta)
	var walk = Vector2.ZERO
	if can_act():
		walk = move_input.limit_length(1.0) * speed
		if doll.mounted:
			walk *= 1.0 + gear["mount"]["speed"]
		if doll.anim == "attack" or doll.anim == "skill":
			walk *= 0.25
		else:
			doll.face(move_input)
	walk.y *= 0.65
	velocity = walk + knock
	knock = knock.move_toward(Vector2.ZERO, delta * 1800.0)
	move_and_slide()
	global_position = world.clamp_to_map(global_position)
	doll.wind = world.wind_vector().length()
	doll.locomotion(walk)
	queue_redraw()

func think(_delta):
	pass

func _draw():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	if stun_time > 0.0:
		for i in 3:
			var a = Time.get_ticks_msec() / 150.0 + i * TAU / 3.0
			draw_rect(Rect2(cos(a) * 14.0 - 2.0, -60.0 + sin(a) * 4.0, 4, 4), Color("ffe25a"))

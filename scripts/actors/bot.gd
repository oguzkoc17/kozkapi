extends "res://scripts/actors/actor.gd"
# Akilli bot. Durumlar: sehir, takip, savas, kacin, toparlan (olum actor.gd'de).

const LINES = [
	["genel", "Demirci yine fiyat arttirmis."],
	["genel", "Kul tarlalarina gelen var mi?"],
	["klan", "Aksam sise karsi nobetteyiz."],
	["klan", "Mahzen icin tank araniyor."],
	["genel", "Hava yine bozuyor, fenerleri yakin."],
]

var role = "dps"
var in_party = false
var leader
var state = "sehir"
var goal = Vector2.ZERO
var target
var think_timer = 0.0
var wait = 0.0
var chatter = 20.0
var dodge_skill = 0.75
var reaction = 0.25
var seen = {}
var heal_cd = 0.0
var slot = 0

func _ready():
	super()
	speed = randf_range(105.0, 135.0)
	dodge_skill = randf_range(0.6, 0.9)
	reaction = randf_range(0.15, 0.4)
	chatter = randf_range(15.0, 60.0)
	if role == "tank":
		max_hp = 380.0
		armor = 18.0
	elif role == "healer":
		max_hp = 200.0
	else:
		base_atk = 15.0
	hp = max_hp
	goal = global_position
	var label = Label.new()
	label.text = "[BOT] " + display_name
	label.add_theme_font_size_override("font_size", 9)
	label.modulate = Color("9fe8a0") if in_party else Color("d8d0c0")
	label.position = Vector2(-30, -72)
	add_child(label)

func think(delta):
	heal_cd -= delta
	chatter -= delta
	if chatter <= 0.0:
		chatter = randf_range(40.0, 90.0)
		var line = LINES[randi() % LINES.size()]
		Game.chat(line[0], display_name + ": " + line[1])
	think_timer -= delta
	if think_timer <= 0.0:
		think_timer = 0.2
		decide()
	match state:
		"sehir":
			wait -= delta
			if global_position.distance_to(goal) < 16.0 or get_slide_collision_count() > 0 and wait < -4.0:
				if wait <= -6.0 or global_position.distance_to(goal) < 16.0 and wait <= 0.0:
					goal = world.random_city_point()
					wait = randf_range(2.0, 6.0)
				move_input = Vector2.ZERO
			else:
				_go(goal, 0.55)
		"takip":
			var offset = Vector2(cos(slot * 2.1), sin(slot * 2.1) * 0.5) * 60.0
			_go(leader.global_position + offset, 1.0)
		"kacin":
			_go(goal, 1.0)
		"toparlan":
			_go(goal, 1.0)
			if hp < max_hp * 0.3 and heal_cd <= 0.0:
				heal_cd = 10.0
				hp += max_hp * 0.35
				Feel.number(global_position, "iksir", Color("7dff8a"), 11)
		"savas":
			_fight()

func _go(point: Vector2, throttle: float):
	var to = point - global_position
	if to.length() < 14.0:
		move_input = Vector2.ZERO
		return
	move_input = to.normalized() * throttle
	if get_slide_collision_count() > 0:
		move_input = move_input.rotated(1.2)

func decide():
	# 1) Yer isaretinden kac
	for t in get_tree().get_nodes_in_group("telegraphs"):
		if t.contains(global_position):
			var id = t.get_instance_id()
			if not seen.has(id):
				seen[id] = [randf() < dodge_skill, t.t + reaction]
			if seen[id][0] and t.t >= seen[id][1]:
				var away = global_position - t.global_position
				if away.length() < 1.0:
					away = Vector2.RIGHT
				goal = t.global_position + away.normalized() * (t.radius + 40.0)
				state = "kacin"
				if t.delay - t.t < 0.45:
					move_input = away.normalized()
					dash()
				return
	var boss = world.boss
	var boss_up = is_instance_valid(boss) and boss.alive()
	# 2) Dusuk can
	if hp < max_hp * 0.3:
		state = "toparlan"
		var threat = target.global_position if is_instance_valid(target) else global_position + Vector2.RIGHT
		goal = global_position + (global_position - threat).normalized() * 120.0
		return
	# 3) Sifaci
	if role == "healer" and heal_cd <= 0.0:
		for h in get_tree().get_nodes_in_group("heroes"):
			if h.alive() and h.hp < h.max_hp * 0.6 and Combat.dist(global_position, h.global_position) < 220.0:
				heal_cd = 6.0
				h.hp = minf(h.max_hp, h.hp + 60.0)
				doll.play("skill")
				Feel.number(h.global_position, "+60", Color("7dff8a"))
				break
	# 4) Hedef sec
	target = null
	if boss_up:
		target = boss
	else:
		var anchor = leader.global_position if in_party else global_position
		var best = 230.0 * world.sight() if in_party else 0.0
		for e in get_tree().get_nodes_in_group("enemies"):
			var d = Combat.dist(anchor, e.global_position)
			if e.alive() and d < best:
				best = d
				target = e
	if in_party and not boss_up and Combat.dist(global_position, leader.global_position) > 320.0:
		target = null
	if target != null:
		state = "savas"
	elif in_party:
		state = "takip"
		if Combat.dist(global_position, leader.global_position) > 900.0:
			global_position = leader.global_position
	else:
		if state != "sehir":
			goal = world.random_city_point()
		state = "sehir"

func _fight():
	if not is_instance_valid(target) or not target.alive():
		move_input = Vector2.ZERO
		return
	var to = target.global_position - global_position
	var d = Combat.dist(global_position, target.global_position)
	var reach = 150.0 if role == "healer" else 40.0 + target.body_radius
	if d > reach:
		_go(target.global_position, 1.0)
		if d < 260.0 and role != "tank":
			cast(0, to)
	else:
		move_input = Vector2.ZERO
		doll.face(to)
		if role == "healer":
			cast(0, to)
		else:
			if d < 100.0 and randf() < 0.01:
				cast(1)
			attack()
			if role == "tank" and target.has_method("taunt"):
				target.taunt(self)

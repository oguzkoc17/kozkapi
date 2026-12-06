extends "res://scripts/actors/enemy.gd"
# Dunya boss'u: 3 faz, isaretli alan saldirilari.

const Telegraph = preload("res://scripts/combat/telegraph.gd")

var attack_timer = 2.0
var phase = 1
var contribution = 0.0

func _ready():
	display_name = "Boynuzlu Korbeden"
	max_hp = 2600.0
	damage = 28.0
	speed = 45.0
	body_radius = 40.0
	size = 128
	color = Color("7a2a2a")
	aggro = 600.0
	super()
	var l = Art.light(Color("ff4a2a"), 200.0, 1.0)
	l.position.y = -40
	add_child(l)

func knock_scale() -> float:
	return 0.08

func take_hit(amount: float, source, opts: Dictionary = {}):
	if source == world.player:
		contribution += amount
	super(amount, source, opts)
	var next_phase = 1 if hp > max_hp * 0.66 else (2 if hp > max_hp * 0.33 else 3)
	if next_phase > phase and not dead:
		phase = next_phase
		Game.chat("sistem", "%s %d. faza gecti!" % [display_name, phase])
		Feel.shake(10.0)
		if phase == 3:
			speed *= 1.25

func act(delta) -> Vector2:
	find_target()
	attack_timer -= delta
	if target == null:
		return Vector2.ZERO
	if attack_timer <= 0.0:
		attack_timer = 2.2 if phase == 3 else 3.2
		_slam(global_position if randf() < 0.5 else target.global_position, 100.0, 1.2)
		if phase >= 2:
			for i in 3:
				_slam(target.global_position + Vector2(randf_range(-150, 150), randf_range(-75, 75)), 55.0, 1.4)
		return Vector2.ZERO
	if Combat.dist(global_position, target.global_position) < 70.0:
		return Vector2.ZERO
	var dir = (target.global_position - global_position).normalized()
	return Vector2(dir.x, dir.y * 0.65) * speed

func _slam(pos: Vector2, radius: float, delay: float):
	var t = Telegraph.new()
	t.source = self
	t.position = pos
	t.radius = radius
	t.delay = delay
	t.damage = damage * world.night_power()
	get_parent().add_child(t)

func reward():
	if contribution >= max_hp * 0.02:
		Game.gain_xp(400)
		Game.gold += 250
		var item = DB.roll("boss", Game.pity)
		Game.pity = 0.0 if item.get("rarity", 0) >= 3 else Game.pity + 2.0
		Game.add_item(item)
		Game.quest_event("boss")
	Game.chat("sistem", display_name + " yenildi!")
	Game.chat("klan", "Ayla: Harika is, herkes ganimetine baksin!")

func revive():
	queue_free()

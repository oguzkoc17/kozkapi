extends Node2D

const Art = preload("res://scripts/art/art.gd")
const Combat = preload("res://scripts/combat/combat.gd")
const DB = preload("res://scripts/core/db.gd")

var kind = "barrel"
var hp = 20.0
var body_radius = 12.0
var broken = false
var sprite: Sprite2D

func _ready():
	add_to_group("breakables")
	sprite = Sprite2D.new()
	sprite.texture = Art.prop(kind)
	sprite.position.y = -12
	add_child(sprite)
	if kind == "crystal":
		var l = Art.light(Color("5fe0d0"), 80.0, 0.9)
		l.position.y = -14
		add_child(l)

func alive() -> bool:
	return not broken

func take_hit(amount: float, source, _opts: Dictionary = {}):
	if broken:
		return
	hp -= amount
	Feel.burst(global_position + Vector2(0, -12), Color("c69a5c"), 5)
	if hp > 0.0:
		var t = create_tween()
		t.tween_property(sprite, "rotation", 0.25, 0.05)
		t.tween_property(sprite, "rotation", 0.0, 0.08)
		return
	broken = true
	visible = false
	Sfx.play("break")
	Feel.burst(global_position + Vector2(0, -12), Color("e0b878"), 18, 150.0)
	Feel.shake(3.0)
	Game.quest_event("break")
	Game.add_item(DB.roll("breakable"))
	if kind == "bomb":
		Sfx.play("boom")
		Feel.shake(9.0)
		Feel.burst(global_position, Color("ff7a2f"), 40, 220.0)
		Combat.area(source, global_position, 96.0, 60.0, {"knock": 160.0, "fire": true})
	await get_tree().create_timer(45.0).timeout
	broken = false
	visible = true
	hp = 20.0

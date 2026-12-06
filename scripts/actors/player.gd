extends "res://scripts/actors/actor.gd"

var stick = Vector2.ZERO
var auto_target = null

func _ready():
	gear = Game.equipment
	max_hp = 260.0
	hp = max_hp
	super()
	var l = Art.light(Color("ffb066"), 150.0, 0.55)
	l.position.y = -24
	add_child(l)
	Game.changed.connect(func(): doll.set_equipment(Game.equipment))

func think(_delta):
	max_hp = 240.0 + Game.level * 20.0
	base_atk = 12.0 + Game.level * 2.0
	var keys = Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if get_viewport().gui_get_focus_owner() is LineEdit:
		keys = Vector2.ZERO
	var manual = stick if stick.length() > 0.12 else keys
	if manual.length() > 0.12:
		auto_target = null
		# %70 altinda yurume, ustunde kosma
		move_input = manual.normalized() * (1.0 if manual.length() > 0.7 else 0.6)
	elif auto_target != null:
		var to = auto_target - global_position
		move_input = to.normalized() if to.length() > 24.0 else Vector2.ZERO
		if to.length() <= 24.0:
			auto_target = null
	else:
		move_input = Vector2.ZERO

func toggle_mount():
	if can_act():
		set_mounted(not doll.mounted)

func drink(kind: String):
	if dead or Game.potions[kind] <= 0:
		return
	Game.potions[kind] -= 1
	if kind == "hp":
		hp = minf(max_hp, hp + 100.0)
		Feel.number(global_position, "+100", Color("7dff8a"))
	else:
		mp = minf(max_mp, mp + 60.0)
		Feel.number(global_position, "+60", Color("7ab8ff"))
	Game.changed.emit()

func on_damaged():
	Feel.hit_stop(0.06)
	Feel.shake(4.0)
	Sfx.play("hurt")
	Input.vibrate_handheld(30)

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_J: attack()
		KEY_K: cast(0)
		KEY_L: cast(1)
		KEY_U: cast(2)
		KEY_SPACE: dash()
		KEY_M: toggle_mount()
		KEY_1: drink("hp")
		KEY_2: drink("mp")

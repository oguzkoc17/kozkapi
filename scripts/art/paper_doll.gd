extends Node2D
# Moduler karakter: her parca ayri Sprite2D. Bacak/pelerin kareleri + parca bazli hareket.

const Art = preload("res://scripts/art/art.gd")
const DB = preload("res://scripts/core/db.gd")
const DURATION = {"attack": 0.36, "skill": 0.6, "hurt": 0.22, "dash": 0.22, "death": 0.9, "stun": 1.0}

var parts = {}
var rig: Node2D
var equipment = {}
var anim = "idle"
var time = 0.0
var view = -1
var facing = Vector2.DOWN
var mounted = false
var combo = 0
var wind = 0.0

func _ready():
	rig = Node2D.new()
	add_child(rig)
	for key in ["mount", "cape", "body", "armor", "helmet", "weapon"]:
		var s = Sprite2D.new()
		s.hframes = 4
		s.position = Vector2(0, -27)
		rig.add_child(s)
		parts[key] = s
	refresh()

func set_equipment(e: Dictionary):
	equipment = e
	if rig:
		refresh()

func _tint(slot: String) -> Color:
	if equipment.has(slot):
		return DB.TINT[equipment[slot]["rarity"]]
	return DB.TINT[0]

func refresh():
	var v = maxi(view, 0)
	for key in parts:
		var drawn_view = 2 if key == "weapon" else v
		var tint = Color.WHITE if key == "body" else _tint(key)
		parts[key].texture = Art.layer(key, drawn_view, tint)
		parts[key].visible = key == "body" or equipment.has(key)
	parts["mount"].visible = mounted and equipment.has("mount")

func play(next_anim: String):
	if anim == "death" and next_anim != "revive":
		return
	if next_anim == "revive":
		next_anim = "idle"
		rig.rotation = 0.0
		modulate = Color.WHITE
	anim = next_anim
	time = 0.0

func busy() -> bool:
	return DURATION.has(anim) and anim != "stun" and time < DURATION[anim]

func locomotion(velocity: Vector2):
	if anim == "death" or anim == "stun" or busy():
		return
	var speed = velocity.length()
	var next_anim = "idle" if speed < 5.0 else ("run" if speed > 110.0 else "walk")
	if next_anim != anim:
		anim = next_anim
		time = 0.0

func face(dir: Vector2):
	if dir.length() < 0.1:
		return
	facing = dir.normalized()
	# 8 yon: 0=D, 1=GD, 2=G, 3=GB, 4=B, 5=KB, 6=K, 7=KD
	var octant = posmod(roundi(facing.angle() / (PI / 4.0)), 8)
	var v = [2, 1, 0, 1, 2, 3, 4, 3][octant]
	var flip = octant in [3, 4, 5]
	rig.scale.x = -1.0 if flip else 1.0
	if v != view:
		view = v
		refresh()

func _process(delta):
	time += delta
	var frame = 0
	var bob = 0.0
	var lean = 0.0
	var local = Vector2(absf(facing.x), facing.y)
	var weapon_angle = 0.9
	match anim:
		"idle":
			bob = roundf(sin(time * 3.0))
		"walk", "run":
			var rate = 14.0 if anim == "run" else 9.0
			frame = int(time * rate * 0.6) % 4
			bob = -absf(sin(time * rate)) * 2.0
			lean = 0.07 if anim == "run" else 0.02
		"attack":
			var t = clampf(time / DURATION["attack"], 0.0, 1.0)
			var swing = ease(clampf((t - 0.25) / 0.35, 0.0, 1.0), 0.3)
			var sign_ = -1.0 if combo == 1 else 1.0
			var spread = 2.9 if combo == 2 else 2.0
			weapon_angle = local.angle() + sign_ * lerpf(-spread, spread * 0.7, swing)
			lean = lerpf(-0.12, 0.18, swing) * (1.0 - t * 0.5)
			frame = 1
		"skill":
			weapon_angle = -PI / 2.0 + sin(time * 30.0) * 0.1
			bob = -sin(clampf(time / 0.6, 0.0, 1.0) * PI) * 6.0
		"hurt":
			lean = -0.2 * (1.0 - time / DURATION["hurt"])
		"dash":
			lean = 0.35
			frame = 1
		"stun":
			lean = sin(time * 8.0) * 0.12
		"death":
			var t = clampf(time / 0.5, 0.0, 1.0)
			rig.rotation = -PI / 2.0 * ease(t, 2.0) * rig.scale.x
			modulate.a = 1.0 - clampf((time - 0.5) / 0.8, 0.0, 0.6)
	if anim != "death":
		rig.rotation = lerp_angle(rig.rotation, lean * rig.scale.x, minf(delta * 18.0, 1.0))
	var ride = -12.0 if mounted else 0.0
	for key in ["body", "armor"]:
		parts[key].frame = 0 if mounted else frame
		parts[key].position.y = -27.0 + ride + bob
	parts["helmet"].position.y = -27.0 + ride + bob * 1.2
	parts["cape"].frame = int(time * (4.0 + wind * 8.0 + (6.0 if anim == "run" else 0.0))) % 4
	parts["cape"].position.y = -27.0 + ride + bob * 0.6
	parts["mount"].frame = int(time * 10.0) % 4 if anim in ["walk", "run", "dash"] else 0
	var w = parts["weapon"]
	w.position = Vector2(7, -22 + ride + bob)
	w.rotation = lerp_angle(w.rotation, weapon_angle, minf(delta * 30.0, 1.0))
	# Katman sirasi: kuzeye bakarken pelerin one, silah arkaya
	var north = view >= 3
	rig.move_child(parts["cape"], 4 if north else 1)
	if north:
		rig.move_child(parts["weapon"], 1)
	else:
		rig.move_child(parts["weapon"], 5)

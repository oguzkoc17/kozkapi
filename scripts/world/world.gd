extends Node2D
# Kozkapi haritasi (64x64 izometrik karo). Yeni bolge = bu sozlesmeyi saglayan yeni sahne.

const DB = preload("res://scripts/core/db.gd")
const Art = preload("res://scripts/art/art.gd")
const Combat = preload("res://scripts/combat/combat.gd")
const Player = preload("res://scripts/actors/player.gd")
const Bot = preload("res://scripts/actors/bot.gd")
const Enemy = preload("res://scripts/actors/enemy.gd")
const Boss = preload("res://scripts/actors/boss.gd")
const Breakable = preload("res://scripts/world/breakable.gd")

const N = 64
const CITY = Vector2(24, 24)
const ARENA = Vector2(52, 52)

var player
var boss
var bots = []
var atmosphere
var ysort: Node2D
var tiles = []
var lamps = []
var npc_pos = Vector2.ZERO
var gate_pos = Vector2.ZERO
var gate_cd = 0.0

static func iso(t: Vector2) -> Vector2:
	return Vector2((t.x - t.y) * 32.0, (t.x + t.y) * 16.0)

static func to_tile(p: Vector2) -> Vector2:
	return Vector2(p.x / 64.0 + p.y / 32.0, p.y / 32.0 - p.x / 64.0)

func _ready():
	_build_tiles()
	for cj in range(0, N, 8):
		for ci in range(0, N, 8):
			var chunk = Node2D.new()
			chunk.z_index = -10
			chunk.draw.connect(_draw_chunk.bind(chunk, ci, cj))
			add_child(chunk)
	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	add_child(ysort)
	var fx = CanvasLayer.new()
	fx.layer = 2
	fx.follow_viewport_enabled = true
	add_child(fx)
	Feel.fx_layer = fx
	_build_city()
	_spawn()

func _build_tiles():
	var grass = Color("4f7a4a")
	var ash = Color("6a5f66")
	var stone = Color("8a7f78")
	var road = Color("a58560")
	var scorched = Color("5a3a36")
	for j in N:
		for i in N:
			var p = Vector2(i, j)
			var base = grass
			if p.distance_to(CITY) < 9.0:
				base = stone
			elif p.x > 34 or p.y > 34:
				base = ash
			if absf(p.x - p.y) < 1.5 and p.x > 28 and p.x < 48:
				base = road
			if p.distance_to(ARENA) < 7.0:
				base = scorched
			tiles.append(Art.tile(base, randi() % 3))

func _draw_chunk(chunk: Node2D, ci: int, cj: int):
	for j in range(cj, cj + 8):
		for i in range(ci, ci + 8):
			chunk.draw_texture(tiles[j * N + i], iso(Vector2(i, j)) - Vector2(32, 16))

func _build_city():
	var list = [
		[Vector2(19, 19), "c9a074", "9c4a3c"], [Vector2(25, 17), "b8aa98", "46628a"],
		[Vector2(31, 19), "b98c6a", "5c7a46"], [Vector2(17, 26), "a89c8c", "7a4a7a"],
		[Vector2(19, 31), "c4b090", "a8643a"], [Vector2(28, 31), "9c8a80", "5a4a62"],
	]
	for b in list:
		_building(iso(b[0]), Color(b[1]), Color(b[2]))
	# Buyuk Koz
	var ember = iso(CITY)
	var core = Sprite2D.new()
	core.texture = Art.prop("crystal")
	core.modulate = Color(2.2, 0.9, 0.4)
	core.scale = Vector2(2.5, 2.5)
	core.position = ember + Vector2(0, -30)
	ysort.add_child(core)
	_lamp(ember + Vector2(0, -40), 420.0, 1.3, true)
	for t in [Vector2(21, 23), Vector2(27, 21), Vector2(23, 28), Vector2(31, 27), Vector2(30, 30), Vector2(35, 35), Vector2(41, 41)]:
		_lamp(iso(t) + Vector2(0, -36), 170.0, 1.0, false)
		var post = ColorRect.new()
		post.color = Color("33262a")
		post.size = Vector2(4, 36)
		post.position = Vector2(-2, -36)
		var holder = Node2D.new()
		holder.position = iso(t)
		holder.add_child(post)
		ysort.add_child(holder)
	npc_pos = iso(Vector2(26, 23))
	_sign(npc_pos, "! Gorevli", Color("ffe25a"))
	gate_pos = iso(Vector2(46, 22))
	_building(gate_pos + Vector2(0, -40), Color("4a4652"), Color("24222c"))
	_sign(gate_pos + Vector2(0, 20), "Cokuk Mahzen (kapali)", Color("c07bff"))

func _sign(pos: Vector2, text: String, color: Color):
	var holder = Node2D.new()
	holder.position = pos
	var label = Label.new()
	label.text = text
	label.modulate = color
	label.position = Vector2(-50, -62)
	holder.add_child(label)
	ysort.add_child(holder)

func _lamp(pos: Vector2, radius: float, energy: float, shadows: bool):
	var l = Art.light(Color("ffa24a"), radius, energy, shadows)
	l.position = pos
	l.set_meta("energy", energy)
	add_child(l)
	lamps.append(l)

func _building(pos: Vector2, wall: Color, roof: Color):
	var body = StaticBody2D.new()
	body.position = pos
	var s = Sprite2D.new()
	s.texture = Art.building(wall, roof)
	s.position = Vector2(0, -48)
	s.scale = Vector2(1.5, 1.5)
	s.position *= 1.5
	body.add_child(s)
	var diamond = PackedVector2Array([Vector2(0, -80), Vector2(94, -33), Vector2(0, 14), Vector2(-94, -33)])
	var col = CollisionPolygon2D.new()
	col.polygon = diamond
	body.add_child(col)
	var occ = LightOccluder2D.new()
	var poly = OccluderPolygon2D.new()
	poly.polygon = diamond
	occ.occluder = poly
	body.add_child(occ)
	ysort.add_child(body)

func _hero(kind_script, pos: Vector2, gear: Dictionary, props: Dictionary = {}):
	var a = kind_script.new()
	a.world = self
	a.position = pos
	a.gear = gear
	for key in props:
		a.set(key, props[key])
	ysort.add_child(a)
	return a

func _random_gear() -> Dictionary:
	var g = {}
	for s in ["helmet", "armor", "cape", "weapon", "mount"]:
		g[s] = DB.make_item(s, randi() % 3)
	return g

func _spawn():
	player = _hero(Player, iso(Vector2(26, 26)), Game.equipment)
	var cam = Camera2D.new()
	cam.zoom = Vector2(1.5, 1.5)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)
	cam.make_current()
	Feel.camera = cam
	var party = [["Ayla", "tank"], ["Deniz", "healer"], ["Baran", "dps"]]
	for i in party.size():
		bots.append(_hero(Bot, iso(Vector2(27 + i, 26)), _random_gear(),
			{"display_name": party[i][0], "role": party[i][1], "in_party": true, "leader": player, "slot": i}))
	var names = ["Ece", "Kaan", "Mira", "Tuna", "Selin"]
	for i in names.size():
		bots.append(_hero(Bot, random_city_point(), _random_gear(),
			{"display_name": names[i], "role": ["dps", "tank", "dps", "healer", "dps"][i]}))
	for i in 16:
		var t = Vector2(randf_range(37, 47), randf_range(26, 46))
		var e = Enemy.new()
		e.world = self
		e.position = iso(t)
		ysort.add_child(e)
	var kinds = ["barrel", "crate", "barrel", "crate", "bomb", "crystal"]
	var spots = [Vector2(29, 24), Vector2(30, 24), Vector2(22, 29), Vector2(33, 29)]
	for i in 26:
		spots.append(Vector2(randf_range(34, 50), randf_range(24, 48)))
	for i in spots.size():
		var b = Breakable.new()
		b.kind = kinds[i % kinds.size()]
		b.position = iso(spots[i])
		ysort.add_child(b)

func random_city_point() -> Vector2:
	var a = randf() * TAU
	return iso(CITY + Vector2(cos(a), sin(a)) * randf_range(2.5, 6.0))

func is_safe(p: Vector2) -> bool:
	return to_tile(p).distance_to(CITY) < 11.0

func clamp_to_map(p: Vector2) -> Vector2:
	return iso(to_tile(p).clamp(Vector2(1, 1), Vector2(N - 2, N - 2)))

func wind_vector() -> Vector2:
	return atmosphere.wind() if atmosphere else Vector2.ZERO

func is_raining() -> bool:
	return atmosphere != null and atmosphere.weather == "Yagmur"

func sight() -> float:
	return 0.7 if atmosphere and atmosphere.weather == "Sis" else 1.0

func night_power() -> float:
	return 1.15 if atmosphere and atmosphere.is_night() else 1.0

func night_luck() -> float:
	return 0.3 if atmosphere and atmosphere.is_night() else 0.0

func summon_boss():
	if is_instance_valid(boss) and boss.alive():
		return
	boss = Boss.new()
	boss.world = self
	boss.position = iso(ARENA)
	ysort.add_child(boss)
	Game.chat("sistem", "Dunya boss'u uyandi: Boynuzlu Korbeden!")
	Game.chat("klan", "Ayla: Herkes arenaya!")
	Sfx.play("boom")

func talk():
	if Combat.dist(player.global_position, npc_pos) < 90.0:
		Game.chat("genel", "Gorevli: Sis yaklasiyor, Kozcu. Surlarin otesine goz kulak ol.")
		Game.quest_event("talk")

func _process(delta):
	gate_cd -= delta
	if gate_cd <= 0.0 and Combat.dist(player.global_position, gate_pos) < 110.0:
		gate_cd = 15.0
		Game.chat("sistem", "Mahzen muhurlu. Zindan bir sonraki surumde acilacak.")
	if Combat.dist(player.global_position, npc_pos) < 60.0 and Game.quest_index == 0:
		talk()
	if atmosphere:
		var glow = atmosphere.darkness()
		for l in lamps:
			l.energy = l.get_meta("energy") * lerpf(0.15, 1.0, glow) * randf_range(0.96, 1.04)

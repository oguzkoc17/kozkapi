extends Node
# Gece-gunduz dongusu ve hava olaylari.

const DAY_SECONDS = 240.0
const WEATHERS = ["Acik", "Yagmur", "Sis", "Ruzgar", "Kul Firtinasi"]
const WEIGHTS = [45, 22, 15, 13, 5]
# saat, ortam rengi
const SKY = [[0.0, "36406e"], [5.0, "414a78"], [7.0, "e0a088"], [10.0, "fff6e8"],
	[16.0, "ffeed6"], [18.5, "e08a5c"], [20.5, "4a4a80"], [24.0, "36406e"]]

var world
var hour = 17.0
var weather = "Acik"
var weather_time = 30.0
var modulate: CanvasModulate
var particles: CPUParticles2D
var fog: ColorRect
var fog_mat: ShaderMaterial
var gust = 0.0
var boss_called = false

func _ready():
	modulate = CanvasModulate.new()
	add_child(modulate)
	var layer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	fog = ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = load("res://shaders/fog.gdshader")
	fog.material = fog_mat
	layer.add_child(fog)
	particles = CPUParticles2D.new()
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(900, 400)
	particles.position = Vector2(640, 200)
	particles.preprocess = 2.0
	layer.add_child(particles)
	set_weather("Acik")

func set_weather(next: String):
	weather = next
	weather_time = randf_range(35.0, 70.0)
	var p = particles
	p.spread = 8.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 3.0
	match next:
		"Yagmur":
			_particles(220, 0.9, Vector2(0.15, 1), 620.0, Color(0.6, 0.75, 1.0, 0.55))
			p.scale_amount_max = 2.0
		"Ruzgar":
			_particles(70, 2.5, Vector2(1, 0.2), 380.0, Color(0.8, 0.75, 0.65, 0.5))
		"Kul Firtinasi":
			_particles(260, 2.5, Vector2(1, 0.4), 300.0, Color(1.0, 0.45, 0.25, 0.75))
			world.summon_boss()
		"Sis":
			_particles(20, 5.0, Vector2(1, 0), 20.0, Color(0.8, 0.85, 0.9, 0.3))
		_:
			_particles(28, 5.0, Vector2(0.2, -1), 22.0, Color(1.0, 0.65, 0.25, 0.7))
	Game.chat("sistem", "Hava: " + next)

func _particles(amount: int, life: float, dir: Vector2, speed: float, color: Color):
	particles.amount = amount
	particles.lifetime = life
	particles.direction = dir
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = speed * 0.7
	particles.initial_velocity_max = speed
	particles.color = color

func next_weather():
	var i = (WEATHERS.find(weather) + 1) % WEATHERS.size()
	set_weather(WEATHERS[i])

func wind() -> Vector2:
	if weather == "Ruzgar" or weather == "Kul Firtinasi":
		return Vector2(1.0, 0.2) * (0.7 + 0.3 * sin(gust))
	return Vector2.ZERO

func is_night() -> bool:
	return hour >= 20.0 or hour < 6.0

func darkness() -> float:
	return 1.0 - clampf((modulate.color.get_luminance() - 0.3) / 0.65, 0.0, 1.0)

func sky_color() -> Color:
	for i in range(1, SKY.size()):
		if hour <= SKY[i][0]:
			var a = SKY[i - 1]
			var b = SKY[i]
			return Color(a[1]).lerp(Color(b[1]), (hour - a[0]) / (b[0] - a[0]))
	return Color(SKY[0][1])

func clock() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]

func _process(delta):
	hour = fmod(hour + delta * 24.0 / DAY_SECONDS, 24.0)
	gust += delta * 2.0
	weather_time -= delta
	if weather_time <= 0.0:
		var r = randi() % 100
		for i in WEATHERS.size():
			r -= WEIGHTS[i]
			if r < 0:
				set_weather(WEATHERS[i])
				break
	var c = sky_color()
	if weather == "Yagmur":
		c = c.darkened(0.2)
	elif weather == "Kul Firtinasi":
		c = c.lerp(Color("a8503c"), 0.5)
	modulate.color = modulate.color.lerp(c, minf(delta * 2.0, 1.0))
	var density = 0.75 if weather == "Sis" else (0.2 if is_night() else 0.0)
	var current = fog_mat.get_shader_parameter("density")
	if current == null:
		current = 0.0
	fog_mat.set_shader_parameter("density", move_toward(current, density, delta * 0.3))
	if is_night() and not boss_called and hour >= 22.0:
		boss_called = true
		world.summon_boss()
	if not is_night():
		boss_called = false

extends Node
# Vurus hissi: hit-stop, sarsinti, hasar sayilari, parcaciklar.

var camera: Camera2D
var fx_layer: CanvasLayer
var shake_amount = 0.0
var shake_enabled = true
var _stop_id = 0

func hit_stop(seconds: float):
	_stop_id += 1
	var id = _stop_id
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _stop_id:
		Engine.time_scale = 1.0

func shake(pixels: float):
	if shake_enabled:
		shake_amount = maxf(shake_amount, pixels)

func _process(delta):
	if is_instance_valid(camera):
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amount
		shake_amount = move_toward(shake_amount, 0.0, delta * 30.0)

func number(pos: Vector2, text: String, color: Color, size: int = 14):
	if not is_instance_valid(fx_layer):
		return
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.position = pos + Vector2(randf_range(-14, 6), -56)
	fx_layer.add_child(label)
	var t = label.create_tween()
	t.tween_property(label, "position:y", label.position.y - 28.0, 0.6).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	t.tween_callback(label.queue_free)

func burst(pos: Vector2, color: Color, amount: int = 8, speed: float = 90.0):
	if not is_instance_valid(fx_layer):
		return
	var p = CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.4
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	p.color = color
	fx_layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)

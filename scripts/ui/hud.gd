extends CanvasLayer

const TouchButton = preload("res://scripts/ui/touch_button.gd")
const Joystick = preload("res://scripts/ui/joystick.gd")
const Minimap = preload("res://scripts/ui/minimap.gd")
const InventoryPanel = preload("res://scripts/ui/inventory_panel.gd")

const CHANNEL_COLOR = {"genel": "ffffff", "klan": "7dff8a", "fisilti": "ff9ad5", "sistem": "ffe25a"}

var world
var atmosphere
var root: Control
var controls: Control
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var xp_bar: ProgressBar
var party_label: Label
var clock_label: Label
var quest_button: Button
var chat_box: PanelContainer
var chat_log: RichTextLabel
var chat_input: LineEdit
var channel: OptionButton
var inventory
var joystick
var minimap
var placed = []
var potion_buttons = {}

func _ready():
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	controls = Control.new()
	controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(controls)
	_status()
	_top_right()
	_controls()
	_chat()
	inventory = InventoryPanel.new()
	inventory.visible = false
	root.add_child(inventory)
	inventory.visibility_changed.connect(_on_inventory)
	get_viewport().size_changed.connect(_layout)
	_layout()

# Konum: kose orani (0..1) + piksel kaymasi
func _place(c: Control, anchor: Vector2, offset: Vector2):
	placed.append([c, anchor, offset])

func _layout():
	var v = root.get_viewport_rect().size
	for p in placed:
		p[0].position = v * p[1] + p[2]
	inventory.position = (v - Vector2(760, 440)) / 2.0

func _bar(y: float, color: Color, height: float) -> ProgressBar:
	var b = ProgressBar.new()
	b.size = Vector2(250, height)
	b.show_percentage = false
	var fill = StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	var back = StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	b.add_theme_stylebox_override("background", back)
	root.add_child(b)
	_place(b, Vector2.ZERO, Vector2(24, y))
	return b

func _label(anchor: Vector2, offset: Vector2, size: int = 13) -> Label:
	var l = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	root.add_child(l)
	_place(l, anchor, offset)
	return l

func _button(text: String, anchor: Vector2, offset: Vector2, size: Vector2, action: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	root.add_child(b)
	_place(b, anchor, offset)
	return b

func _status():
	hp_bar = _bar(18, Color("d9483e"), 20)
	mp_bar = _bar(42, Color("3e7ad9"), 16)
	xp_bar = _bar(62, Color("d9b23e"), 6)
	party_label = _label(Vector2.ZERO, Vector2(24, 74), 12)

func _top_right():
	minimap = Minimap.new()
	minimap.world = world
	minimap.size = Vector2(180, 130)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(minimap)
	_place(minimap, Vector2(1, 0), Vector2(-196, 14))
	clock_label = _label(Vector2(1, 0), Vector2(-196, 146))
	_button("Boss", Vector2(1, 0), Vector2(-262, 14), Vector2(56, 48), world.summon_boss)
	_button("Hava", Vector2(1, 0), Vector2(-262, 68), Vector2(56, 48), atmosphere.next_weather)
	_button("+3 saat", Vector2(1, 0), Vector2(-262, 122), Vector2(56, 48), func(): atmosphere.hour = fmod(atmosphere.hour + 3.0, 24.0))
	_button("Canta", Vector2(1, 0), Vector2(-328, 14), Vector2(60, 48), func(): inventory.visible = not inventory.visible)
	quest_button = _button("", Vector2(1, 0), Vector2(-276, 180), Vector2(260, 52), _track_quest)

func _track_quest():
	var q = Game.current_quest()
	if not q.is_empty():
		world.player.auto_target = world.iso(q["tile"])
		world.talk()

func _touch(text: String, offset: Vector2, d: float, color: Color, anchor: Vector2 = Vector2(1, 1)):
	var b = TouchButton.new()
	b.text = text
	b.size = Vector2(d, d)
	b.color = color
	controls.add_child(b)
	_place(b, anchor, offset)
	return b

func _controls():
	var p = world.player
	joystick = Joystick.new()
	joystick.player = p
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls.add_child(joystick)
	var atk = _touch("SALDIR", Vector2(-160, -160), 128, Color("c9533a"))
	atk.hold_repeat = true
	atk.fired.connect(func(_a): p.attack())
	var spots = [Vector2(-270, -112), Vector2(-250, -214), Vector2(-146, -262)]
	var names = ["Koz Oku", "Halka", "Cagri"]
	for i in 3:
		var b = _touch(names[i], spots[i], 88, Color("7a4ab0"))
		b.fired.connect(func(aim): p.cast(i, aim))
		b.cooldown_fn = func(): return p.cooldowns[i] / p.SKILLS[i]["cd"]
	var dash = _touch("DASH", Vector2(-372, -100), 80, Color("3a8a9a"))
	dash.pressed_down.connect(p.dash)
	dash.cooldown_fn = func(): return p.dash_cd / 1.5
	var mount = _touch("BINEK", Vector2(-92, -340), 68, Color("7a6a3a"))
	mount.fired.connect(func(_a): p.toggle_mount())
	var kinds = ["hp", "mp"]
	for i in 2:
		var kind = kinds[i]
		var b = _touch("", Vector2(-76 + i * 84, -84), 68, Color("a83a4a") if kind == "hp" else Color("3a5aa8"), Vector2(0.5, 1))
		b.fired.connect(func(_a): p.drink(kind))
		potion_buttons[kind] = b

func _chat():
	_button("Sohbet", Vector2(0, 0), Vector2(24, 168), Vector2(90, 44), func(): chat_box.visible = not chat_box.visible)
	chat_box = PanelContainer.new()
	chat_box.size = Vector2(420, 150)
	chat_box.self_modulate = Color(1, 1, 1, 0.75)
	root.add_child(chat_box)
	_place(chat_box, Vector2.ZERO, Vector2(24, 216))
	var box = VBoxContainer.new()
	chat_box.add_child(box)
	chat_log = RichTextLabel.new()
	chat_log.bbcode_enabled = true
	chat_log.scroll_following = true
	chat_log.custom_minimum_size = Vector2(400, 84)
	chat_log.add_theme_font_size_override("normal_font_size", 11)
	box.add_child(chat_log)
	var row = HBoxContainer.new()
	box.add_child(row)
	channel = OptionButton.new()
	for c in ["genel", "klan", "fisilti"]:
		channel.add_item(c)
	row.add_child(channel)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Mesaj yaz..."
	chat_input.max_length = 120
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.text_submitted.connect(_send)
	row.add_child(chat_input)
	for m in Game.history:
		_on_chat(m[0], m[1])
	Game.chat_added.connect(_on_chat)

func _send(text: String):
	if text.strip_edges() == "":
		return
	var ch = channel.get_item_text(channel.selected)
	# kullanici metni BBCode olarak yorumlanmasin
	Game.chat(ch, "Sen: " + text.replace("[", "[lb]"))
	chat_input.clear()
	chat_input.release_focus()

func _on_chat(ch: String, text: String):
	chat_log.append_text("[color=#%s][%s] %s[/color]\n" % [CHANNEL_COLOR.get(ch, "ffffff"), ch, text])

func _on_inventory():
	controls.visible = not inventory.visible
	if inventory.visible:
		joystick.release()

func _process(_delta):
	var p = world.player
	hp_bar.max_value = p.max_hp
	hp_bar.value = p.hp
	mp_bar.max_value = p.max_mp
	mp_bar.value = p.mp
	xp_bar.max_value = Game.level * 200
	xp_bar.value = Game.xp
	var lines = "Sv %d  |  Klan: Koz Bekcileri\n" % Game.level
	for b in world.bots:
		if b.in_party:
			lines += "%s (%s)  %d%%\n" % [b.display_name, b.role, int(100.0 * b.hp / b.max_hp)]
	party_label.text = lines
	var boss_text = ""
	if is_instance_valid(world.boss) and world.boss.alive():
		boss_text = "\nBOSS %d%%" % ceili(100.0 * world.boss.hp / world.boss.max_hp)
	clock_label.text = "%s  %s%s" % [atmosphere.clock(), atmosphere.weather, boss_text]
	var q = Game.current_quest()
	quest_button.text = "Tum gorevler tamam" if q.is_empty() else "%s  %d/%d\nDokun: hedefe yuru" % [q["title"], Game.quest_progress, q["need"]]
	for kind in potion_buttons:
		potion_buttons[kind].text = "%s x%d" % ["Can" if kind == "hp" else "Mana", Game.potions[kind]]

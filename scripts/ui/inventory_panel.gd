extends PanelContainer
# Canta + ekipman karsilastirma.

const DB = preload("res://scripts/core/db.gd")

var selected = -1
var grid: GridContainer
var compare: RichTextLabel

func _ready():
	custom_minimum_size = Vector2(760, 440)
	var root = HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	add_child(root)
	grid = GridContainer.new()
	grid.columns = 5
	root.add_child(grid)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	compare = RichTextLabel.new()
	compare.bbcode_enabled = true
	compare.size_flags_vertical = Control.SIZE_EXPAND_FILL
	compare.custom_minimum_size = Vector2(300, 300)
	right.add_child(compare)
	var row = HBoxContainer.new()
	right.add_child(row)
	for pair in [["Kusan", _equip], ["Sat", _sell], ["Kapat", hide]]:
		var b = Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(96, 56)
		b.pressed.connect(pair[1])
		row.add_child(b)
	Game.changed.connect(refresh)
	visibility_changed.connect(refresh)

func _equip():
	Game.equip(selected)

func _sell():
	Game.sell(selected)
	selected = -1
	refresh()

func _select(i: int):
	selected = i
	_show_compare()

func refresh():
	if not visible:
		return
	for c in grid.get_children():
		c.queue_free()
	for i in Game.BAG_SIZE:
		var b = Button.new()
		b.custom_minimum_size = Vector2(72, 60)
		if i < Game.bag.size():
			var item = Game.bag[i]
			b.text = DB.SLOT_NAME[item["slot"]]
			b.add_theme_color_override("font_color", DB.RARITY_COLOR[item["rarity"]])
			b.pressed.connect(_select.bind(i))
		else:
			b.disabled = true
		grid.add_child(b)
	_show_compare()

func _describe(item: Dictionary) -> String:
	return "[color=#%s]%s[/color]" % [DB.RARITY_COLOR[item["rarity"]].to_html(false), item["name"]]

func _show_compare():
	if selected < 0 or selected >= Game.bag.size():
		compare.text = "Altin: %d\n\nKarsilastirmak icin bir esyaya dokun." % Game.gold
		return
	var item = Game.bag[selected]
	var old = Game.equipment[item["slot"]]
	var text = "Kusanilan: %s\nSecilen: %s\n\n" % [_describe(old), _describe(item)]
	for pair in [["atk", "Saldiri"], ["def", "Savunma"], ["speed", "Binek hizi"]]:
		var a = old.get(pair[0], 0)
		var b = item.get(pair[0], 0)
		var diff = b - a
		var mark = ""
		if diff > 0:
			mark = "[color=#6fd36f]▲ %s[/color]" % str(snappedf(diff, 0.01))
		elif diff < 0:
			mark = "[color=#ff6a5a]▼ %s[/color]" % str(snappedf(-diff, 0.01))
		text += "%s: %s → %s  %s\n" % [pair[1], str(a), str(b), mark]
	compare.text = text

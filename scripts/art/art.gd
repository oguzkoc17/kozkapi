extends RefCounted
# Gecici piksel sanat + otomatik normal map. Gercek cizimler gelince yalniz bu dosya degisir:
# her doku CanvasTexture(diffuse, normal) olarak dondurulur.

static var cache: Dictionary = {}

static func canvas(img: Image, strength: float = 2.0) -> CanvasTexture:
	var tex = CanvasTexture.new()
	tex.diffuse_texture = ImageTexture.create_from_image(img)
	tex.normal_texture = ImageTexture.create_from_image(normal_from(img, strength))
	return tex

static func _height(img: Image, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return 0.0
	var c = img.get_pixel(x, y)
	return c.a * (0.7 + 0.3 * c.get_luminance())

static func normal_from(img: Image, strength: float) -> Image:
	var out = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var dx = _height(img, x + 2, y) - _height(img, x - 2, y)
			var dy = _height(img, x, y + 2) - _height(img, x, y - 2)
			var n = Vector3(-dx * strength, dy * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, img.get_pixel(x, y).a))
	return out

static func _rect(img: Image, ox: int, x: int, y: int, w: int, h: int, c: Color):
	img.fill_rect(Rect2i(ox + x, y, w, h), c)

# Paper-doll katmani: 4 poz (yatay serit), her poz 64x64. view: 0=G 1=GD 2=D 3=KD 4=K
static func layer(kind: String, view: int, tint: Color) -> CanvasTexture:
	var key = "%s_%d_%s" % [kind, view, tint.to_html()]
	if cache.has(key):
		return cache[key]
	var img = Image.create(256, 64, false, Image.FORMAT_RGBA8)
	var side = [0, 1, 3, 1, 0][view]
	var w = 18 - side * 2
	var x0 = 32 - w / 2 + side
	var dark = tint.darkened(0.35)
	var skin = Color("e0ac7e")
	for f in 4:
		var o = f * 64
		var step = [0, 3, 0, -3][f]
		match kind:
			"body":
				_rect(img, o, 26 + step, 47, 5, 12 - absi(step) / 2, Color("4a3a32"))
				_rect(img, o, 33 - step, 47, 5, 12 - absi(step) / 2, Color("3b2e29"))
				_rect(img, o, x0, 31, w, 17, Color("7a5648"))
				_rect(img, o, x0 - 3, 33, 3, 12, skin)
				_rect(img, o, x0 + w, 33, 3, 12, skin.darkened(0.2))
				_rect(img, o, 24, 16, 16, 15, skin)
				if view <= 2:
					_rect(img, o, 29 + side * 3, 23, 2, 3, Color("2a1c1c"))
					if view < 2:
						_rect(img, o, 35 + side * 2, 23, 2, 3, Color("2a1c1c"))
				_rect(img, o, 24, 14, 16, 6 if view < 3 else 15, Color("6b3a24"))
			"armor":
				_rect(img, o, x0, 31, w, 14, tint)
				_rect(img, o, x0 - 3, 30, 6, 6, tint.lightened(0.2))
				_rect(img, o, x0 + w - 3, 30, 6, 6, dark)
				_rect(img, o, x0, 43, w, 3, Color("d9a441"))
				_rect(img, o, 26 + step, 55, 5, 4, dark)
				_rect(img, o, 33 - step, 55, 5, 4, dark)
			"helmet":
				_rect(img, o, 23, 12, 18, 8, tint)
				_rect(img, o, 25, 9, 14, 3, tint.lightened(0.25))
				_rect(img, o, 23, 20, 3, 8, dark)
				_rect(img, o, 38, 20, 3, 8, dark)
				if view >= 3:
					_rect(img, o, 23, 20, 18, 8, dark)
				_rect(img, o, 31, 5, 3, 5, Color("ff6a3d"))
			"cape":
				var sway = [0, 2, 4, 2][f]
				var back = view >= 3
				var cw = 20 if back or view == 0 else 14
				for row in 24:
					var shift = (sway * row) / 24 - side * 3
					_rect(img, o, 32 - cw / 2 + shift - row / 10, 30 + row, cw + row / 5, 1, Color("8c2f39").lerp(tint, 0.4).darkened(row / 70.0))
			"weapon":
				# pivot (32,32): kabza merkezde, namlu saga
				_rect(img, o, 28, 31, 6, 3, Color("6b4a2f"))
				_rect(img, o, 34, 28, 3, 9, Color("d9a441"))
				_rect(img, o, 37, 30, 22, 5, tint.lightened(0.45))
				_rect(img, o, 37, 33, 22, 2, tint)
			"mount":
				_rect(img, o, 16, 38, 32, 13, tint.darkened(0.2))
				_rect(img, o, 40 + side * 2, 28, 13, 14, tint)
				_rect(img, o, 42 + side * 2, 24, 3, 5, dark)
				_rect(img, o, 50 + side * 2, 24, 3, 5, dark)
				_rect(img, o, 49 + side * 2, 33, 2, 2, Color("ffcf4a"))
				_rect(img, o, 9, 35 + absi(step), 9, 5, dark)
				_rect(img, o, 18 + step, 50, 5, 11, dark)
				_rect(img, o, 40 - step, 50, 5, 11, dark)
				_rect(img, o, 25 - step, 50, 5, 9, dark.darkened(0.2))
	var tex = canvas(img)
	cache[key] = tex
	return tex

static func monster(color: Color, size: int) -> CanvasTexture:
	var key = "mon_%s_%d" % [color.to_html(), size]
	if cache.has(key):
		return cache[key]
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c = Vector2(size * 0.5, size * 0.62)
	for y in size:
		for x in size:
			var d = Vector2((x - c.x) / (size * 0.36), (y - c.y) / (size * 0.30)).length()
			if d < 1.0:
				img.set_pixel(x, y, color.darkened(d * 0.5 + randf() * 0.08))
	var u = size / 16
	img.fill_rect(Rect2i(u * 4, u * 3, u, u * 4), Color("d8c8a8"))
	img.fill_rect(Rect2i(u * 11, u * 3, u, u * 4), Color("d8c8a8"))
	img.fill_rect(Rect2i(u * 5, u * 9, u * 2, u), Color("ffdd55"))
	img.fill_rect(Rect2i(u * 9, u * 9, u * 2, u), Color("ffdd55"))
	var tex = canvas(img, 3.0)
	cache[key] = tex
	return tex

static func tile(base: Color, variant: int) -> CanvasTexture:
	var key = "tile_%s_%d" % [base.to_html(), variant]
	if cache.has(key):
		return cache[key]
	var img = Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(key)
	for y in 32:
		for x in 64:
			if absf(x - 31.5) / 32.0 + absf(y - 15.5) / 16.0 <= 1.02:
				img.set_pixel(x, y, base.darkened(rng.randf() * 0.14))
	var tex = canvas(img, 0.8)
	cache[key] = tex
	return tex

# Izometrik blok bina: sol yuz, sag yuz, cati
static func building(wall: Color, roof: Color) -> CanvasTexture:
	var key = "bld_%s_%s" % [wall.to_html(), roof.to_html()]
	if cache.has(key):
		return cache[key]
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for x in 128:
		var edge = x / 2 if x < 64 else (127 - x) / 2
		var bottom = 95 + edge
		var top = bottom - 52
		var face = wall if x < 64 else wall.darkened(0.3)
		for y in range(top, bottom + 1):
			var brick = 0.12 if (y % 8 == 0) else 0.0
			img.set_pixel(x, y, face.darkened(brick))
		var roof_top = 43 - edge - 14
		for y in range(maxi(roof_top, 0), top):
			img.set_pixel(x, y, roof.darkened(0.2 if y % 6 == 0 else 0.0))
	for wx in [18, 40, 80, 102]:
		var wy = 66 + (wx / 2 if wx < 64 else (127 - wx) / 2)
		img.fill_rect(Rect2i(wx, wy, 8, 11), Color("ffcf6b"))
	var tex = canvas(img)
	cache[key] = tex
	return tex

static func prop(kind: String) -> CanvasTexture:
	if cache.has(kind):
		return cache[kind]
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	if kind == "barrel":
		img.fill_rect(Rect2i(8, 8, 16, 22), Color("9a6236"))
		img.fill_rect(Rect2i(7, 12, 18, 3), Color("4d4d58"))
		img.fill_rect(Rect2i(7, 23, 18, 3), Color("4d4d58"))
	elif kind == "bomb":
		img.fill_rect(Rect2i(8, 8, 16, 22), Color("a8392f"))
		img.fill_rect(Rect2i(7, 17, 18, 4), Color("2c2c34"))
	elif kind == "crate":
		img.fill_rect(Rect2i(6, 10, 20, 20), Color("b58a4e"))
		for i in 18:
			img.fill_rect(Rect2i(7 + i, 11 + i, 2, 2), Color("6e4f2c"))
	else:
		for i in 12:
			img.fill_rect(Rect2i(16 - i / 2, 4 + i * 2, i + 1, 2), Color("6fe0d0").darkened(i / 30.0))
	var tex = canvas(img)
	cache[kind] = tex
	return tex

static func light_texture() -> GradientTexture2D:
	var g = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t = GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

static func light(color: Color, radius: float, energy: float, shadows: bool = false) -> PointLight2D:
	var l = PointLight2D.new()
	l.texture = light_texture()
	l.color = color
	l.energy = energy
	l.texture_scale = radius / 128.0
	l.height = 40.0
	l.shadow_enabled = shadows
	return l

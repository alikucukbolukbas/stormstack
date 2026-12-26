extends RefCounted
## Yapı parçalarının çizimi. Hepsi kodla çizilir, resim dosyası yoktur.
## r: hücre, isik: 0 gündüz - 1 gece (pencereler yanar), t: zaman, tohum: çeşitlilik için sayı

const F = preload("res://oyun/firca.gd")
const DUVARLAR: Array[Color] = [Color("f6a35c"), Color("f2c14e"), Color("ef7f6b"), Color("6fc1b8"), Color("e8e0d0")]


static func ciz(c: CanvasItem, id: String, r: Rect2, isik: float = 0.0, t: float = 0.0, tohum: int = 0, eg: float = 0.0) -> void:
	var p: Vector2 = r.position
	var b: float = r.size.x / 74.0
	var k := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(p + Vector2(x, y) * b, Vector2(w, h) * b)
	match id:
		"oda": _oda(c, k, b, isik, t, tohum)
		"kolon": _kolon(c, k, b)
		"celik": _celik(c, k, b, p)
		"perde": _perde(c, k, b, p)
		"dukkan": _dukkan(c, k, b, p, isik, tohum)
		"bahce": _bahce(c, k, b, p, t, eg)
		"cati": _cati(c, b, p, tohum)
		"kaya": _kaya(c, b, p, tohum)
		"teras": _teras(c, k, b, p, isik, t)


## Gece ışık veren yüzeyler (hücre 74 birim sayılır).
static func isiklar(id: String, tohum: int) -> Array[Rect2]:
	match id:
		"oda":
			var sol: bool = absi(tohum * 7) % 3 != 0
			var r: Array[Rect2] = []
			if sol:
				r.append(Rect2(10, 20, 21, 26))
			if not sol or absi(tohum) % 2 == 0:
				r.append(Rect2(43, 20, 21, 26))
			return r
		"dukkan": return [Rect2(9, 34, 32, 29), Rect2(53, 35, 12, 24)]
		"teras": return [Rect2(6, 14, 62, 42)]
		"cati": return [Rect2(32, 43, 10, 10)]
	return []


static func _golgeli(c: CanvasItem, r: Rect2, renk: Color, b: float) -> void:
	c.draw_rect(r, renk)
	c.draw_rect(Rect2(r.position + Vector2(r.size.x - 9 * b, 0), Vector2(9 * b, r.size.y)), Color(0, 0, 0, 0.10))
	c.draw_rect(Rect2(r.position, Vector2(4 * b, r.size.y)), Color(1, 1, 1, 0.16))


static func _doseme(c: CanvasItem, k: Callable, renk: Color) -> void:
	c.draw_rect(k.call(0, 0, 74, 7), renk)
	c.draw_rect(k.call(0, 7, 74, 2.5), Color(0, 0, 0, 0.18))
	c.draw_rect(k.call(0, 0, 74, 2), Color(1, 1, 1, 0.3))


static func _pencere(c: CanvasItem, k: Callable, x: float, y: float, w: float, h: float, isik: float, yanik: bool) -> void:
	c.draw_rect(k.call(x - 2.5, y - 2.5, w + 5, h + 5), Color("fdfbf5"))
	var cam := Color("5d8fc4").lerp(Color("ffd873") if yanik else Color("26324f"), isik)
	c.draw_rect(k.call(x, y, w, h), cam)
	if isik < 0.5:
		c.draw_rect(k.call(x, y, w, h * 0.42), Color(1, 1, 1, 0.22 * (1.0 - isik)))
	c.draw_rect(k.call(x + w * 0.5 - 1, y, 2, h), Color("fdfbf5"))
	c.draw_rect(k.call(x - 4, y + h + 2, w + 8, 3.5), Color("d9d3c5"))


static func _oda(c: CanvasItem, k: Callable, b: float, isik: float, t: float, tohum: int) -> void:
	_golgeli(c, k.call(0, 0, 74, 74), DUVARLAR[absi(tohum) % 5], b)
	_doseme(c, k, Color("e9e3d6"))
	var sol: bool = absi(tohum * 7) % 3 != 0
	_pencere(c, k, 10, 20, 21, 26, isik, sol)
	_pencere(c, k, 43, 20, 21, 26, isik, not sol or absi(tohum) % 2 == 0)
	# Pencerede bir komşu
	var g: Rect2 = k.call(10 if sol else 43, 20, 21, 26)
	var kisi := g.position + Vector2(g.size.x * (0.3 + 0.12 * sin(t * 0.7 + tohum)), g.size.y)
	c.draw_circle(kisi + Vector2(0, -12 * b), 4.2 * b, Color("5a4038"), true, -1.0, true)
	c.draw_rect(Rect2(kisi + Vector2(-4.5, -8) * b, Vector2(9, 8) * b), [Color("e85d75"), Color("3f7cac"), Color("5c946e")][absi(tohum) % 3])
	# Balkon
	c.draw_rect(k.call(6, 56, 62, 3), Color("55607a"))
	for i in 9:
		c.draw_rect(k.call(7 + i * 7.3, 58, 2, 13), Color("55607a"))
	c.draw_rect(k.call(4, 70, 66, 4), Color("d9d3c5"))


static func _kolon(c: CanvasItem, k: Callable, b: float) -> void:
	c.draw_rect(k.call(4, 6, 66, 64), Color(0.10, 0.13, 0.22, 0.45))
	for x: float in [6.0, 52.0]:
		_golgeli(c, k.call(x, 6, 16, 64), Color("b7c0cf"), b)
		c.draw_rect(k.call(x - 3, 9, 22, 5), Color("98a3b6"))
		c.draw_rect(k.call(x - 3, 60, 22, 5), Color("98a3b6"))
	c.draw_rect(k.call(0, 65, 74, 9), Color("a7b1c2"))
	_doseme(c, k, Color("ccd4e0"))


static func _celik(c: CanvasItem, k: Callable, b: float, p: Vector2) -> void:
	c.draw_rect(k.call(4, 6, 66, 64), Color(0.10, 0.13, 0.22, 0.45))
	var r := Color("f0703c")
	c.draw_line(p + Vector2(10, 10) * b, p + Vector2(64, 66) * b, r.darkened(0.25), 6 * b, true)
	c.draw_line(p + Vector2(64, 10) * b, p + Vector2(10, 66) * b, r.darkened(0.12), 6 * b, true)
	for x: float in [2.0, 61.0]:
		_golgeli(c, k.call(x, 4, 11, 68), r, b)
	c.draw_rect(k.call(0, 0, 74, 10), r)
	c.draw_rect(k.call(0, 0, 74, 2.5), Color(1, 1, 1, 0.35))
	c.draw_rect(k.call(0, 65, 74, 9), r.darkened(0.15))
	c.draw_circle(p + Vector2(37, 38) * b, 9 * b, r.darkened(0.3), true, -1.0, true)
	for q: Vector2 in [Vector2(7, 5), Vector2(67, 5), Vector2(7, 69), Vector2(67, 69), Vector2(37, 38)]:
		c.draw_circle(p + q * b, 2.4 * b, Color("ffd9c2"), true, -1.0, true)


static func _perde(c: CanvasItem, k: Callable, b: float, p: Vector2) -> void:
	_golgeli(c, k.call(0, 0, 74, 74), Color("7f97c9"), b)
	c.draw_rect(k.call(0, 24, 74, 1.6), Color(0, 0, 0, 0.14))
	c.draw_rect(k.call(0, 49, 74, 1.6), Color(0, 0, 0, 0.14))
	c.draw_rect(k.call(36.5, 7, 1.6, 67), Color(0, 0, 0, 0.14))
	for x: float in [11.0, 63.0]:
		for y: float in [17.0, 37.0, 62.0]:
			c.draw_circle(p + Vector2(x, y) * b, 2.3 * b, Color(0.12, 0.17, 0.32, 0.5), true, -1.0, true)
	# Kalkan
	var n := PackedVector2Array()
	for q: Vector2 in [Vector2(37, 18), Vector2(53, 24), Vector2(52, 41), Vector2(37, 56), Vector2(22, 41), Vector2(21, 24)]:
		n.append(p + q * b)
	c.draw_colored_polygon(n, Color("e9f0ff"))
	var ic := PackedVector2Array()
	for q: Vector2 in n:
		ic.append(q.lerp(p + Vector2(37, 36) * b, 0.24))
	c.draw_colored_polygon(ic, Color("4a74e0"))
	_doseme(c, k, Color("a9bbe2"))


static func _dukkan(c: CanvasItem, k: Callable, b: float, p: Vector2, isik: float, tohum: int) -> void:
	_golgeli(c, k.call(0, 0, 74, 74), Color("f4ead8"), b)
	var cam := Color("7fb6d9").lerp(Color("ffdd86"), isik)
	c.draw_rect(k.call(6, 32, 38, 34), Color("4b3b47"))
	c.draw_rect(k.call(9, 34, 32, 29), cam)
	c.draw_rect(k.call(50, 32, 18, 42), Color("4b3b47"))
	c.draw_rect(k.call(53, 35, 12, 24), cam)
	for i in 3:
		c.draw_circle(p + Vector2(15 + i * 10, 59) * b, 4.2 * b, [Color("e8743b"), Color("6bbf59"), Color("d94f70")][(i + absi(tohum)) % 3], true, -1.0, true)
	var ana: Color = [Color("ee4b5e"), Color("2f9e8f"), Color("7a5bd0")][absi(tohum) % 3]
	for i in 7:
		var renk: Color = ana if i % 2 == 0 else Color("fffaf0")
		c.draw_rect(k.call(2 + i * 10, 13, 10, 12), renk)
		c.draw_circle(p + Vector2(7 + i * 10, 25) * b, 5 * b, renk, true, -1.0, true)
	_doseme(c, k, ana.darkened(0.25))


static func _bahce(c: CanvasItem, k: Callable, b: float, p: Vector2, t: float, eg: float) -> void:
	c.draw_rect(k.call(0, 0, 74, 74), Color(0.55, 0.85, 0.78, 0.20))
	for x: float in [0.0, 70.0]:
		c.draw_rect(k.call(x, 0, 4, 74), Color("e4ece6"))
	for i in 3:
		var x: float = [17.0, 38.0, 58.0][i]
		var y: float = [33.0, 23.0, 36.0][i]
		var tepe := Vector2(x + sin(t * 1.6 + i) * 1.5 + eg * 9.0, y)
		c.draw_line(p + Vector2(x, 62) * b, p + tepe * b, Color("8a5a3c"), 4 * b, true)
		var ye: Color = [Color("3fae6a"), Color("2f9459"), Color("62c46f")][i]
		c.draw_circle(p + (tepe + Vector2(0, 5)) * b, 13 * b, ye.darkened(0.12), true, -1.0, true)
		c.draw_circle(p + tepe * b, 11.5 * b, ye, true, -1.0, true)
		c.draw_circle(p + (tepe + Vector2(-3, -4)) * b, 4 * b, ye.lightened(0.25), true, -1.0, true)
	c.draw_rect(k.call(3, 58, 68, 16), Color("b5714a"))
	c.draw_rect(k.call(3, 56, 68, 6), Color("4aa860"))
	for i in 6:
		c.draw_circle(p + Vector2(9 + i * 11.3, 57) * b, 2.6 * b, [Color("ffd84d"), Color("ff7f9f"), Color.WHITE][i % 3], true, -1.0, true)
	_doseme(c, k, Color("dfe9e2"))


static func _teras(c: CanvasItem, k: Callable, b: float, p: Vector2, isik: float, t: float) -> void:
	_golgeli(c, k.call(0, 0, 74, 74), Color("6a5494"), b)
	var cam := Color("8fc7ea").lerp(Color("ffc868"), isik)
	c.draw_rect(k.call(6, 14, 62, 42), cam)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(12, 14) * b, p + Vector2(28, 14) * b, p + Vector2(14, 56) * b, p + Vector2(6, 56) * b, p + Vector2(6, 32) * b]), Color(1, 1, 1, 0.22))
	for x: float in [25.0, 46.0]:
		c.draw_rect(k.call(x, 14, 2.5, 42), Color("4a3a70"))
	# Avize ve koltuk
	c.draw_line(p + Vector2(56, 14) * b, p + Vector2(56, 24) * b, Color("4a3a70"), 1.6 * b)
	c.draw_circle(p + Vector2(56, 26 + sin(t) * 0.5) * b, 4 * b, Color("fff1b8"), true, -1.0, true)
	c.draw_rect(k.call(30, 45, 14, 11), Color("d8547a"))
	c.draw_rect(k.call(0, 56, 74, 4), Color("f3d27a"))
	c.draw_rect(k.call(3, 60, 68, 12), Color(0.75, 0.9, 1.0, 0.35))
	c.draw_rect(k.call(0, 71, 74, 3), Color("4a3a70"))
	_doseme(c, k, Color("f3d27a"))


static func _cati(c: CanvasItem, b: float, p: Vector2, tohum: int) -> void:
	var ana: Color = [Color("cf5240"), Color("b8453f"), Color("d8703f")][absi(tohum) % 3]
	c.draw_colored_polygon(_cokgen(p, b, [10, 74, 10, 44, 37, 22, 64, 44, 64, 74]), Color("efe3cd"))
	c.draw_colored_polygon(_cokgen(p, b, [37, 22, 64, 44, 64, 74, 37, 74]), Color(0, 0, 0, 0.07))
	c.draw_rect(Rect2(p + Vector2(52, 14) * b, Vector2(9, 24) * b), Color("9a6a54"))
	c.draw_rect(Rect2(p + Vector2(50, 12) * b, Vector2(13, 5) * b), Color("7d5342"))
	c.draw_colored_polygon(_cokgen(p, b, [37, 8, 76, 44, 69, 52, 37, 23, 5, 52, -2, 44]), ana)
	c.draw_colored_polygon(_cokgen(p, b, [37, 8, -2, 44, 1.5, 47.5, 37, 14]), ana.lightened(0.22))
	c.draw_circle(p + Vector2(37, 48) * b, 9.5 * b, Color("fdfbf5"), true, -1.0, true)
	c.draw_circle(p + Vector2(37, 48) * b, 7 * b, Color("5d8fc4"), true, -1.0, true)
	c.draw_line(p + Vector2(30, 48) * b, p + Vector2(44, 48) * b, Color("fdfbf5"), 1.6 * b)
	c.draw_line(p + Vector2(37, 41) * b, p + Vector2(37, 55) * b, Color("fdfbf5"), 1.6 * b)
	c.draw_rect(Rect2(p + Vector2(8, 68) * b, Vector2(58, 6) * b), Color("d9cdb6"))


static func _cokgen(p: Vector2, b: float, n: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(0, n.size(), 2):
		r.append(p + Vector2(n[i], n[i + 1]) * b)
	return r


static func _kaya(c: CanvasItem, b: float, p: Vector2, _tohum: int) -> void:
	c.draw_colored_polygon(_cokgen(p, b, [0, 74, 1, 30, 9, 4, 30, 0, 74, 0, 74, 74]), Color("767c88"))
	c.draw_colored_polygon(_cokgen(p, b, [9, 4, 30, 0, 74, 0, 70, 13, 44, 19, 18, 15]), Color("a4aab5"))
	c.draw_colored_polygon(_cokgen(p, b, [18, 15, 44, 19, 38, 48, 14, 44]), Color("8d939f"))
	c.draw_colored_polygon(_cokgen(p, b, [44, 19, 70, 13, 74, 0, 74, 74, 52, 74, 38, 48]), Color("626874"))
	c.draw_colored_polygon(_cokgen(p, b, [14, 44, 38, 48, 52, 74, 0, 74, 1, 52]), Color("6c727e"))
	c.draw_line(p + Vector2(24, 26) * b, p + Vector2(31, 38) * b, Color(0, 0, 0, 0.25), 1.6 * b, true)
	c.draw_line(p + Vector2(56, 34) * b, p + Vector2(62, 56) * b, Color(0, 0, 0, 0.25), 1.6 * b, true)
	c.draw_circle(p + Vector2(10, 71) * b, 5 * b, Color("5f9a55"), true, -1.0, true)
	c.draw_circle(p + Vector2(18, 73) * b, 4 * b, Color("4d8548"), true, -1.0, true)

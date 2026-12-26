extends RefCounted
## Şehir silueti, sokak ve ağaçlar. Gökyüzü golge/gok.gdshader içindedir.


static func _gecis(c: CanvasItem, r: Rect2, ust: Color, alt: Color) -> void:
	var e: Vector2 = r.end
	c.draw_polygon(PackedVector2Array([r.position, Vector2(e.x, r.position.y), e, Vector2(r.position.x, e.y)]),
		PackedColorArray([ust, ust, alt, alt]))


## bolge: 0 sahil, 1 vadi, 2 fay, 3 karlı doruk, 4 metropol (klasik mod da bunu kullanır)
static func manzara(c: CanvasItem, bolge: int, boyut: Vector2, zemin: float, gece: float, ton: Color, simsek: float, t: float) -> void:
	var z: float = zemin
	var k := func(gunduz: String, koyu: float) -> Color:
		return Color(gunduz).lerp(ton.lerp(Color.BLACK, koyu), gece).lerp(Color("aab6d8"), simsek * 0.22)
	match bolge:
		0:
			_tepe(c, boyut, z - 150, 60, 0.006, 1.0, k.call("9fc3d6", 0.15), z)
			_gecis(c, Rect2(-30, z - 150, boyut.x + 60, 150), k.call("4fa9d8", 0.30), k.call("2f7fb8", 0.55))
			for i in 26:
				var y: float = z - 142 + (i * 37) % 128
				var x: float = fposmod(i * 131.0 + t * (6.0 + i % 5), boyut.x + 80.0) - 40.0
				c.draw_rect(Rect2(x, y, 14.0 + (y - z + 150) * 0.18, 2), Color(1, 1, 1, 0.32 - gece * 0.2))
			for i in 2:
				var m := Vector2(fposmod(150.0 + i * 420.0 + t * 5.0, boyut.x + 100.0) - 50.0, z - 118 + i * 26 + sin(t + i) * 2.0)
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -34), m + Vector2(20, -5), m + Vector2(0, -5)]), k.call("ffffff", 0.0))
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(-3, -28), m + Vector2(-15, -5), m + Vector2(-3, -5)]), k.call("f2d9c4", 0.1))
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(-20, -2), m + Vector2(24, -2), m + Vector2(16, 7), m + Vector2(-13, 7)]), k.call("b5533c", 0.4))
			# Deniz feneri
			var f := Vector2(boyut.x - 74, z - 34)
			c.draw_circle(f + Vector2(4, 44), 72, k.call("6d8a5a", 0.6), true, -1.0, true)
			c.draw_colored_polygon(PackedVector2Array([f + Vector2(-15, 0), f + Vector2(15, 0), f + Vector2(10, -118), f + Vector2(-10, -118)]), k.call("fbf5ea", 0.1))
			for i in 3:
				c.draw_rect(Rect2(f + Vector2(-14 + i * 1.6, -30 - i * 34), Vector2(28 - i * 3.2, 15)), k.call("d5503f", 0.35))
			c.draw_rect(Rect2(f + Vector2(-13, -124), Vector2(26, 7)), k.call("3c4358", 0.7))
			c.draw_circle(f + Vector2(0, -134), 9, Color("ffe9a8"), true, -1.0, true)
			c.draw_colored_polygon(PackedVector2Array([f + Vector2(-12, -143), f + Vector2(12, -143), f + Vector2(0, -158)]), k.call("d5503f", 0.35))
			if gece > 0.1:
				var yon := Vector2.from_angle(PI + sin(t * 0.5) * 0.5)
				c.draw_polygon(PackedVector2Array([f + Vector2(0, -134), f + Vector2(0, -134) + yon.rotated(0.09) * 760, f + Vector2(0, -134) + yon.rotated(-0.09) * 760]),
					PackedColorArray([Color(1, 0.93, 0.65, 0.40 * gece), Color(1, 0.93, 0.65, 0.0), Color(1, 0.93, 0.65, 0.0)]))
			_evler(c, boyut, z, gece, k, 3)
			_gecis(c, Rect2(-30, z - 14, boyut.x + 60, 14), k.call("ecd9a8", 0.55), k.call("dcc48c", 0.6))
		1:
			_tepe(c, boyut, z - 215, 75, 0.0075, 0.4, k.call("a9c9b0", 0.12), z)
			_tepe(c, boyut, z - 150, 58, 0.0095, 2.3, k.call("7fb283", 0.32), z)
			_tepe(c, boyut, z - 92, 34, 0.0120, 4.0, k.call("5c9a63", 0.50), z)
			var n := PackedVector2Array()
			for i in 13:
				var u: float = i / 12.0
				n.append(Vector2(boyut.x * 0.62 + sin(u * 5.0) * 70.0 * (1.0 - u) - 60.0 * u - (5.0 + 70.0 * u * u), z - 100 + u * 100))
			for i in range(12, -1, -1):
				var u: float = i / 12.0
				n.append(Vector2(boyut.x * 0.62 + sin(u * 5.0) * 70.0 * (1.0 - u) - 60.0 * u + (5.0 + 70.0 * u * u), z - 100 + u * 100))
			c.draw_colored_polygon(n, k.call("7cc4e0", 0.15))
			for i in 9:
				var x: float = fposmod(i * 97.0 + 23.0, boyut.x)
				if absf(x - boyut.x * 0.55) > 70.0:
					cam(c, Vector2(x, z - 14 - (i * 23) % 50), 0.62 + (i % 3) * 0.12, k.call("3f7d4d", 0.55), false)
			_evler(c, boyut, z, gece, k, 2)
		2:
			_masa(c, boyut, z, 285, 5, k.call("e0b394", 0.12))
			_masa(c, boyut, z, 205, 17, k.call("cc8a62", 0.35))
			_tepe(c, boyut, z - 58, 22, 0.014, 1.0, k.call("b36a44", 0.55), z)
			for i in 5:
				var n := PackedVector2Array()
				var q := Vector2(60.0 + i * boyut.x / 5.0, z - 56)
				for j in 6:
					n.append(q)
					q += Vector2(((i * 7 + j * 13) % 27) - 13, 11)
				c.draw_polyline(n, k.call("6e3a26", 0.8), 3.0, true)
		3:
			_dag(c, boyut, z, 420, 7, k.call("b4c9de", 0.10), k.call("f3f8ff", 0.0))
			_dag(c, boyut, z, 290, 23, k.call("86a3c2", 0.35), k.call("e9f1fb", 0.05))
			_tepe(c, boyut, z - 66, 30, 0.010, 2.0, k.call("e6eff9", 0.10), z)
			for i in 11:
				cam(c, Vector2(fposmod(i * 83.0 + 11.0, boyut.x), z - 6 - (i * 29) % 44), 0.6 + (i % 3) * 0.15, k.call("3f6b66", 0.6), true)
			_evler(c, boyut, z, gece, k, 1)
		_:
			_metropol(c, boyut, zemin, gece, ton, simsek)


static func _tepe(c: CanvasItem, boyut: Vector2, y: float, genlik: float, frek: float, faz: float, renk: Color, alt: float) -> void:
	var n := PackedVector2Array()
	for i in 41:
		var x: float = -40.0 + i * (boyut.x + 80.0) / 40.0
		n.append(Vector2(x, y - sin(x * frek + faz) * genlik - sin(x * frek * 2.3 + faz * 2.0) * genlik * 0.3))
		n[i].y = minf(n[i].y, alt)
	n.append(Vector2(boyut.x + 40, alt + 2))
	n.append(Vector2(-40, alt + 2))
	c.draw_colored_polygon(n, renk)


static func _masa(c: CanvasItem, boyut: Vector2, z: float, yuk: float, tohum: int, renk: Color) -> void:
	var x: float = -90.0
	var i: int = tohum
	while x < boyut.x + 30.0:
		i += 1
		var w: float = 110.0 + (i * 47) % 110
		var h: float = yuk * (0.45 + ((i * 31) % 55) / 100.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, z), Vector2(x + 20, z - h), Vector2(x + w - 20, z - h - 8), Vector2(x + w, z)]), renk)
		for j in 3:
			c.draw_rect(Rect2(x + 18, z - h + 18 + j * h * 0.22, w - 36, 5), Color(0, 0, 0, 0.08))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.62, z), Vector2(x + w * 0.66, z - h - 5), Vector2(x + w - 20, z - h - 8), Vector2(x + w, z)]), Color(0, 0, 0, 0.10))
		x += w - 24


static func _dag(c: CanvasItem, boyut: Vector2, z: float, yuk: float, tohum: int, renk: Color, kar: Color) -> void:
	var x: float = -150.0
	var i: int = tohum
	while x < boyut.x + 60.0:
		i += 1
		var w: float = 250.0 + (i * 53) % 130
		var h: float = yuk * (0.55 + ((i * 37) % 45) / 100.0)
		var t := Vector2(x + w * (0.42 + (i % 3) * 0.08), z - h)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, z), t, Vector2(x + w, z)]), renk)
		c.draw_colored_polygon(PackedVector2Array([t, Vector2(x + w, z), Vector2(t.x + w * 0.05, z)]), Color(0, 0, 0, 0.10))
		var s1: Vector2 = t.lerp(Vector2(x, z), 0.33)
		var s2: Vector2 = t.lerp(Vector2(x + w, z), 0.33)
		c.draw_colored_polygon(PackedVector2Array([t, s2, s2.lerp(s1, 0.22) + Vector2(0, -16), s2.lerp(s1, 0.42) + Vector2(0, 16), s2.lerp(s1, 0.62) + Vector2(0, -12), s2.lerp(s1, 0.82) + Vector2(0, 13), s1]), kar)
		x += w * 0.52


static func cam(c: CanvasItem, k: Vector2, b: float, renk: Color, karli: bool) -> void:
	c.draw_rect(Rect2(k + Vector2(-3, -10) * b, Vector2(6, 11) * b), Color("5a4032").lerp(renk, 0.4))
	for i in 3:
		var y: float = -8.0 - i * 19.0
		var w: float = 24.0 - i * 6.0
		c.draw_colored_polygon(PackedVector2Array([k + Vector2(-w, y) * b, k + Vector2(w, y) * b, k + Vector2(0, y - 32) * b]), renk.lightened(i * 0.05))
		if karli:
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(-w * 0.45, y - 17.6) * b, k + Vector2(w * 0.45, y - 17.6) * b, k + Vector2(0, y - 32) * b]), Color("f3f8ff").lerp(renk, 0.25))


static func _evler(c: CanvasItem, boyut: Vector2, z: float, gece: float, k: Callable, sayi: int) -> void:
	for i in sayi:
		var x: float = [34.0, boyut.x - 190.0, 96.0][i]
		var w: float = 46.0 + (i * 13) % 20
		var h: float = 38.0 + (i * 17) % 18
		c.draw_rect(Rect2(x, z - 14 - h, w, h), k.call(["fbeedb", "f4d9bf", "e9e4da"][i], 0.45))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, z - 13 - h), Vector2(x + w + 6, z - 13 - h), Vector2(x + w * 0.5, z - 40 - h)]), k.call(["c9583f", "8a5a44", "b4693f"][i], 0.6))
		c.draw_rect(Rect2(x + w * 0.5 - 6, z - 6 - h, 12, 13), Color("6f93b8").lerp(Color("ffd27a"), gece))


static func _metropol(c: CanvasItem, boyut: Vector2, zemin: float, gece: float, ton: Color, simsek: float) -> void:
	var pus: Color = Color("f3dcc0").lerp(ton, gece)
	var k0: Color = Color("a9bdd3").lerp(ton.lerp(Color.BLACK, 0.18), gece).lerp(Color("aab6d8"), simsek * 0.25)
	var k1: Color = Color("8199b8").lerp(ton.lerp(Color.BLACK, 0.42), gece).lerp(Color("8f9cc4"), simsek * 0.25)
	var k2: Color = Color("5f7898").lerp(ton.lerp(Color.BLACK, 0.62), gece).lerp(Color("7482aa"), simsek * 0.25)
	_siluet(c, boyut, zemin, gece, 400.0, 11, k0, 0.35)
	_gecis(c, Rect2(-30, zemin - 330, boyut.x + 60, 330), Color(pus, 0.0), Color(pus, 0.75))
	_siluet(c, boyut, zemin, gece, 285.0, 29, k1, 0.7)
	_gecis(c, Rect2(-30, zemin - 230, boyut.x + 60, 230), Color(pus, 0.0), Color(pus, 0.6))
	_siluet(c, boyut, zemin, gece, 165.0, 47, k2, 1.0)
	_gecis(c, Rect2(-30, zemin - 120, boyut.x + 60, 120), Color(pus, 0.0), Color(pus, 0.45))


static func _siluet(c: CanvasItem, boyut: Vector2, zemin: float, gece: float, yuk: float, tohum: int, renk: Color, net: float) -> void:
	var x: float = -45.0
	var i: int = tohum
	while x < boyut.x + 30.0:
		i += 1
		var w: float = 44.0 + (i * 37) % 50
		var h: float = yuk * (0.45 + ((i * 53) % 55) / 100.0)
		var ust: float = zemin - h
		_gecis(c, Rect2(x, ust, w, h), renk.lightened(0.06), renk)
		c.draw_rect(Rect2(x + w * 0.62, ust, w * 0.38, h), Color(0, 0, 0, 0.10))
		match i % 5:
			0:
				c.draw_rect(Rect2(x + w * 0.5 - 1.5, ust - 34, 3, 34), renk)
				if gece > 0.3:
					c.draw_circle(Vector2(x + w * 0.5, ust - 34), 2.4, Color(1, 0.25, 0.2, gece))
			1: c.draw_rect(Rect2(x + 8, ust - 12, w * 0.4, 12), renk)
			2: c.draw_colored_polygon(PackedVector2Array([Vector2(x, ust + 1), Vector2(x + w, ust + 1), Vector2(x + w, ust - 18)]), renk)
		var yy: float = ust + 12
		while yy < zemin - 14:
			for j in int(w / 11):
				var z: int = (i * 7 + j * 5 + int(yy * 0.7)) % 7
				if z < 3:
					var ac: Color = Color(1, 1, 1, 0.13 * net).lerp(Color(1.0, 0.78 + z * 0.05, 0.42 + z * 0.14, (0.30 + 0.55 * net) if z < 2 else 0.05), gece)
					c.draw_rect(Rect2(x + 5 + j * 11, yy, 5, 7), ac)
			yy += 14
		x += w + 3


static func yer(c: CanvasItem, bolge: int, boyut: Vector2, zemin: float, gece: float, t: float, eg: float) -> void:
	var ox: float = boyut.x * 0.5
	for x: float in [-322.0, -262.0, 258.0, 324.0]:
		var m := Vector2(ox + x, zemin)
		if bolge == 3:
			cam(c, m, 1.25, Color("3f6b66").lerp(Color("18303a"), gece * 0.7), true)
		else:
			_agac(c, m, (1.0 if bolge != 2 else 0.62) + fmod(absf(x), 7.0) * 0.05, gece, t, eg, bolge)
	c.draw_rect(Rect2(-30, zemin, boyut.x + 60, 24), Color("2a3046"))
	_gecis(c, Rect2(-30, zemin, boyut.x + 60, 16), Color(["e3cf9c", "7fae5c", "c98b62", "f1f6fc", "b9b6ad"][bolge]).lerp(Color("4a5060"), gece * (0.75 if bolge != 3 else 0.5)), Color(["c9b27c", "5f8f45", "a96c48", "d3dfec", "98958c"][bolge]).lerp(Color("3a4050"), gece * 0.8))
	for i in int(boyut.x / 48.0) + 1 if bolge == 4 else 0:
		c.draw_rect(Rect2(i * 48, zemin, 2, 16), Color(0, 0, 0, 0.13))
	c.draw_rect(Rect2(-30, zemin, boyut.x + 60, 2), Color(1, 1, 1, 0.25))
	c.draw_rect(Rect2(-30, zemin + 16, boyut.x + 60, 5), Color(0, 0, 0, 0.35))
	_gecis(c, Rect2(-30, zemin + 21, boyut.x + 60, boyut.y - zemin + 30), Color("353d55").lerp(Color("1c2236"), gece), Color("171c2d"))


## Geniş ekranda alt panelin iki yanı: toprak katmanları, taşlar, borular ve bir fosil.
static func toprak(c: CanvasItem, bolge: int, boyut: Vector2, zemin: float, gece: float) -> void:
	var yari: float = boyut.x * 0.5
	if yari < 480.0:
		return
	var ust: Color = Color(["b8935a", "7a5a3c", "a5593a", "8b9bb0", "6d6478"][bolge]).lerp(Color("2a2c44"), 0.25 + gece * 0.45)
	var y0: float = zemin + 21.0
	for yan: float in [-1.0, 1.0]:
		var bas: float = yari + yan * 372.0
		var son: float = yari + yan * (yari + 30.0)
		for k in 4:
			var n := PackedVector2Array()
			for i in 17:
				var x: float = lerpf(bas, son, i / 16.0)
				n.append(Vector2(x, y0 + (0.0 if k == 0 else k * 78.0 + sin(x * 0.012 + k * 2.0) * 13.0 + sin(x * 0.031 + k) * 5.0)))
			n.append(Vector2(son, boyut.y + 30.0))
			n.append(Vector2(bas, boyut.y + 30.0))
			c.draw_colored_polygon(n, ust.darkened(k * 0.17))
		var i: int = 0
		var x: float = 404.0
		while x < yari:
			i += 1
			var m := Vector2(yari + yan * x, y0 + 34.0 + fposmod(i * 97.0 + yan * 31.0, 250.0))
			var r: float = 5.0 + (i * 7) % 9
			c.draw_circle(m, r, ust.lightened(0.20 if i % 2 == 0 else 0.08), true, -1.0, true)
			c.draw_circle(m + Vector2(r * 0.25, r * 0.3), r * 0.7, ust.darkened(0.08), true, -1.0, true)
			x += 31.0
		# Boru
		var boru: Color = Color("7f8aa0").lerp(Color("3c4460"), gece * 0.6)
		var by: float = y0 + 104.0
		c.draw_line(Vector2(bas + yan * 24.0, by), Vector2(son, by), boru.darkened(0.35), 20.0)
		c.draw_line(Vector2(bas + yan * 24.0, by - 2), Vector2(son, by - 2), boru, 14.0)
		c.draw_line(Vector2(bas + yan * 24.0, by - 5), Vector2(son, by - 5), boru.lightened(0.3), 3.0)
		for j in 5:
			var bx: float = bas + yan * (24.0 + j * 118.0)
			if absf(bx - yari) < yari + 20.0:
				c.draw_rect(Rect2(bx - 6, by - 14, 12, 27), boru.darkened(0.12))
	# Fosil
	if yari > 640.0:
		var f := Vector2(yari + 560.0, y0 + 196.0)
		var kemik: Color = Color("e9dfc6").lerp(Color("8c8fa6"), 0.2 + gece * 0.5)
		c.draw_line(f + Vector2(-62, 0), f + Vector2(48, 0), kemik, 5.0, true)
		for j in 6:
			c.draw_line(f + Vector2(-44 + j * 15, -17 + absf(j - 2.5) * 3), f + Vector2(-50 + j * 15, 17 - absf(j - 2.5) * 3), kemik, 4.0, true)
		c.draw_circle(f + Vector2(60, 0), 17, kemik, true, -1.0, true)
		c.draw_circle(f + Vector2(64, -4), 4, ust.darkened(0.45), true, -1.0, true)
		c.draw_colored_polygon(PackedVector2Array([f + Vector2(-60, 0), f + Vector2(-84, -14), f + Vector2(-84, 14)]), kemik)


static func _agac(c: CanvasItem, k: Vector2, b: float, gece: float, t: float, eg: float, bolge: int = 4) -> void:
	var egil: float = (sin(t * 0.9 + k.x) * 1.5 + eg * (13.0 + sin(t * 2.6 + k.x) * 6.0)) * b
	var govde: Color = Color("6b4a35").lerp(Color("2a2430"), gece * 0.7)
	c.draw_colored_polygon(PackedVector2Array([k + Vector2(-4, 0) * b, k + Vector2(4, 0) * b, k + Vector2(egil * 0.5 + 2, -34 * b), k + Vector2(egil * 0.5 - 2, -34 * b)]), govde)
	for i in 14:
		var a: float = i * 2.4
		var u: float = sqrt(i / 14.0) * 19.0 * b
		var m := k + Vector2(egil * (0.75 + 0.05 * (i % 4)) + cos(a) * u, -46 * b + sin(a) * u * 0.85)
		var ye: Color = Color("3d7a45" if bolge != 2 else "8a6a35").lerp(Color("79ad55" if bolge != 2 else "c9a052"), clampf(0.5 - sin(a) * u / 34.0, 0.0, 1.0))
		c.draw_circle(m, (10.0 - i * 0.2) * b, ye.lerp(Color("14282c"), gece * 0.72), true, -1.0, true)

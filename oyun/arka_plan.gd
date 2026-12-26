extends RefCounted
## Şehir silueti, sokak ve ağaçlar. Gökyüzü golge/gok.gdshader içindedir.


static func _gecis(c: CanvasItem, r: Rect2, ust: Color, alt: Color) -> void:
	var e: Vector2 = r.end
	c.draw_polygon(PackedVector2Array([r.position, Vector2(e.x, r.position.y), e, Vector2(r.position.x, e.y)]),
		PackedColorArray([ust, ust, alt, alt]))


static func sehir(c: CanvasItem, boyut: Vector2, zemin: float, gece: float, ton: Color, simsek: float) -> void:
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


static func yer(c: CanvasItem, boyut: Vector2, zemin: float, gece: float, t: float, eg: float) -> void:
	var ox: float = boyut.x * 0.5
	for x: float in [-322.0, -262.0, 258.0, 324.0]:
		_agac(c, Vector2(ox + x, zemin), 1.0 + fmod(absf(x), 7.0) * 0.05, gece, t, eg)
	_gecis(c, Rect2(-30, zemin, boyut.x + 60, 16), Color("b9b6ad").lerp(Color("4a5060"), gece), Color("98958c").lerp(Color("3a4050"), gece))
	for i in int(boyut.x / 48.0) + 1:
		c.draw_rect(Rect2(i * 48, zemin, 2, 16), Color(0, 0, 0, 0.13))
	c.draw_rect(Rect2(-30, zemin, boyut.x + 60, 2), Color(1, 1, 1, 0.25))
	c.draw_rect(Rect2(-30, zemin + 16, boyut.x + 60, 5), Color(0, 0, 0, 0.35))
	_gecis(c, Rect2(-30, zemin + 21, boyut.x + 60, boyut.y - zemin + 30), Color("353d55").lerp(Color("1c2236"), gece), Color("171c2d"))


static func _agac(c: CanvasItem, k: Vector2, b: float, gece: float, t: float, eg: float) -> void:
	var egil: float = (sin(t * 0.9 + k.x) * 1.5 + eg * (13.0 + sin(t * 2.6 + k.x) * 6.0)) * b
	var govde: Color = Color("6b4a35").lerp(Color("2a2430"), gece * 0.7)
	c.draw_colored_polygon(PackedVector2Array([k + Vector2(-4, 0) * b, k + Vector2(4, 0) * b, k + Vector2(egil * 0.5 + 2, -34 * b), k + Vector2(egil * 0.5 - 2, -34 * b)]), govde)
	for i in 14:
		var a: float = i * 2.4
		var u: float = sqrt(i / 14.0) * 19.0 * b
		var m := k + Vector2(egil * (0.75 + 0.05 * (i % 4)) + cos(a) * u, -46 * b + sin(a) * u * 0.85)
		var ye: Color = Color("3d7a45").lerp(Color("79ad55"), clampf(0.5 - sin(a) * u / 34.0, 0.0, 1.0))
		c.draw_circle(m, (10.0 - i * 0.2) * b, ye.lerp(Color("14282c"), gece * 0.72), true, -1.0, true)

extends RefCounted
## Bölüm haritası. Aşağıdan yukarı doğru beş bölge. Kaydırma ve dokunma oyun.gd içindedir.

const Dil = preload("res://oyun/dil.gd")
const F = preload("res://oyun/firca.gd")
const Parca = preload("res://oyun/parca_cizim.gd")
const Arka = preload("res://oyun/arka_plan.gd")
const Bolumler = preload("res://oyun/bolumler.gd")
const Ilerleme = preload("res://oyun/ilerleme.gd")

const ARA: float = 165.0
const BOLGE_ARASI: float = 230.0
const ZEMIN: Array = [
	[Color("f0dca6"), Color("e6cb8c")], [Color("93c572"), Color("6faa58")], [Color("dd9a68"), Color("c67d50")],
	[Color("eef5fc"), Color("cfdff0")], [Color("7f7aa6"), Color("5f5a8a")],
]


static func dunya_y(f: float) -> float:
	var i: int = floori(f)
	var y0: float = -(i * ARA + (i / Bolumler.BOLGE_BOYU) * BOLGE_ARASI)
	var y1: float = -((i + 1) * ARA + ((i + 1) / Bolumler.BOLGE_BOYU) * BOLGE_ARASI)
	return lerpf(y0, y1, f - i)


static func dunya_x(f: float) -> float:
	return sin(f * 1.12 + 0.3) * 178.0


static func ekran(o: Control, f: float) -> Vector2:
	return Vector2(o.size.x * 0.5 + dunya_x(f), dunya_y(f) - o.harita_y + o.size.y * 0.52)


static func _sinir(b: int) -> float:
	# b. bölgenin alt sınırı
	return dunya_y(b * Bolumler.BOLGE_BOYU) + 215.0


static func en_ust() -> float:
	return dunya_y(Bolumler.sayi() - 1)


static func bakilan_bolge(o: Control) -> int:
	for b in range(Bolumler.BOLGELER.size() - 1, -1, -1):
		if o.harita_y < _sinir(b):
			return b
	return 0


static func ciz(o: Control) -> void:
	var kay: float = -o.harita_y + o.size.y * 0.52
	var son: int = Bolumler.BOLGELER.size()
	for b in son:
		var alt: float = _sinir(b) + kay if b > 0 else o.size.y + 400.0
		var ust: float = _sinir(b + 1) + kay if b + 1 < son else -400.0
		if ust > o.size.y + 60.0 or alt < -60.0:
			continue
		_bolge(o, b, ust, alt, kay)
	_yol(o)
	for b in son:
		_tabela(o, b)
	for i in Bolumler.sayi():
		var m: Vector2 = ekran(o, i)
		if m.y > -90.0 and m.y < o.size.y + 90.0:
			_dugum(o, i, m)
	_isaret(o)
	_ust_cubuk(o)
	_alt_cubuk(o)


static func _bolge(o: Control, b: int, ust: float, alt: float, kay: float) -> void:
	var w: float = o.size.x
	o.draw_polygon(PackedVector2Array([Vector2(0, ust), Vector2(w, ust), Vector2(w, alt), Vector2(0, alt)]),
		PackedColorArray([ZEMIN[b][1], ZEMIN[b][1], ZEMIN[b][0], ZEMIN[b][0]]))
	# Bir sonraki bölgeye dalgalı geçiş
	if b + 1 < Bolumler.BOLGELER.size():
		var n := PackedVector2Array([Vector2(w, ust - 2), Vector2(0, ust - 2)])
		for i in 25:
			n.append(Vector2(i * w / 24.0, ust + 14.0 + sin(i * 0.9 + b * 2.0) * 13.0))
		o.draw_colored_polygon(n, ZEMIN[b + 1][0])
	var t: float = o.zaman
	if b == 0:
		# Deniz solda, kıyı kıvrımlı
		for tur in 3:
			var n := PackedVector2Array([Vector2(-5, alt), Vector2(-5, ust)])
			for i in 41:
				var y: float = lerpf(ust, alt, i / 40.0)
				var x: float = w * 0.5 - 215.0 + sin((y - kay) * 0.0062) * 62.0 - tur * 26.0 + sin((y - kay) * 0.03 + t * 1.2) * 4.0
				n.append(Vector2(maxf(x, 0.0), y))
			o.draw_colored_polygon(n, [Color("bfe6ee"), Color("6cc4e2"), Color("3f9fd2")][tur])
	elif b == 1:
		var n := PackedVector2Array()
		for yan in 2:
			for i in 41:
				var j: int = i if yan == 0 else 40 - i
				var y: float = lerpf(ust + 20.0, alt - 20.0, j / 40.0)
				n.append(Vector2(w * 0.5 + 40.0 + sin((y - kay) * 0.0045 + 2.0) * 270.0 + (-26.0 if yan == 0 else 26.0), y))
		o.draw_colored_polygon(n, Color("6cc4e2"))
	# Süsler: yola ve düğümlere yaklaşmadan serpiştirilir
	var sinir_alt: float = _sinir(b)
	var boy: float = sinir_alt - (_sinir(b + 1) if b + 1 < Bolumler.BOLGELER.size() else en_ust() - 700.0)
	for i in int(boy / 42.0):
		var y: float = sinir_alt - 40.0 - i * 42.0
		if y < _sinir(b + 1) + 60.0 and b + 1 < Bolumler.BOLGELER.size():
			break
		if y + kay < -90.0 or y + kay > o.size.y + 120.0:
			continue
		for j in ceili(w / 760.0):
			var x: float = fposmod(i * 263.0 + b * 71.0 + j * 727.0, w - 60.0) + 30.0
			if absf(x - w * 0.5 - _yol_x(y)) < 105.0 or (absf(y - dunya_y(b * Bolumler.BOLGE_BOYU) - 128.0) < 85.0 and absf(x - w * 0.5) < 290.0):
				continue
			_sus(o, b, i + j, Vector2(x, y + kay), t, w)


## Verilen dünya yüksekliğinde yolun x konumu.
static func _yol_x(y: float) -> float:
	var f: float = 0.0
	while f < Bolumler.sayi() - 1 and dunya_y(f) > y:
		f += 0.25
	return dunya_x(f)


static func _sus(o: Control, b: int, i: int, m: Vector2, t: float, w: float) -> void:
	o.draw_circle(m + Vector2(4, 2), 17.0, Color(0, 0, 0, 0.07), true, -1.0, true)
	match b:
		0:
			if m.x < w * 0.5 - 150.0:
				# Tekne
				var q: Vector2 = m + Vector2(-40.0, sin(t + i) * 3.0)
				o.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -36), q + Vector2(21, -4), q + Vector2(0, -4)]), Color.WHITE)
				o.draw_colored_polygon(PackedVector2Array([q + Vector2(-20, -1), q + Vector2(23, -1), q + Vector2(15, 9), q + Vector2(-12, 9)]), Color("c9583f"))
			elif i % 3 == 0:
				_ev(o, m, i, Color("c9583f"))
			else:
				# Palmiye
				o.draw_line(m, m + Vector2(6, -38), Color("9a7048"), 6.0, true)
				for k in 6:
					var a: float = -PI / 2.0 + (k - 2.5) * 0.62 + sin(t + i) * 0.04
					var u: Vector2 = m + Vector2(6, -38)
					o.draw_colored_polygon(PackedVector2Array([u, u + Vector2.from_angle(a - 0.22) * 17, u + Vector2.from_angle(a) * 33 + Vector2(0, 7), u + Vector2.from_angle(a + 0.22) * 15]), Color("4f9d57").lightened(k % 2 * 0.1))
		1:
			if i % 4 == 0:
				_ev(o, m, i, Color("8a5a44"))
			else:
				for q: Vector3 in [Vector3(-12, -14, 17), Vector3(12, -12, 16), Vector3(0, -27, 19)]:
					o.draw_circle(m + Vector2(q.x, q.y), q.z, Color("478a4e").lightened(q.z * 0.006 + i % 3 * 0.04), true, -1.0, true)
		2:
			if i % 3 == 0:
				o.draw_colored_polygon(PackedVector2Array([m + Vector2(-46, 0), m + Vector2(-32, -52), m + Vector2(28, -58), m + Vector2(46, 0)]), Color("a95c3a"))
				o.draw_colored_polygon(PackedVector2Array([m + Vector2(8, 0), m + Vector2(12, -56), m + Vector2(28, -58), m + Vector2(46, 0)]), Color("8f4a2e"))
				o.draw_rect(Rect2(m + Vector2(-30, -40), Vector2(60, 5)), Color("c67d50"))
			elif i % 3 == 1:
				o.draw_line(m, m + Vector2(0, -40), Color("5f9155"), 12.0, true)
				o.draw_polyline(PackedVector2Array([m + Vector2(0, -16), m + Vector2(15, -16), m + Vector2(15, -32)]), Color("5f9155"), 8.0, true)
				o.draw_polyline(PackedVector2Array([m + Vector2(0, -22), m + Vector2(-14, -22), m + Vector2(-14, -34)]), Color("5f9155"), 8.0, true)
			else:
				var n := PackedVector2Array()
				for k in 6:
					n.append(m + Vector2(-34 + k * 14, ((i * 5 + k * 11) % 23) - 11))
				o.draw_polyline(n, Color("8f4a2e"), 5.0, true)
		3:
			if i % 3 == 0:
				o.draw_colored_polygon(PackedVector2Array([m + Vector2(-58, 0), m + Vector2(-6, -84), m + Vector2(54, 0)]), Color("8ea9c6"))
				o.draw_colored_polygon(PackedVector2Array([m + Vector2(2, 0), m + Vector2(-6, -84), m + Vector2(54, 0)]), Color("7592b3"))
				o.draw_colored_polygon(PackedVector2Array([m + Vector2(-26, -52), m + Vector2(-6, -84), m + Vector2(17, -52), m + Vector2(5, -58), m + Vector2(-4, -44), m + Vector2(-14, -57)]), Color.WHITE)
			else:
				Arka.cam(o, m, 0.85 + (i % 3) * 0.12, Color("4b7f76"), true)
		4:
			var h: float = 50.0 + (i * 29) % 52
			var g: float = 34.0 + (i * 13) % 18
			var renk: Color = [Color("4a4674"), Color("5c78b0"), Color("8a6aa8")][i % 3]
			o.draw_rect(Rect2(m + Vector2(-g / 2, -h), Vector2(g, h)), renk)
			o.draw_rect(Rect2(m + Vector2(g * 0.18, -h), Vector2(g * 0.32, h)), Color(0, 0, 0, 0.14))
			for y in int(h / 13) - 1:
				for x in 3:
					if (i + y * 2 + x) % 3 != 0:
						o.draw_rect(Rect2(m + Vector2(-g / 2 + 5 + x * (g - 8) / 3.0, -h + 8 + y * 13), Vector2(6, 7)), Color("ffd98a"))


static func _ev(o: Control, m: Vector2, i: int, cati: Color) -> void:
	o.draw_rect(Rect2(m + Vector2(-20, -28), Vector2(40, 28)), Color("fbeedb"))
	o.draw_rect(Rect2(m + Vector2(6, -28), Vector2(14, 28)), Color(0, 0, 0, 0.06))
	o.draw_colored_polygon(PackedVector2Array([m + Vector2(-26, -26), m + Vector2(26, -26), m + Vector2(0, -50)]), cati.lightened(i % 2 * 0.1))
	o.draw_rect(Rect2(m + Vector2(-6, -17), Vector2(12, 17)), Color("6b4a3a"))


static func _yol(o: Control) -> void:
	var sira: int = Ilerleme.siradaki()
	var f: float = 0.0
	var son: float = Bolumler.sayi() - 1.0
	var gecti := PackedVector2Array()
	var hepsi := PackedVector2Array()
	while f <= son + 0.001:
		var m: Vector2 = ekran(o, f)
		if m.y > -200.0 and m.y < o.size.y + 200.0:
			hepsi.append(m)
			if f <= sira:
				gecti.append(m)
		f += 0.125
	if hepsi.size() > 1:
		o.draw_polyline(hepsi, Color(0.25, 0.2, 0.2, 0.22), 30.0, true)
		o.draw_polyline(hepsi, Color("fff8e8"), 22.0, true)
	if gecti.size() > 1:
		o.draw_polyline(gecti, F.SARI, 14.0, true)


static func _tabela(o: Control, b: int) -> void:
	var y: float = ekran(o, b * Bolumler.BOLGE_BOYU).y + 128.0
	if y < -60.0 or y > o.size.y + 60.0:
		return
	var acik: bool = Ilerleme.acik_mi(b * Bolumler.BOLGE_BOYU)
	var r := Rect2(o.size.x * 0.5 - 215, y - 42, 430, 84)
	var renk: Color = Bolumler.BOLGELER[b].renk if acik else Color("6a7186")
	F.kutu(o, r, renk, 24, 8, 4, Color(1, 1, 1, 0.75))
	F.yaz(o, Dil.c("%d. Bölge") % (b + 1), Rect2(r.position + Vector2(0, 8), Vector2(430, 26)), 20, Color(1, 1, 1, 0.8))
	F.yaz(o, Bolumler.BOLGELER[b].ad, Rect2(r.position + Vector2(66, 32), Vector2(298, 44)), 34, F.BEYAZ, 0, 800)
	if acik:
		F.olay_simgesi(o, Bolumler.BOLGELER[b].afet, 1, r.position + Vector2(40, 42), 17, Color(1, 1, 1, 0.9))
	else:
		F.kilit(o, r.position + Vector2(40, 42), 20, F.BEYAZ)


static func _dugum(o: Control, i: int, m: Vector2) -> void:
	var y: int = Ilerleme.yildiz[i]
	var acik: bool = Ilerleme.acik_mi(i)
	var sira: bool = i == Ilerleme.siradaki() and y == 0
	var buyuk: bool = Bolumler.buyuk_mu(i)
	var r: float = 50.0 if buyuk else 41.0
	var k: String = "b%d" % i
	if acik:
		o.tiklar.append([Rect2(m - Vector2(r + 8, r + 8), Vector2(r + 8, r + 14) * 2), k])
	if o.basili == k:
		r *= 0.93
	var renk: Color = Bolumler.BOLGELER[Bolumler.bolge(i)].renk
	if sira:
		var n: float = fmod(o.zaman * 0.8, 1.0)
		o.draw_arc(m, r + 6 + n * 30, 0, TAU, 48, Color(1, 1, 1, 0.8 * (1.0 - n)), 6.0, true)
		renk = Color("ef6a3a")
	elif not acik:
		renk = Color("8a91a5")
	o.draw_circle(m + Vector2(0, 7), r + 5, Color(0.1, 0.1, 0.2, 0.28), true, -1.0, true)
	if buyuk:
		# Büyük bölümün dişli çerçevesi
		for a in 10:
			o.draw_circle(m + Vector2.from_angle(a * TAU / 10.0) * (r + 3), 11, F.SARI if acik else Color("b4bacb"), true, -1.0, true)
	o.draw_circle(m, r + 5, Color.WHITE, true, -1.0, true)
	o.draw_circle(m, r, renk, true, -1.0, true)
	o.draw_circle(m + Vector2(0, -r * 0.42), r * 0.5, Color(1, 1, 1, 0.10), true, -1.0, true)
	if acik:
		if buyuk:
			F.olay_simgesi(o, Bolumler.olaylar(i).back().tur, 1, m + Vector2(0, -13), 17)
			F.yaz(o, Bolumler.no(i), Rect2(m + Vector2(-40, 4), Vector2(80, 32)), 27, F.BEYAZ, 0, 800)
		else:
			F.yaz(o, Bolumler.no(i), Rect2(m + Vector2(-40, -24), Vector2(80, 48)), 33, F.BEYAZ, 0, 800)
		for n in 3:
			F.yildiz(o, m + Vector2((n - 1) * 27, r + 10 - (3 if n == 1 else 0) + (4 if n == 1 else 0)), 14, y & (1 << n) != 0)
	else:
		F.kilit(o, m + Vector2(0, 2), 24, Color("dfe3ee"))


## Oyuncunun yeri: zıplayan küçük ev ve "Buradasın" etiketi.
static func _isaret(o: Control) -> void:
	var m: Vector2 = ekran(o, o.harita_isaret)
	var yan: float = 1.0 if m.x < o.size.x * 0.5 else -1.0
	var zip: float = absf(sin(o.zaman * 3.0)) * 9.0
	var i := Vector2(m.x, m.y - 74 - zip)
	o.draw_colored_polygon(PackedVector2Array([i + Vector2(-13, 26), i + Vector2(13, 26), i + Vector2(0, 42)]), Color("ef6a3a"))
	F.kutu(o, Rect2(i - Vector2(33, 33), Vector2(66, 62)), Color("ef6a3a"), 18, 5)
	F.kutu(o, Rect2(i - Vector2(28, 28), Vector2(56, 52)), Color("fff1dc"), 13)
	Parca.ciz(o, "oda", Rect2(i - Vector2(22, 25), Vector2(44, 44)), 0.0, o.zaman, 5)
	if absf(o.harita_isaret - roundf(o.harita_isaret)) < 0.02:
		var e := Rect2(i.x + (42 if yan > 0 else -42 - 168), i.y - 24, 168, 42)
		F.kutu(o, e, Color(0.11, 0.14, 0.24, 0.92), 21, 4)
		F.yaz(o, "Buradasın", e, 25, F.BEYAZ, 0, 800)


static func _ust_cubuk(o: Control) -> void:
	var u: float = o._ust()
	var x: float = o.size.x * 0.5
	o.draw_rect(Rect2(0, 0, o.size.x, 108 + u), Color(0.11, 0.14, 0.24, 0.94))
	var g := Rect2(x - 342, 24 + u, 60, 60)
	F.kutu(o, g, Color("33406b"), 20)
	var m: Vector2 = g.get_center()
	o.draw_polyline(PackedVector2Array([m + Vector2(7, -13), m + Vector2(-7, 0), m + Vector2(7, 13)]), F.BEYAZ, 6.0, true)
	o.tiklar.append([g.grow(8), "menu"])
	var b: int = bakilan_bolge(o)
	F.yaz(o, Bolumler.BOLGELER[b].ad, Rect2(x - 200, 16 + u, 400, 48), 36, F.BEYAZ, 0, 800)
	F.yaz(o, Dil.c("Bölge %d / %d") % [b + 1, Bolumler.BOLGELER.size()], Rect2(x - 200, 60 + u, 400, 30), 22, F.SOLUK)
	F.yildiz(o, Vector2(x + 236, 54 + u), 18, true)
	F.yaz(o, "%d/%d" % [Ilerleme.toplam(), Bolumler.sayi() * 3], Rect2(x + 258, 30 + u, 84, 48), 27, F.SARI, -1, 800)


static func _alt_cubuk(o: Control) -> void:
	var x: float = o.size.x * 0.5
	var y: float = o.size.y - 150.0
	o.draw_rect(Rect2(0, y, o.size.x, 150), Color(0.11, 0.14, 0.24, 0.94))
	var i: int = Ilerleme.siradaki()
	F.yaz(o, "Sıradaki bölüm" if Ilerleme.yildiz[i] == 0 else "Harita tamamlandı!", Rect2(x - 326, y + 22, 360, 30), 22, F.SOLUK, -1)
	F.yaz(o, "%s  %s" % [Bolumler.no(i), Dil.c(Bolumler.BOLUMLER[i].ad)], Rect2(x - 326, y + 52, 380, 46), 36, F.BEYAZ, -1, 800)
	o._dugme(Rect2(x + 84, y + 26, 258, 80), "Oyna", Color("ef6a3a"), "b%d" % i, true, 36)
	# Uzaklaşınca geri dönüş
	var uzak: float = dunya_y(o.harita_isaret) - o.harita_y
	if absf(uzak) > o.size.y * 0.42:
		var r := Rect2(x - 122, y - 84, 244, 60)
		F.kutu(o, r, Color("ef6a3a"), 30, 8)
		F.yaz(o, "Yerime dön", Rect2(r.position + Vector2(50, 0), Vector2(180, 60)), 27, F.BEYAZ, 0, 800)
		var k: float = signf(uzak)
		var q := r.position + Vector2(36, 30)
		o.draw_colored_polygon(PackedVector2Array([q + Vector2(-11, -6 * k), q + Vector2(11, -6 * k), q + Vector2(0, 11 * k)]), F.BEYAZ)
		o.tiklar.append([r, "yerime"])

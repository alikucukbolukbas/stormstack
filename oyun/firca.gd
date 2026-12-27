extends RefCounted
## Ortak çizim yardımcıları: yuvarlak kutu, yazı, simge.

const Dil = preload("res://oyun/dil.gd")
const YAZI_TIPI = preload("res://oyun/yazi/Baloo2.ttf")
const KOYU := Color("1b2236")
const BEYAZ := Color("f7f8fc")
const SOLUK := Color("a9b4cc")
const YESIL := Color("4fd08a")
const SARI := Color("ffc94d")
const KIRMIZI := Color("ff5a5f")
const MAVI := Color("5b8cff")

static var _kutular: Dictionary = {}
static var _yazilar: Dictionary = {}


static func yazi(kalinlik: int = 700) -> Font:
	if not _yazilar.has(kalinlik):
		var f := FontVariation.new()
		f.base_font = YAZI_TIPI
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): kalinlik}
		_yazilar[kalinlik] = f
	return _yazilar[kalinlik]


static func kutu(c: CanvasItem, r: Rect2, renk: Color, yaricap: float = 12.0, golge: float = 0.0, kenar: float = 0.0, kenar_renk := Color.WHITE) -> void:
	var k: Array = [renk, yaricap, golge, kenar, kenar_renk]
	if not _kutular.has(k):
		if _kutular.size() > 600:
			_kutular.clear()
		var s := StyleBoxFlat.new()
		s.bg_color = renk
		s.set_corner_radius_all(int(yaricap))
		s.corner_detail = 6
		if golge > 0.0:
			s.shadow_color = Color(0, 0, 0, 0.28 * renk.a)
			s.shadow_size = int(golge)
			s.shadow_offset = Vector2(0, golge * 0.5)
		if kenar > 0.0:
			s.set_border_width_all(int(kenar))
			s.border_color = kenar_renk
		_kutular[k] = s
	c.draw_style_box(_kutular[k], r)


## Yazıyı r içinde ortalar. hiza: -1 sol, 0 orta, 1 sağ.
static func yaz(c: CanvasItem, metin: String, r: Rect2, boy: int, renk := BEYAZ, hiza: int = 0, kalinlik: int = 700) -> void:
	metin = Dil.c(metin)
	var f: Font = yazi(kalinlik)
	var en: float = f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	if en > r.size.x and r.size.x > 0.0:
		boy = int(boy * r.size.x / en)
		en = r.size.x
	var x: float = r.position.x + (r.size.x - en) * (hiza + 1) * 0.5
	var y: float = r.position.y + r.size.y * 0.5 + (f.get_ascent(boy) - f.get_descent(boy)) * 0.5
	c.draw_string(f, Vector2(x, y), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


static func para(c: CanvasItem, m: Vector2, r: float) -> void:
	c.draw_circle(m + Vector2(0, r * 0.14), r, Color("c98a1b"), true, -1.0, true)
	c.draw_circle(m, r, SARI, true, -1.0, true)
	c.draw_circle(m, r * 0.68, Color("ffdf8a"), true, -1.0, true)
	yaz(c, "₺", Rect2(m - Vector2.ONE * r, Vector2.ONE * r * 2), int(r * 1.15), Color("a86c0c"), 0, 800)


static func olay_simgesi(c: CanvasItem, tur: String, yon: int, m: Vector2, r: float, renk := BEYAZ) -> void:
	match tur:
		"firtina":
			for i in 3:
				var y: float = m.y + (i - 1) * r * 0.55
				var u: float = r * [0.75, 1.0, 0.6][i]
				var bas := Vector2(m.x - yon * r, y)
				var uc := Vector2(m.x - yon * r + yon * u * 1.7, y)
				c.draw_line(bas, uc, renk, r * 0.17, true)
				c.draw_arc(uc + Vector2(0, -r * 0.2), r * 0.2, PI * 0.5 if yon > 0 else PI * 0.5, -PI * 0.7 if yon > 0 else PI * 1.7, 12, renk, r * 0.17, true)
		"deprem":
			var n := PackedVector2Array()
			for i in 8:
				n.append(m + Vector2(-r + i * r * 2 / 7.0, [0.0, -0.3, 0.4, -0.95, 0.95, -0.5, 0.3, 0.0][i] * r))
			c.draw_polyline(n, renk, r * 0.18, true)
		"sel":
			for i in 3:
				var n := PackedVector2Array()
				for j in 17:
					n.append(m + Vector2(-r + j * r / 8.0, (i - 1) * r * 0.6 + sin(j * PI / 4.0) * r * 0.17))
				c.draw_polyline(n, renk, r * 0.18, true)
		"kar":
			for i in 3:
				var y := Vector2.from_angle(i * PI / 3.0 + PI / 6.0) * r
				c.draw_line(m - y, m + y, renk, r * 0.16, true)
				for u: float in [-1.0, 1.0]:
					for k: float in [-0.7, 0.7]:
						c.draw_line(m + y * u * 0.55, m + y * u * 0.55 + (y * u).rotated(k) * 0.36, renk, r * 0.13, true)


static func yildiz(c: CanvasItem, m: Vector2, r: float, dolu: bool) -> void:
	var n := PackedVector2Array()
	for i in 10:
		n.append(m + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.48))
	c.draw_colored_polygon(n, SARI if dolu else Color(0.55, 0.6, 0.72, 0.55))
	n.append(n[0])
	c.draw_polyline(n, Color("c98a1b") if dolu else Color(0.35, 0.4, 0.52, 0.6), maxf(1.5, r * 0.12), true)


static func kilit(c: CanvasItem, m: Vector2, r: float, renk: Color) -> void:
	c.draw_arc(m + Vector2(0, -r * 0.25), r * 0.42, PI, TAU, 14, renk, r * 0.2, true)
	kutu(c, Rect2(m + Vector2(-r * 0.62, -r * 0.2), Vector2(r * 1.24, r * 0.95)), renk, r * 0.2)

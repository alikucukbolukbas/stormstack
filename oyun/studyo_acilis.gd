extends Control
## Oyun açılırken gösterilen "Simurg Studio" logosu.
## Altın halka çizilir, Simurg kuşu kanatlarını açar, tüyler saçılır, yazı harf harf belirir.
## Tıklama ya da bir tuş ile atlanır.
## Tilechemy'deki açılışın dikey ekrana uyarlanmış hali. Çizim 1280x720 alana göre yazılı,
## _draw içindeki dönüşüm onu ekranın ortasına taşır. Ses, telefonu bekletmesin diye hazır dosyadır.

signal bitti

const Dil = preload("res://oyun/dil.gd")
const F = preload("res://oyun/firca.gd")
const SES = preload("res://oyun/ses/simurg.wav")
const SURE := 6.0
const MERKEZ := Vector2(640, 280)
const ALTIN := Color("f2c14e")
const KIZIL := Color("c0392b")
const TURKUAZ := Color("1fb5a6")
const MOR := Color("6a1b4d")

var _t := 0.0
var _cikis := -1.0
var _korlar: Array = []
var _tuyler: Array = []
var _patladi := false
var _ses: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70:
		_korlar.append({"x": rng.randf(), "y": rng.randf_range(0, 1600), "hiz": rng.randf_range(18, 60),
				"faz": rng.randf() * TAU, "boy": rng.randf_range(1.5, 3.5)})
	_ses = AudioStreamPlayer.new()
	_ses.bus = "SFX"
	_ses.stream = SES
	add_child(_ses)
	_ses.play()


func _process(d: float) -> void:
	_t += d
	if not _patladi and _t >= 2.2:
		_patladi = true
		_tuy_patlat()
	for k in _korlar:
		k["y"] -= k["hiz"] * d
		if k["y"] < -10.0:
			k["y"] = size.y + 10.0
	for tu in _tuyler:
		tu["v"] += Vector2(0, 60) * d
		tu["v"] *= 1.0 - 1.2 * d
		tu["p"] += tu["v"] * d
		tu["r"] += tu["w"] * d
	if _cikis < 0.0 and _t >= SURE - 0.8:
		_cikis = _t
	if _cikis >= 0.0 and _t - _cikis >= 0.8:
		set_process(false)
		bitti.emit()
		queue_free()
		return
	queue_redraw()


func atla() -> void:
	if _cikis < 0.0:
		_cikis = _t
		create_tween().tween_property(_ses, "volume_db", -40.0, 0.7)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		atla()
		accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed:
		atla()
		get_viewport().set_input_as_handled()


# ================================================================ Çizim

static func _yumusak(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Hafif taşarak yerine oturan yumuşama (ease out back).
static func _geri_yay(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


func _draw() -> void:
	var ca := 1.0
	if _cikis >= 0.0:
		ca = 1.0 - clampf((_t - _cikis) / 0.8, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.025, minf(1.0, ca * 1.6)))
	if ca <= 0.0:
		return

	# korlar
	for k in _korlar:
		var a: float = (0.35 + 0.35 * sin(_t * 3.0 + k["faz"])) * _yumusak(0.0, 1.0, _t) * ca
		draw_circle(Vector2(k["x"] * size.x + sin(_t + k["faz"]) * 8.0, k["y"]), k["boy"], Color(1.0, 0.55, 0.15, a))

	# 1280x720 çizimini ekranın ortasına yerleştir
	var b: float = minf(1.2, size.x / 600.0)
	draw_set_transform(Vector2(size.x * 0.5 - 640.0 * b, size.y * 0.5 - 400.0 * b), 0.0, Vector2.ONE * b)

	# arka parıltı
	var parilti := _yumusak(0.8, 2.4, _t) * ca
	for i in 8:
		draw_circle(MERKEZ, 260.0 - i * 26.0, Color(0.95, 0.55, 0.2, 0.025 * parilti * (1 + i * 0.3)))

	# altın halka
	var halka := _yumusak(0.3, 1.5, _t)
	if halka > 0.0:
		var r := 205.0
		draw_arc(MERKEZ, r, -PI / 2.0, -PI / 2.0 + TAU * halka, 128, Color(ALTIN, 0.9 * ca), 3.0, true)
		draw_arc(MERKEZ, r - 12.0, PI / 2.0, PI / 2.0 - TAU * halka, 128, Color(ALTIN, 0.45 * ca), 1.5, true)
		for i in 12:
			if float(i) / 12.0 > halka:
				continue
			var aci := TAU * i / 12.0 - PI / 2.0 + _t * 0.15
			var p := MERKEZ + Vector2(cos(aci), sin(aci)) * (r - 6.0)
			var c: Color = [KIZIL, ALTIN, TURKUAZ][i % 3]
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), Color(c, ca))

	# Simurg
	var gorun := _yumusak(0.9, 1.6, _t)
	if gorun > 0.0:
		var acilma := _geri_yay((_t - 1.0) / 1.2)
		var nefes := sin(_t * 2.2) * _yumusak(2.4, 3.2, _t)
		var olcek := 0.7 + 0.3 * _geri_yay((_t - 0.9) / 1.3)
		_kus(MERKEZ + Vector2(0, -10), olcek, acilma, nefes, gorun * ca)

	# flaş
	var flas := 1.0 - clampf((_t - 2.2) / 0.5, 0.0, 1.0)
	if _t >= 2.2 and flas > 0.0:
		draw_circle(MERKEZ, 60.0 + 400.0 * (1.0 - flas), Color(1.0, 0.9, 0.6, 0.5 * flas * flas))
		draw_arc(MERKEZ, 40.0 + 520.0 * (1.0 - flas), 0, TAU, 96, Color(ALTIN, flas), 6.0 * flas + 1.0, true)

	# saçılan tüyler
	for tu in _tuyler:
		var omur := clampf((_t - 2.2) / tu["omur"], 0.0, 1.0)
		if omur < 1.0:
			var yon := Vector2(cos(tu["r"]), sin(tu["r"]))
			_tuy(tu["p"], yon, 22.0, 4.0, ALTIN, tu["renk"], (1.0 - omur) * ca)

	_yazi(ca)


func _kus(m: Vector2, s: float, acilma: float, nefes: float, alfa: float) -> void:
	# kuyruk: tavus tüyü gibi gözlü beş uzun tüy
	for i in 5:
		var x := (i - 2) * 1.0
		var son := m + Vector2(x * 46.0 + sin(_t * 1.6 + i) * 6.0 * nefes, 175.0 - absf(x) * 22.0) * s
		var kok := m + Vector2(x * 4.0, 48.0) * s
		var kontrol := m + Vector2(x * 10.0, 120.0) * s
		var onceki := kok
		for j in range(1, 13):
			var u := j / 12.0
			var p := kok.lerp(kontrol, u).lerp(kontrol.lerp(son, u), u)
			draw_line(onceki, p, Color(ALTIN.lerp(TURKUAZ, u), alfa), (7.0 - u * 4.5) * s, true)
			onceki = p
		draw_circle(son, 12.0 * s, Color(KIZIL, alfa))
		draw_circle(son, 8.5 * s, Color(TURKUAZ, alfa))
		draw_circle(son, 5.0 * s, Color(ALTIN, alfa))
		draw_circle(son, 2.2 * s, Color(0.08, 0.02, 0.1, alfa))

	# kanatlar: önce uzun uç tüyleri, üstüne kısa örtü tüyleri
	for yan in [-1.0, 1.0]:
		var omuz := m + Vector2(yan * 14.0, -14.0) * s
		for i in 9:
			var k := i / 8.0
			var aci := lerpf(deg_to_rad(95.0), deg_to_rad(lerpf(-78.0, 32.0, k) + nefes * 3.0), acilma)
			var yon := Vector2(cos(aci) * yan, sin(aci))
			var uzun := (165.0 - 10.0 * i) * s * (0.55 + 0.45 * clampf(acilma, 0.0, 1.2))
			_tuy(omuz, yon, uzun, 10.0 * s, ALTIN, KIZIL.lerp(TURKUAZ, k), alfa)
		for i in 6:
			var k := i / 5.0
			var aci := lerpf(deg_to_rad(95.0), deg_to_rad(lerpf(-60.0, 25.0, k) + nefes * 2.0), acilma)
			var yon := Vector2(cos(aci) * yan, sin(aci))
			_tuy(omuz, yon, (78.0 - 6.0 * i) * s, 9.0 * s, MOR, ALTIN, alfa)

	# gövde
	var govde := PackedVector2Array()
	var renkler := PackedColorArray()
	for i in 24:
		var a := TAU * i / 24.0
		var p := Vector2(sin(a) * 22.0, -cos(a) * 52.0)
		if p.y > 0:
			p.x *= 1.0 - p.y / 70.0
		govde.append(m + (p + Vector2(0, 6)) * s)
		renkler.append(Color(ALTIN.lerp(KIZIL, clampf((p.y + 52.0) / 104.0, 0.0, 1.0)), alfa))
	draw_polygon(govde, renkler)
	for i in 4:
		var y := -20.0 + i * 14.0
		draw_polyline(PackedVector2Array([m + Vector2(-10, y) * s, m + Vector2(0, y + 6) * s, m + Vector2(10, y) * s]), Color(MOR, alfa * 0.7), 2.0 * s, true)

	# baş ve tepelik
	var bas := m + Vector2(0, -56) * s
	for i in 3:
		var x := (i - 1) * 16.0
		var uc := bas + Vector2(x, -44.0 + absf(x) * 0.5 + nefes * 2.0) * s
		draw_line(bas + Vector2(0, -8) * s, uc, Color(ALTIN, alfa), 2.5 * s, true)
		draw_circle(uc, 5.5 * s, Color(TURKUAZ, alfa))
		draw_circle(uc, 2.5 * s, Color(ALTIN, alfa))
	draw_circle(bas, 15.0 * s, Color(ALTIN, alfa))
	draw_circle(bas + Vector2(0, 3) * s, 11.0 * s, Color(ALTIN.lightened(0.2), alfa))
	draw_colored_polygon(PackedVector2Array([bas + Vector2(-5, 6) * s, bas + Vector2(5, 6) * s, bas + Vector2(0, 16) * s]), Color(Color("e8702a"), alfa))
	var parla := 0.5 + 0.5 * sin(_t * 5.0)
	for x in [-6.0, 6.0]:
		draw_circle(bas + Vector2(x, -1) * s, 3.2 * s, Color(0.1, 0.02, 0.05, alfa))
		draw_circle(bas + Vector2(x + 1.0, -2) * s, 1.1 * s, Color(1, 1, 1, alfa * (0.6 + 0.4 * parla)))


## Sivri uçlu, kökten uca renk geçişli tek tüy.
func _tuy(kok: Vector2, yon: Vector2, uzun: float, gen: float, r1: Color, r2: Color, alfa: float) -> void:
	var dik := Vector2(-yon.y, yon.x)
	var p := PackedVector2Array([kok + dik * gen * 0.3, kok + yon * uzun * 0.55 + dik * gen, kok + yon * uzun,
			kok + yon * uzun * 0.55 - dik * gen, kok - dik * gen * 0.3])
	var c := PackedColorArray([Color(r1, alfa), Color(r1.lerp(r2, 0.5), alfa), Color(r2, alfa), Color(r1.lerp(r2, 0.6), alfa), Color(r1, alfa)])
	draw_polygon(p, c)
	draw_line(kok, kok + yon * uzun * 0.9, Color(r1.lightened(0.4), alfa * 0.6), maxf(1.0, gen * 0.15), true)


func _tuy_patlat() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 36:
		var a := rng.randf() * TAU
		var h := rng.randf_range(180, 520)
		_tuyler.append({"p": MERKEZ + Vector2(cos(a), sin(a)) * 30.0, "v": Vector2(cos(a), sin(a)) * h,
				"r": a, "w": rng.randf_range(-4, 4), "omur": rng.randf_range(1.2, 2.6),
				"renk": [KIZIL, TURKUAZ, ALTIN][i % 3]})


func _yazi(ca: float) -> void:
	var f := F.yazi(800)
	var ust := "SIMURG"
	var boy := 104
	var genislik := 0.0
	for i in ust.length():
		genislik += f.get_string_size(ust[i], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 10.0
	var x := 640.0 - (genislik - 10.0) / 2.0
	for i in ust.length():
		var ch := ust[i]
		var k := clampf((_t - (2.3 + i * 0.09)) / 0.35, 0.0, 1.0)
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		if k > 0.0:
			var y := 600.0 - 40.0 * (1.0 - _geri_yay(k))
			var parlak := 0.5 + 0.5 * sin(_t * 3.0 - i * 0.7)
			var renk := ALTIN.lerp(Color("fff4cf"), parlak * 0.6)
			draw_string_outline(f, Vector2(x, y + 6), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 14, Color(0.25, 0.02, 0.06, k * ca))
			draw_string(f, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Color(renk, k * ca))
		x += w + 10.0

	var alt_k := _yumusak(2.9, 3.6, _t)
	if alt_k > 0.0:
		var harfler := ["S", "T", "U", "D", "I", "O"]
		var bosluk := 8.0 + 16.0 * alt_k
		var top := 0.0
		for h in harfler:
			top += f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + bosluk
		var xx := 640.0 - (top - bosluk) / 2.0
		for h in harfler:
			draw_string(f, Vector2(xx, 662), h, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(TURKUAZ.lightened(0.45), alt_k * ca))
			xx += f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + bosluk
		draw_line(Vector2(640 - 170 * alt_k, 624), Vector2(632, 624), Color(ALTIN, 0.6 * alt_k * ca), 2.0)
		draw_line(Vector2(648, 624), Vector2(640 + 170 * alt_k, 624), Color(ALTIN, 0.6 * alt_k * ca), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(640, 618), Vector2(646, 624), Vector2(640, 630), Vector2(634, 624)]), Color(ALTIN, alt_k * ca))
	var sunar_k := _yumusak(3.8, 4.4, _t)
	if sunar_k > 0.0:
		draw_string(f, Vector2(0, 705), Dil.c("sunar"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(1, 1, 1, 0.55 * sunar_k * ca))

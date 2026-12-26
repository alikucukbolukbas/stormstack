extends Control
## Oyun dünyası: gökyüzü, bina, ışıklar, enkaz, toz, su ve yağmur.
## Kuralları bilmez, durumu oyun.gd'den okur. Arayüzün arkasında çizilir.

const Hesap = preload("res://oyun/hesap.gd")
const Durum = preload("res://oyun/durum.gd")
const Parca = preload("res://oyun/parca_cizim.gd")
const Ayar = preload("res://oyun/ayar.gd")
const Arka = preload("res://oyun/arka_plan.gd")

const H: float = 74.0
const ATLAS_H: int = 96
const ATLAS_SATIR: int = 10
const TON: Dictionary = {"firtina": Color("2b3654"), "deprem": Color("5a3438"), "sel": Color("2b4a56"), "kar": Color("43577a")}
const GOK: Array = [
	[Color("2f86d6"), Color("8fd0f0"), Color("fff0cf")], [Color("3f8fd0"), Color("a5d8e8"), Color("f3f3cf")], [Color("4a86c4"), Color("e8c9a4"), Color("f7b98a")],
	[Color("5b8fc6"), Color("b9d3ea"), Color("eef3fa")], [Color(0.20, 0.47, 0.80), Color(0.56, 0.77, 0.92), Color(1.0, 0.87, 0.70)],
]

var oyun: Control
var zaman: float = 0.0
var gece_o: float = 0.0      # 0 gündüz, 1 gece
var siddet: float = 0.0      # afetin gücü yavaşça yükselir
var su_o: float = 0.0
var kar_o: float = 0.0       # çatılarda biriken kar
var sarsinti: float = 0.0
var simsek: float = 0.0
var sallan: Dictionary = {}  # kırılmak üzere olan parça: Resource -> saniye

var _gok := ColorRect.new()
var _sehir := Node2D.new()
var _yildirim := Node2D.new()
var _bina := Node2D.new()
var _isik := Node2D.new()
var _enkaz := Node2D.new()
var _su := ColorRect.new()
var _yagmur := ColorRect.new()
var _kar := ColorRect.new()
var _on := Node2D.new()
var _atlas := SubViewport.new()
var _gurultu: ImageTexture
var _dumanlar: Array[ImageTexture] = []
var _hale: GradientTexture2D
var _tur: String = "firtina"
var _bulut_kayma: float = 0.0
var _yil_nokta: Array[PackedVector2Array] = []
var _yil_t: float = 0.0
var _gok_gurlemesi: float = -1.0

var kutleler: Array[Dictionary] = []  # bütün halde düşen parçalar
var kiriklar: Array[Dictionary] = []  # dokulu enkaz parçaları
var tozlar: Array[Dictionary] = []
var kivilcim: Array[Dictionary] = []
var yapraklar: Array[Dictionary] = []


func kur(o: Control) -> void:
	oyun = o
	show_behind_parent = true
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dokular()
	for k: ColorRect in [_gok, _su, _yagmur, _kar]:
		k.mouse_filter = MOUSE_FILTER_IGNORE
	for k: CanvasItem in [_gok, _sehir, _yildirim, _bina, _isik, _enkaz, _su, _yagmur, _kar, _on]:
		add_child(k)
	_golge(_gok, "gok")
	_golge(_su, "su")
	_golge(_yagmur, "yagmur")
	_golge(_kar, "kar")
	var ek := CanvasItemMaterial.new()
	ek.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_isik.material = ek
	_yildirim.material = ek
	_sehir.draw.connect(_sehir_ciz)
	_yildirim.draw.connect(_yildirim_ciz)
	_bina.draw.connect(_bina_ciz)
	_isik.draw.connect(_isik_ciz)
	_enkaz.draw.connect(_enkaz_ciz)
	_on.draw.connect(_on_ciz)


func _golge(k: ColorRect, ad: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://oyun/golge/%s.gdshader" % ad)
	m.set_shader_parameter("gurultu", _gurultu)
	k.material = m


func _dokular() -> void:
	var g := FastNoiseLite.new()
	g.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	g.frequency = 0.012
	g.fractal_octaves = 5
	_gurultu = ImageTexture.create_from_image(g.get_seamless_image(256, 256))
	# Yumuşak kenarlı, düzensiz toz bulutu dokuları
	for d in 4:
		g.seed = 10 + d
		g.frequency = 0.045
		var r := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var u: float = Vector2(x - 31.5, y - 31.5).length() / 31.5
				var n: float = g.get_noise_2d(x, y)
				var a: float = clampf((1.0 - u) * 1.5 + n * 0.9, 0.0, 1.0) * smoothstep(1.0, 0.7, u)
				var l: float = 0.84 + 0.16 * clampf((31.5 - y) / 40.0 + n, -1.0, 1.0)
				r.set_pixel(x, y, Color(l, l, l, a))
		_dumanlar.append(ImageTexture.create_from_image(r))
	_hale = GradientTexture2D.new()
	_hale.fill = GradientTexture2D.FILL_RADIAL
	_hale.fill_from = Vector2(0.5, 0.5)
	_hale.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.35, Color(1, 1, 1, 0.35))
	_hale.gradient = gr
	# Parçaların dokusu: yıkılınca enkaz bununla kaplanır
	_atlas.size = Vector2i(Durum.PARCALAR.size() * ATLAS_H, ATLAS_SATIR * ATLAS_H)
	_atlas.transparent_bg = true
	_atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_atlas)
	var c := Control.new()
	c.draw.connect(func() -> void:
		var ids: Array = Durum.PARCALAR.keys()
		for i in ids.size():
			for s in ATLAS_SATIR:
				Parca.ciz(c, ids[i], Rect2(i * ATLAS_H, s * ATLAS_H, ATLAS_H, ATLAS_H), 0.55, 0.0, s))
	_atlas.add_child(c)


# --- Yerleşim ---

func zemin() -> float:
	return size.y - 350.0


func hucre(s: int, kat: int) -> Rect2:
	return Rect2(size.x * 0.5 - 3 * H + s * H, zemin() - (kat + 1) * H, H, H)


## Parçanın sallanma ve düşme dahil ekrandaki yeri.
func kare(s: int, kat: int, p: Resource) -> Rect2:
	var r: Rect2 = hucre(s, kat)
	var o: Dictionary = oyun.durum.olay()
	if o.tur == "firtina":
		r.position.x += siddet * o.yon * kat * (1.2 + sin(zaman * 1.5 + kat * 0.22) * 0.8 + sin(zaman * 3.7) * 0.25)
	elif o.tur == "deprem":
		r.position.x += siddet * (sin(zaman * 13.0 + kat * 0.55) * (1.5 + kat * 0.75) + sin(zaman * 21.0) * 0.8)
		r.position.y += siddet * sin(zaman * 17.0 + s) * 0.8
	if sallan.has(p):
		var t: float = sallan[p]
		r.position += Vector2(sin(zaman * 38.0) * 1.8 * minf(t, 1.0), minf(t, 1.0) * 2.5)
	r.position.y -= p.yukarida
	return r


# --- Efekt çağrıları ---

func toz(m: Vector2, n: int, boy: float, hiz: float, renk := Color("b9b0a2"), alfa: float = 0.5) -> void:
	for i in n:
		if tozlar.size() > 190:
			return
		var a: float = randf() * TAU
		tozlar.append({"yer": m + Vector2(randf_range(-26, 26), randf_range(-20, 20)), "hiz": Vector2(cos(a), sin(a) * 0.55) * hiz * randf_range(0.25, 1.0),
			"boy": boy * randf_range(0.5, 1.0), "buyu": boy * randf_range(0.5, 1.1), "t": 0.0, "omur": randf_range(1.2, 2.9),
			"aci": randf() * TAU, "don": randf_range(-0.5, 0.5), "doku": randi() % 4, "renk": renk.lightened(randf_range(-0.1, 0.12)), "alfa": alfa})


## Kırılan parça olduğu yerde dağılır, üstündekiler bütün halde düşer ve yere çarpınca dağılır.
func yik(s: int, kat: int, dusen: Array, yon: float) -> void:
	for i in dusen.size():
		var p: Resource = dusen[i]
		sallan.erase(p)
		var m: Vector2 = hucre(s, kat + i).get_center()
		if i == 0:
			_dagit(p, m, 0.0, Vector2(yon * 90.0, -30.0), 0.8)
			toz(m, 12, 95, 130)
		else:
			kutleler.append({"p": p, "yer": m, "hiz": Vector2(yon * randf_range(18, 46) * i, 0.0), "aci": 0.0,
				"don": yon * randf_range(0.25, 0.8), "bekle": i * 0.07})


func _dagit(p: Resource, m: Vector2, aci: float, hiz: Vector2, guc: float) -> void:
	var sutun: int = Durum.PARCALAR.keys().find(p.id)
	var n: Array[Vector2] = []
	for y in 4:
		for x in 4:
			var q := Vector2(x, y) / 3.0
			if x in [1, 2]:
				q.x += randf_range(-0.11, 0.11)
			if y in [1, 2]:
				q.y += randf_range(-0.11, 0.11)
			n.append(q)
	for y in 3:
		for x in 3:
			var kose: Array[Vector2] = [n[y * 4 + x], n[y * 4 + x + 1], n[y * 4 + x + 5], n[y * 4 + x + 4]]
			var orta: Vector2 = (kose[0] + kose[1] + kose[2] + kose[3]) / 4.0
			var nokta := PackedVector2Array()
			var uv := PackedVector2Array()
			for q in kose:
				nokta.append((q - orta) * H)
				uv.append(Vector2((sutun + q.x * 0.98 + 0.01) / Durum.PARCALAR.size(), (p.tohum % ATLAS_SATIR + q.y * 0.98 + 0.01) / ATLAS_SATIR))
			var disa: Vector2 = (orta - Vector2(0.5, 0.5)) * 260.0 * guc
			kiriklar.append({"nokta": nokta, "uv": uv, "yer": m + ((orta - Vector2(0.5, 0.5)) * H).rotated(aci), "aci": aci,
				"hiz": hiz + disa.rotated(aci) + Vector2(randf_range(-45, 45), randf_range(-70, 10)), "don": randf_range(-4.5, 4.5) * guc,
				"yer_y": zemin() + randf_range(-4, 9), "durdu": false, "t": 0.0, "omur": randf_range(3.2, 5.0)})
	while kiriklar.size() > 160:
		kiriklar.pop_front()
	for i in 16:
		kivilcim.append({"yer": m, "hiz": hiz * 0.6 + Vector2.from_angle(randf() * TAU) * randf_range(60, 340) * guc, "boy": randf_range(1.5, 4.0),
			"omur": randf_range(0.6, 1.5), "renk": Color("8d867b").lightened(randf() * 0.3), "cek": 1000.0})


## Çatallı yıldırım. Ses, ışıktan biraz sonra gelir.
func yildirim() -> void:
	simsek = 1.0
	_yil_t = 0.42
	_gok_gurlemesi = randf_range(0.35, 1.1)
	_yil_nokta.clear()
	var x: float = randf_range(0.12, 0.88) * size.x
	_gok.material.set_shader_parameter("simsek_x", x)
	_dal(Vector2(x, 130), PI * 0.5 + randf_range(-0.2, 0.2), int(zemin() - 330) / 26, 0)


func _dal(p: Vector2, aci: float, n: int, seviye: int) -> void:
	var d := PackedVector2Array([p])
	for i in n:
		p += Vector2.from_angle(aci + randf_range(-0.75, 0.75)) * randf_range(16, 34)
		d.append(p)
		if seviye < 2 and randf() < 0.17:
			_dal(p, aci + [-0.7, 0.7].pick_random(), int(n * randf_range(0.2, 0.45)), seviye + 1)
	if d.size() > 1:
		_yil_nokta.append(d)


func temizle() -> void:
	kutleler.clear()
	kiriklar.clear()
	tozlar.clear()
	kivilcim.clear()
	sallan.clear()


# --- Kare güncelleme ---

func guncelle(d: float, gece: bool, afet_t: float) -> void:
	zaman += d
	var o: Dictionary = oyun.durum.olay()
	if gece_o < 0.02:
		_tur = o.tur
	gece_o = move_toward(gece_o, 1.0 if gece else 0.0, d * 0.45)
	siddet = move_toward(siddet, 1.0 if gece and afet_t > 1.2 else 0.0, d * (0.40 if gece else 0.7))
	su_o = move_toward(su_o, 1.0 if gece and _tur == "sel" and afet_t > 1.0 else 0.0, d * 0.32)
	kar_o = move_toward(kar_o, 1.0 if gece and _tur == "kar" and afet_t > 1.0 else 0.0, d * (0.22 if gece else 0.4))
	sarsinti = maxf(move_toward(sarsinti, 0.0, d * 16.0), siddet * 4.0 if _tur == "deprem" else 0.0)
	simsek = move_toward(simsek, 0.0, d * 2.6)
	_yil_t -= d
	if _gok_gurlemesi > 0.0:
		_gok_gurlemesi -= d
		if _gok_gurlemesi <= 0.0:
			oyun.ses.cal("gok", randf_range(0.8, 1.1), -3.0)
	if _tur == "firtina" and siddet > 0.6 and _yil_t < -1.6 and randf() < d * 0.33:
		yildirim()
	_bulut_kayma += d * (1.0 + gece_o * 1.2 + siddet * (3.5 if _tur == "firtina" else 0.8)) * (-o.yon if _tur == "firtina" else -1)
	for p: Resource in sallan:
		sallan[p] += d
	_fizik(d, o)
	_golge_ayar(o)
	var s: Vector2 = Vector2(sin(zaman * 31.0) + sin(zaman * 53.0) * 0.5, sin(zaman * 37.0 + 1.0) * 0.8) * (sarsinti if Ayar.sarsinti else 0.0)
	for k: Node2D in [_sehir, _yildirim]:
		k.position = s * 0.35
	for k: Node2D in [_bina, _isik, _enkaz]:
		k.position = s
	_bina.modulate = Color.WHITE.lerp(Color(0.40, 0.45, 0.64), gece_o).lerp(Color(1.05, 1.1, 1.25), simsek * 0.65)
	# Şehir yavaş değişir, her karede çizmek telefonu yorar.
	if simsek > 0.0 or Engine.get_process_frames() % 3 == 0:
		_sehir.queue_redraw()
	for k: Node2D in [_yildirim, _bina, _isik, _enkaz, _on]:
		k.queue_redraw()


func _golge_ayar(o: Dictionary) -> void:
	var bolge: int = oyun.durum.bolge()
	_gok.position = Vector2(-20, -20)
	_gok.size = size + Vector2(40, 40)
	_yagmur.position = Vector2.ZERO
	_yagmur.size = Vector2(size.x, zemin() + 18)
	var kapali: float = gece_o * (1.0 if _tur != "deprem" else 0.45)
	for a: Array in [["boyut", _gok.size], ["zemin", zemin() + 20.0], ["gece", gece_o], ["kapali", kapali], ["simsek", simsek], ["kayma", _bulut_kayma], ["ton", TON[_tur]],
			["gun_ust", GOK[bolge][0]], ["gun_orta", GOK[bolge][1]], ["gun_alt", GOK[bolge][2]]]:
		_gok.material.set_shader_parameter(a[0], a[1])
	var yag: float = siddet if _tur == "firtina" else (gece_o * 0.45 if _tur == "sel" else 0.0)
	_yagmur.visible = yag > 0.01
	for a: Array in [["boyut", _yagmur.size], ["siddet", yag], ["yon", float(o.yon)], ["egim", 0.40 if _tur == "firtina" else 0.08],
			["sis", siddet if _tur == "firtina" else yag * 0.5], ["simsek", simsek], ["t", zaman * 0.62]]:
		_yagmur.material.set_shader_parameter(a[0], a[1])
	_kar.position = Vector2.ZERO
	_kar.size = _yagmur.size
	var kar: float = maxf(siddet if _tur == "kar" else 0.0, 0.22 if bolge == 3 and _tur != "sel" else 0.0)
	_kar.visible = kar > 0.01
	for a: Array in [["boyut", _kar.size], ["siddet", kar], ["yon", float(o.yon)], ["t", zaman]]:
		_kar.material.set_shader_parameter(a[0], a[1])
	_su.visible = su_o > 0.01
	var y: float = su_o * su_o * (3.0 - 2.0 * su_o) * H * 1.8
	_su.position = Vector2(0, zemin() - y - 4.0)
	_su.size = Vector2(size.x, y + 22.0)
	for a: Array in [["alan", _su.size], ["boyut", size], ["t", zaman]]:
		_su.material.set_shader_parameter(a[0], a[1])


func _fizik(d: float, o: Dictionary) -> void:
	var z: float = zemin()
	var esinti: float = siddet * o.yon * 150.0 if _tur == "firtina" else 6.0
	var su_y: float = _su.position.y + 22.0 if su_o > 0.05 else INF
	for k in kutleler:
		if k.bekle > 0.0:
			k.bekle -= d
			continue
		k.hiz.y += 900.0 * d
		k.hiz.x += esinti * 0.2 * d
		k.yer += k.hiz * d
		k.aci += k.don * d
		if k.yer.y > z - H * 0.42:
			k["bitti"] = true
			_dagit(k.p, Vector2(k.yer.x, z - H * 0.45), k.aci, Vector2(k.hiz.x, -k.hiz.y * 0.14), clampf(k.hiz.y / 600.0, 0.7, 1.4))
			toz(Vector2(k.yer.x, z - 14), 16, 120, 210)
			sarsinti = maxf(sarsinti, 8.0)
			oyun.ses.cal("yikil", randf_range(0.85, 1.1), -4.0)
	kutleler = kutleler.filter(func(k: Dictionary) -> bool: return not k.has("bitti"))
	for k in kiriklar:
		k.t += d
		if k.durdu:
			continue
		k.hiz.y += 950.0 * d
		if k.yer.y > su_y:
			k.hiz *= 1.0 - minf(1.0, d * 3.5)
			k.don *= 1.0 - minf(1.0, d * 3.0)
		k.yer += k.hiz * d
		k.aci += k.don * d
		if k.yer.y > k.yer_y - 8.0 and k.hiz.y > 0.0:
			k.yer.y = k.yer_y - 8.0
			if k.hiz.y < 90.0:
				k.durdu = true
			elif k.hiz.y > 260.0 and randf() < 0.4:
				toz(k.yer, 1, 45, 40, Color("b9b0a2"), 0.35)
			k.hiz = Vector2(k.hiz.x * 0.55, -k.hiz.y * randf_range(0.18, 0.34))
			k.don *= 0.5
	kiriklar = kiriklar.filter(func(k: Dictionary) -> bool: return k.t < k.omur)
	for t in tozlar:
		t.t += d
		t.hiz *= exp(-d * 1.9)
		t.yer += (t.hiz + Vector2(esinti * 0.6 * minf(1.0, t.t), -13.0)) * d
		t.boy += t.buyu * d * exp(-t.t)
		t.yer.y = minf(t.yer.y, z + 16.0 - t.boy * 0.36) # yerin altına taşmasın
		t.aci += t.don * d
	tozlar = tozlar.filter(func(t: Dictionary) -> bool: return t.t < t.omur)
	for k in kivilcim:
		k.omur -= d
		k.hiz.y += k.cek * d
		k.yer += k.hiz * d
	kivilcim = kivilcim.filter(func(k: Dictionary) -> bool: return k.omur > 0.0 and k.yer.y < z + 14.0)
	# Fırtınada savrulan yapraklar
	if _tur == "firtina" and siddet > 0.2 and yapraklar.size() < 26 and randf() < d * 9.0:
		yapraklar.append({"yer": Vector2(-30.0 if o.yon > 0 else size.x + 30.0, randf_range(0.25, 1.0) * z), "hiz": randf_range(190, 400) * o.yon, "f": randf() * TAU, "t": 0.0,
			"renk": [Color("6f8a45"), Color("a8843f"), Color("8a5a34"), Color("cfc9bb")].pick_random(), "boy": randf_range(4, 8)})
	for y in yapraklar:
		y.t += d
		y.yer += Vector2(y.hiz * (0.8 + 0.35 * sin(y.t * 2.0 + y.f)), sin(y.t * 3.1 + y.f) * 75.0 + 12.0) * d
	yapraklar = yapraklar.filter(func(y: Dictionary) -> bool: return y.yer.x > -60.0 and y.yer.x < size.x + 60.0)
	# Yağmurun çatılardan ve yerden sıçraması
	var yag: float = siddet if _tur == "firtina" else (gece_o * 0.45 if _tur == "sel" else 0.0)
	for i in 5:
		if randf() < yag * d * 34.0 and kivilcim.size() < 150:
			var m := Vector2(randf() * size.x, minf(z + randf_range(0, 14), su_y))
			var s: int = floori((m.x - hucre(0, 0).position.x) / H)
			if s >= 0 and s < Durum.SUTUN and randf() < 0.75:
				m.y = z - oyun.durum.bina[s].size() * H
			for j in 2:
				kivilcim.append({"yer": m, "hiz": Vector2(randf_range(-45, 45) + o.yon * 25.0, randf_range(-95, -40)), "boy": randf_range(0.8, 1.6), "omur": 0.24, "renk": Color(0.80, 0.87, 0.96, 0.7), "cek": 520.0})
	# Depremde dökülen sıva
	if _tur == "deprem" and siddet > 0.5 and randf() < d * 7.0:
		var s: int = randi() % Durum.SUTUN
		if not oyun.durum.bina[s].is_empty():
			var r: Rect2 = hucre(s, randi() % oyun.durum.bina[s].size())
			toz(Vector2(r.position.x + randf() * H, r.end.y), 1, 34, 14, Color("cfc6b6"), 0.4)


# --- Çizim ---

func _sehir_ciz() -> void:
	var bolge: int = oyun.durum.bolge()
	Arka.manzara(_sehir, bolge, size, zemin(), gece_o, TON[_tur], simsek, zaman)
	var o: Dictionary = oyun.durum.olay()
	Arka.yer(_sehir, bolge, size, zemin(), gece_o, zaman, siddet * o.yon if _tur == "firtina" else 0.0)
	Arka.toprak(_sehir, bolge, size, zemin(), gece_o)


func _yildirim_ciz() -> void:
	if _yil_t <= 0.0:
		return
	# Gerçek yıldırım gibi iki kez parlar
	var a: float = clampf(_yil_t / 0.42, 0.0, 1.0)
	a *= 0.35 if _yil_t > 0.27 and _yil_t < 0.32 else 1.0
	for i in _yil_nokta.size():
		var ana: bool = i == _yil_nokta.size() - 1
		var k: float = 1.0 if ana else 0.45
		_yildirim.draw_polyline(_yil_nokta[i], Color(0.35, 0.42, 1.0, 0.16 * a), 22.0 * k, true)
		_yildirim.draw_polyline(_yil_nokta[i], Color(0.5, 0.6, 1.0, 0.35 * a), 9.0 * k, true)
		_yildirim.draw_polyline(_yil_nokta[i], Color(1, 1, 1, a), 3.2 * k, true)


## Geniş ekranda sokağın iki yanını dolduran binalar: [ortadan uzaklık, büyüklük, sütunlar]
const KOMSULAR: Array = [
	[-500.0, 56.0, [["dukkan", "oda", "oda"], ["dukkan", "oda", "oda", "bahce"], ["kolon", "oda"]]],
	[505.0, 58.0, [["dukkan", "oda", "cati"], ["perde", "oda", "oda", "oda"], ["dukkan", "oda", "bahce"]]],
	[-735.0, 50.0, [["dukkan", "oda", "oda", "cati"], ["dukkan", "bahce"]]],
	[730.0, 52.0, [["kolon", "oda"], ["dukkan", "oda", "oda", "teras"]]],
]


func _komsu(cizici: Callable) -> void:
	for n in KOMSULAR.size():
		var k: Array = KOMSULAR[n]
		var en: float = k[1] * k[2].size()
		if absf(k[0]) + en * 0.5 > size.x * 0.5 + 60.0:
			continue
		if n == 3 and oyun.durum.bolge() == 0 and size.x < 1900.0:
			continue # deniz fenerini kapatma
		for s in k[2].size():
			for kat in k[2][s].size():
				cizici.call(k[2][s][kat], Rect2(size.x * 0.5 + k[0] - en * 0.5 + s * k[1], zemin() - (kat + 1) * k[1], k[1], k[1]), (n * 3 + s * 7 + kat * 4) % 10)


func _bina_ciz() -> void:
	_komsu(func(id: String, r: Rect2, tohum: int) -> void:
		Parca.ciz(_bina, id, r, gece_o * 0.15, zaman, tohum, siddet if _tur == "firtina" else 0.0)
		# Uzakta kalsınlar, oyuncunun binasıyla karışmasın
		_bina.draw_rect(r, Color(Color("a9bdd3").lerp(TON[_tur], gece_o), 0.42)))
	var c: Node2D = _bina
	var b: Array = oyun.durum.bina
	var o: Dictionary = oyun.durum.olay()
	var eg: float = siddet * o.yon if _tur == "firtina" else 0.0
	# Binanın yere düşen gölgesi
	for s in b.size():
		if not b[s].is_empty():
			c.draw_texture_rect(_hale, Rect2(hucre(s, 0).position + Vector2(-22, H - 9), Vector2(H + 44, 26)), false, Color(0, 0, 0, 0.5))
	for s in b.size():
		for kat in b[s].size():
			var p: Resource = b[s][kat]
			var r: Rect2 = kare(s, kat, p)
			var e: float = p.ezilme
			c.draw_set_transform_matrix(Transform2D(Vector2(1.0 + e, 0), Vector2(0, 1.0 - e), r.position + Vector2(-H * e * 0.5, H * e)))
			var q := Rect2(0, 0, H, H)
			Parca.ciz(c, p.id, q, gece_o * 0.15, zaman, p.tohum, eg)
			# Sıva dokusu, yandan gelen ışık ve kat gölgesi
			c.draw_texture_rect_region(_gurultu, q, Rect2(p.tohum * 23, s * 31 + kat * 17, 70, 70), Color(0.16, 0.13, 0.10, 0.13))
			c.draw_polygon(PackedVector2Array([q.position, Vector2(H, 0), q.end, Vector2(0, H)]),
				PackedColorArray([Color(1, 0.96, 0.85, 0.10), Color(0.05, 0.06, 0.15, 0.10), Color(0.05, 0.06, 0.15, 0.30), Color(0.05, 0.06, 0.15, 0.14)]))
			if kat + 1 < b[s].size():
				c.draw_rect(Rect2(0, 9, H, 5), Color(0, 0, 0, 0.16))
			if s + 1 >= b.size() or b[s + 1].size() <= kat:
				c.draw_rect(Rect2(H - 5, 0, 5, H), Color(0, 0, 0, 0.13))
			if s == 0 or b[s - 1].size() <= kat:
				c.draw_rect(Rect2(0, 0, 3, H), Color(1, 1, 1, 0.16))
	c.draw_set_transform(Vector2.ZERO)
	# Kapalı sütunlar ve kat sınırı
	for s in Durum.SUTUN:
		if not oyun.durum.acik[s]:
			var r: Rect2 = hucre(s, 0)
			c.draw_rect(Rect2(r.position.x + 5, r.end.y - 20, H - 10, 12), Color("f4f1ea"))
			for i in 4:
				c.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 9 + i * 16, r.end.y - 8), Vector2(r.position.x + 17 + i * 16, r.end.y - 8), Vector2(r.position.x + 23 + i * 16, r.end.y - 20), Vector2(r.position.x + 15 + i * 16, r.end.y - 20)]), Color("e8553f"))
			for x: float in [12.0, H - 16.0]:
				c.draw_rect(Rect2(r.position.x + x, r.end.y - 26, 4, 26), Color("6b7080"))
	# Çatılarda biriken kar
	if kar_o > 0.02:
		for s in b.size():
			if b[s].is_empty():
				continue
			var kat: int = b[s].size() - 1
			var r: Rect2 = kare(s, kat, b[s][kat])
			var h: float = kar_o * (9.0 + 1.6 * o.guc if _tur == "kar" else 8.0)
			var n := PackedVector2Array([Vector2(r.end.x + 2, r.position.y + 4), Vector2(r.position.x - 2, r.position.y + 4)])
			if b[s][kat].id == "cati":
				h *= 0.5
				n = PackedVector2Array([r.position + Vector2(76, 45), r.position + Vector2(37, 9), r.position + Vector2(-2, 45)])
				n.append_array([r.position + Vector2(-2, 45 - h), r.position + Vector2(37, 9 - h * 1.4), r.position + Vector2(76, 45 - h)])
			else:
				for i in 9:
					n.append(Vector2(r.position.x - 2 + i * (H + 4) / 8.0, r.position.y - h * (0.55 + 0.45 * sin(PI * i / 8.0)) - sin(i * 2.1 + s) * 1.5))
			c.draw_colored_polygon(n, Color("f4f8ff"))


## Pencerelerden taşan ışık. Zorlanan katlarda titrer.
func _isik_ciz() -> void:
	if gece_o < 0.03:
		return
	var c: Node2D = _isik
	var b: Array = oyun.durum.bina
	for s in b.size():
		for kat in b[s].size():
			var p: Resource = b[s][kat]
			var g: float = gece_o * (0.92 + 0.08 * sin(zaman * 1.3 + p.tohum))
			if sallan.has(p):
				g *= 0.2 if sin(zaman * 27.0) + sin(zaman * 41.0) > 0.2 else 0.9
			elif siddet > 0.5 and fmod(zaman * 0.7 + p.tohum * 0.37 + s, 5.0) < 0.12:
				g *= 0.3
			var k: Rect2 = kare(s, kat, p)
			for r: Rect2 in Parca.isiklar(p.id, p.tohum):
				var q := Rect2(k.position + r.position, r.size)
				c.draw_rect(q, Color(0.62, 0.40, 0.13, g))
				c.draw_rect(Rect2(q.position + Vector2(0, q.size.y * 0.55), Vector2(q.size.x, q.size.y * 0.45)), Color(0.22, 0.14, 0.03, g))
				c.draw_texture_rect(_hale, q.grow(34), false, Color(1.0, 0.62, 0.22, 0.30 * g))
	_komsu(func(id: String, r: Rect2, tohum: int) -> void:
		var b2: float = r.size.x / H
		for q: Rect2 in Parca.isiklar(id, tohum):
			var w := Rect2(r.position + q.position * b2, q.size * b2)
			_isik.draw_rect(w, Color(0.42, 0.28, 0.10, gece_o))
			_isik.draw_texture_rect(_hale, w.grow(20), false, Color(1.0, 0.62, 0.22, 0.16 * gece_o)))
	# Sokak lambaları
	var ox: float = size.x * 0.5
	for x: float in [-292.0, 291.0]:
		var m := Vector2(ox + x, zemin() - 92)
		c.draw_texture_rect(_hale, Rect2(m - Vector2(75, 75), Vector2(150, 150)), false, Color(1.0, 0.72, 0.35, 0.5 * gece_o))
		c.draw_texture_rect(_hale, Rect2(m.x - 95, zemin() - 12, 190, 30), false, Color(1.0, 0.72, 0.35, 0.45 * gece_o))


func _enkaz_ciz() -> void:
	var c: Node2D = _enkaz
	var los: Color = Color.WHITE.lerp(Color(0.80, 0.83, 0.95), gece_o).lerp(Color(1.15, 1.2, 1.3), simsek * 0.6)
	var ox: float = size.x * 0.5
	for x: float in [-292.0, 291.0]:
		var m := Vector2(ox + x, zemin())
		c.draw_rect(Rect2(m + Vector2(-2, -92), Vector2(4, 94)), Color("2d3344"))
		c.draw_rect(Rect2(m + Vector2(-9, -96), Vector2(18, 5)), Color("2d3344"))
		c.draw_circle(m + Vector2(0, -89), 4.5, Color("e8e3d5").lerp(Color("ffe6b0"), gece_o), true, -1.0, true)
	var doku: Texture2D = _atlas.get_texture()
	for k in kiriklar:
		var a: float = clampf((k.omur - k.t) * 1.2, 0.0, 1.0)
		c.draw_set_transform(k.yer + Vector2(2, 4), k.aci)
		c.draw_colored_polygon(k.nokta, Color(0.16, 0.14, 0.15, a))
		c.draw_set_transform(k.yer, k.aci)
		c.draw_polygon(k.nokta, PackedColorArray([Color(los * 0.82, a)]), k.uv, doku)
	for k in kutleler:
		var r := Rect2(-H / 2, -H / 2, H, H)
		c.draw_set_transform(k.yer, k.aci)
		var i: int = Durum.PARCALAR.keys().find(k.p.id)
		c.draw_texture_rect_region(doku, r, Rect2(i * ATLAS_H, k.p.tohum % ATLAS_SATIR * ATLAS_H, ATLAS_H, ATLAS_H), los * 0.9)
	for y in yapraklar:
		c.draw_set_transform(y.yer, y.t * 4.0 + y.f, Vector2(1.0, 0.35 + 0.5 * absf(sin(y.t * 5.0 + y.f))))
		c.draw_circle(Vector2.ZERO, y.boy, Color(y.renk.lerp(Color("1a2030"), 0.35), 0.9), true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)
	for k in kivilcim:
		c.draw_circle(k.yer, k.boy, Color(k.renk, k.renk.a * minf(1.0, k.omur * 4.0)))
	for t in tozlar:
		var u: float = t.t / t.omur
		var a: float = minf(1.0, t.t * 7.0) * (1.0 - u) * (1.0 - u * 0.4) * t.alfa
		c.draw_set_transform(t.yer, t.aci)
		c.draw_texture_rect(_dumanlar[t.doku], Rect2(-t.boy / 2, -t.boy / 2, t.boy, t.boy), false, Color(t.renk * los, a))
	c.draw_set_transform(Vector2.ZERO)


func _on_ciz() -> void:
	if simsek > 0.0:
		_on.draw_rect(Rect2(Vector2.ZERO, size), Color(0.80, 0.86, 1.0, simsek * simsek * 0.22))
	# Gece kenarları karartır, göz binaya gider
	var a: float = gece_o * 0.42
	if a > 0.0:
		var k := Color(0.01, 0.02, 0.06, a)
		var n := Color(0.01, 0.02, 0.06, 0.0)
		var z: float = zemin() + 20
		_on.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(170, 0), Vector2(110, z), Vector2(0, z)]), PackedColorArray([k, n, n, k]))
		_on.draw_polygon(PackedVector2Array([Vector2(size.x - 170, 0), Vector2(size.x, 0), Vector2(size.x, z), Vector2(size.x - 110, z)]), PackedColorArray([n, k, k, n]))
